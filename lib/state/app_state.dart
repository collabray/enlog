import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/attachment.dart';
import '../models/constants.dart';
import '../models/entry_type.dart';
import '../models/external_reference.dart';
import '../models/log_entry.dart';
import '../models/settings.dart';
import '../services/backup_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class AppState extends ChangeNotifier {
  static const _uuid = Uuid();

  List<LogEntry> _entries = [];
  UserSettings _settings = const UserSettings();
  Map<String, String> _signed = {};
  int? _lastBackup;
  double _lastHours = 8.0;

  String _themeKey = 'blueprint';
  bool _isLoading = true;
  String? _storageError;

  // Computed caches
  List<String> get allTags {
    final seen = <String>{};
    seen.addAll(_settings.competencies);
    for (final e in _entries) {
      seen.addAll(e.tags);
    }
    return seen.toList();
  }

  List<String> get recentProjects {
    final seen = <String>[];
    final set = <String>{};
    final sorted = List<LogEntry>.from(_entries)
      ..sort((a, b) => b.date.compareTo(a.date));
    for (final e in sorted) {
      if (e.project.isNotEmpty && !set.contains(e.project)) {
        set.add(e.project);
        seen.add(e.project);
        if (seen.length >= 30) break;
      }
    }
    return seen;
  }

  // Getters
  List<LogEntry> get entries => _entries;
  UserSettings get settings => _settings;
  Map<String, String> get signed => _signed;
  int? get lastBackup => _lastBackup;
  double get lastHours => _lastHours;
  String get themeKey => _themeKey;
  bool get isLoading => _isLoading;
  String? get storageError => _storageError;

  AppThemeDefinition get currentTheme => EngLogTheme.fromKey(_themeKey);

  double get totalHours => _entries.fold(0.0, (sum, e) => sum + e.hours);
  int get entriesCount => _entries.length;
  int get uniqueDays => Set<String>.from(_entries.map((e) => e.date)).length;
  int get evidenceFilesCount => _entries.fold<int>(0, (s, e) => s + e.files.length);

  bool get needsBackupReminder {
    if (_entries.length < 5) return false;
    if (_lastBackup == null) return true;
    return DateTime.now().millisecondsSinceEpoch - _lastBackup! > 30 * 86400 * 1000;
  }

  int get weekdayStreak {
    final days = Set<String>.from(_entries.map((e) => e.date));
    bool isWeekday(DateTime d) => d.weekday != DateTime.saturday && d.weekday != DateTime.sunday;

    var d = DateTime.now();
    if (!isWeekday(d)) {
      while (!isWeekday(d)) {
        d = d.subtract(const Duration(days: 1));
      }
    }

    final todayKey = _isoDate(d);
    if (!days.contains(todayKey)) {
      d = d.subtract(const Duration(days: 1));
      while (!isWeekday(d)) {
        d = d.subtract(const Duration(days: 1));
      }
    }

    int count = 0;
    for (int guard = 0; guard < 4000; guard++) {
      if (isWeekday(d)) {
        if (days.contains(_isoDate(d))) {
          count++;
        } else {
          break;
        }
      }
      d = d.subtract(const Duration(days: 1));
    }
    return count;
  }

  static String _isoDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  static String get todayIso => _isoDate(DateTime.now());

  // --- Initialization ---

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    await StorageService.instance.init();

    // Load theme
    final prefs = await SharedPreferences.getInstance();
    _themeKey = prefs.getString(AppConstants.themeKey) ?? 'blueprint';

    // Load data
    final data = await StorageService.instance.loadData();
    _entries = List<LogEntry>.from(data.entries);
    _settings = data.settings;
    _signed = Map<String, String>.from(data.signed);
    _lastBackup = data.lastBackup;
    _lastHours = data.lastHours;

    _isLoading = false;
    notifyListeners();
  }

  // --- Persistence ---

  Future<bool> _persist() async {
    final data = StorageData(
      entries: _entries,
      settings: _settings,
      signed: _signed,
      lastBackup: _lastBackup,
      lastHours: _lastHours,
    );
    final ok = await StorageService.instance.saveData(data);
    if (!ok) {
      _storageError = 'Your entries are not being saved. Storage is full or unavailable.';
      notifyListeners();
    } else {
      _storageError = null;
    }
    return ok;
  }

  // --- Entry CRUD ---

  Future<bool> saveEntry(LogEntry entry) async {
    final idx = _entries.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      _entries[idx] = entry;
    } else {
      _entries.add(entry);
    }
    _lastHours = entry.hours;
    final ok = await _persist();
    notifyListeners();
    return ok;
  }

  Future<bool> deleteEntry(String id) async {
    final entry = _entries.firstWhere((e) => e.id == id, orElse: () => LogEntry(
      id: id, date: '', hours: 0, type: EntryType.quick,
      createdAt: 0, updatedAt: 0,
    ));
    _entries.removeWhere((e) => e.id == id);
    for (final f in entry.files) {
      await StorageService.instance.deleteFile(f.id);
    }
    final ok = await _persist();
    notifyListeners();
    return ok;
  }

  String generateEntryId() => _uuid.v4();

  // --- Signing months ---

  Future<void> setMonthSigned(String monthKey, bool isSigned) async {
    if (isSigned) {
      _signed[monthKey] = todayIso;
    } else {
      _signed.remove(monthKey);
    }
    await _persist();
    notifyListeners();
  }

  // --- Settings ---

  Future<bool> saveSettings(UserSettings newSettings) async {
    _settings = newSettings;
    final ok = await _persist();
    notifyListeners();
    return ok;
  }

  // --- Theme ---

  Future<void> setTheme(String themeKey) async {
    _themeKey = themeKey;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.themeKey, themeKey);
    notifyListeners();
  }

  // --- Backup tracking ---

  Future<void> markBackupDone() async {
    _lastBackup = DateTime.now().millisecondsSinceEpoch;
    await _persist();
    notifyListeners();
  }

  // --- Import ---

  Future<BackupResult> importBackup(Uint8List fileBytes) async {
    final entriesCopy = List<LogEntry>.from(_entries);
    final signedCopy = Map<String, String>.from(_signed);

    final result = await BackupService.importBackup(
      fileBytes: fileBytes,
      currentEntries: entriesCopy,
      currentSettings: _settings,
      currentSigned: signedCopy,
    );

    if (!result.hasError) {
      _entries = entriesCopy;
      _signed = signedCopy;
      await _persist();
      notifyListeners();
    }
    return result;
  }

  // --- Erase ---

  Future<void> eraseAllData() async {
    await StorageService.instance.eraseAllData();
    _entries = [];
    _settings = const UserSettings();
    _signed = {};
    _lastBackup = null;
    _lastHours = 8.0;
    _storageError = null;
    notifyListeners();
  }

  // --- Coverage for Progress ---

  List<CompetencyCoverage> computeCoverage() {
    final names = List<String>.from(_settings.competencies);
    for (final e in _entries) {
      for (final t in e.tags) {
        if (!names.contains(t)) names.add(t);
      }
    }
    return names.map((name) {
      final matching = _entries.where((e) => e.tags.contains(name)).toList();
      final hours = matching.fold<double>(0.0, (s, e) => s + e.hours);
      final lastDate = matching.map((e) => e.date).fold('', (prev, d) => d.compareTo(prev) > 0 ? d : prev);
      return CompetencyCoverage(name: name, count: matching.length, hours: hours, lastDate: lastDate);
    }).toList();
  }

  // --- Monthly hours for Progress chart ---

  List<MonthlyHours> monthlyHoursLast12() {
    final now = DateTime.now();
    final months = <MonthlyHours>[];
    for (int i = 11; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      final hours = _entries
          .where((e) => e.monthKey == key)
          .fold<double>(0.0, (s, e) => s + e.hours);
      months.add(MonthlyHours(monthKey: key, hours: hours, isCurrent: i == 0));
    }
    return months;
  }

  // --- Three-year timeline ---

  ThreeYearProgress? threeYearProgress() {
    if (_settings.regDate.isEmpty) return null;
    try {
      final start = DateTime.parse(_settings.regDate);
      final end = DateTime(start.year + 3, start.month, start.day);
      final now = DateTime.now();
      final nowNoon = DateTime(now.year, now.month, now.day, 12);
      final total = end.difference(start).inDays;
      final elapsed = nowNoon.difference(start).inDays + 1;
      final pct = ((nowNoon.millisecondsSinceEpoch - start.millisecondsSinceEpoch) /
              (end.millisecondsSinceEpoch - start.millisecondsSinceEpoch))
          .clamp(0.0, 1.0);
      return ThreeYearProgress(
        start: start,
        end: end,
        now: nowNoon,
        totalDays: total,
        elapsedDays: elapsed,
        progress: pct,
      );
    } catch (_) {
      return null;
    }
  }

  // --- Weekly review (quick entries in last 7 days) ---

  List<LogEntry> get weeklyQuickEntries {
    final cutoff = DateTime.now().subtract(const Duration(days: 6));
    final cutoffStr = _isoDate(cutoff);
    return _entries
        .where((e) => e.type == EntryType.quick && e.date.compareTo(cutoffStr) >= 0)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date) != 0 ? b.date.compareTo(a.date) : b.createdAt.compareTo(a.createdAt));
  }

  List<LogEntry> get weeklyAllEntries {
    final cutoff = DateTime.now().subtract(const Duration(days: 6));
    final cutoffStr = _isoDate(cutoff);
    return _entries.where((e) => e.date.compareTo(cutoffStr) >= 0).toList();
  }

  List<String> matchTagsForKeywords(List<String> keywords) {
    final out = <String>[];
    for (final kw in keywords) {
      final match = _settings.competencies.firstWhere(
        (c) => c.toLowerCase().contains(kw),
        orElse: () => '',
      );
      if (match.isNotEmpty && !out.contains(match)) out.add(match);
    }
    return out;
  }
}

class CompetencyCoverage {
  final String name;
  final int count;
  final double hours;
  final String lastDate;

  const CompetencyCoverage({
    required this.name,
    required this.count,
    required this.hours,
    required this.lastDate,
  });
}

class MonthlyHours {
  final String monthKey;
  final double hours;
  final bool isCurrent;

  const MonthlyHours({required this.monthKey, required this.hours, required this.isCurrent});

  String get label {
    try {
      final dt = DateTime.parse('$monthKey-01');
      return ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][dt.month - 1];
    } catch (_) {
      return monthKey.substring(5);
    }
  }
}

class ThreeYearProgress {
  final DateTime start;
  final DateTime end;
  final DateTime now;
  final int totalDays;
  final int elapsedDays;
  final double progress;

  const ThreeYearProgress({
    required this.start,
    required this.end,
    required this.now,
    required this.totalDays,
    required this.elapsedDays,
    required this.progress,
  });

  bool get hasStarted => now.isAfter(start) || now.isAtSameMomentAs(start);
  bool get isComplete => now.isAfter(end) || now.isAtSameMomentAs(end);
  int get daysRemaining => totalDays - elapsedDays;
}
