import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/attachment.dart';
import '../models/constants.dart';
import '../models/log_entry.dart';
import '../models/settings.dart';

class StorageData {
  final List<LogEntry> entries;
  final UserSettings settings;
  final Map<String, String> signed;
  final int? lastBackup;
  final double lastHours;

  const StorageData({
    required this.entries,
    required this.settings,
    required this.signed,
    this.lastBackup,
    this.lastHours = 8.0,
  });
}

class StorageService {
  static StorageService? _instance;
  static StorageService get instance => _instance ??= StorageService._();

  StorageService._();

  SharedPreferences? _prefs;
  Directory? _filesDir;
  final Map<String, Uint8List> _webMemoryFiles = {};

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    if (!kIsWeb) {
      final appDocDir = await getApplicationDocumentsDirectory();
      _filesDir = Directory('${appDocDir.path}/englog_files');
      if (!await _filesDir!.exists()) {
        await _filesDir!.create(recursive: true);
      }
    }
  }

  Future<StorageData> loadData() async {
    if (_prefs == null) await init();

    final rawJson = _prefs?.getString(AppConstants.appKey);
    if (rawJson == null || rawJson.trim().isEmpty) {
      return const StorageData(
        entries: [],
        settings: UserSettings(),
        signed: {},
        lastBackup: null,
        lastHours: 8.0,
      );
    }

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return const StorageData(
          entries: [],
          settings: UserSettings(),
          signed: {},
          lastBackup: null,
          lastHours: 8.0,
        );
      }

      final settings = UserSettings.fromJson(decoded['settings'] as Map<String, dynamic>?);
      
      final rawSigned = decoded['signed'];
      final signedMap = <String, String>{};
      if (rawSigned is Map) {
        rawSigned.forEach((k, v) {
          if (k != null && v != null) {
            signedMap[k.toString()] = v.toString();
          }
        });
      }

      final lastBackup = (decoded['lastBackup'] as num?)?.toInt();
      final lastHours = (decoded['lastHours'] as num?)?.toDouble() ?? 8.0;

      // Map local file paths for entries
      final localPaths = <String, String>{};
      if (!kIsWeb && _filesDir != null) {
        final rawEntries = decoded['entries'];
        if (rawEntries is List) {
          for (final e in rawEntries) {
            if (e is Map<String, dynamic> && e['files'] is List) {
              for (final f in e['files']) {
                if (f is Map<String, dynamic>) {
                  final id = f['id']?.toString();
                  if (id != null) {
                    final path = '${_filesDir!.path}/$id';
                    if (File(path).existsSync()) {
                      localPaths[id] = path;
                    }
                  }
                }
              }
            }
          }
        }
      }

      final rawEntries = decoded['entries'];
      final entries = <LogEntry>[];
      if (rawEntries is List) {
        for (final item in rawEntries) {
          if (item is Map<String, dynamic>) {
            final entry = LogEntry.fromJson(item, localFilePaths: localPaths);
            entries.add(entry);
          }
        }
      }

      return StorageData(
        entries: entries,
        settings: settings,
        signed: signedMap,
        lastBackup: lastBackup,
        lastHours: lastHours,
      );
    } catch (e) {
      debugPrint('Error loading data: $e');
      return const StorageData(
        entries: [],
        settings: UserSettings(),
        signed: {},
        lastBackup: null,
        lastHours: 8.0,
      );
    }
  }

  Future<bool> saveData(StorageData data) async {
    if (_prefs == null) await init();

    final map = <String, dynamic>{
      'entries': data.entries.map((e) => e.toJson()).toList(),
      'settings': data.settings.toJson(),
      'signed': data.signed,
      'lastBackup': data.lastBackup,
      'lastHours': data.lastHours,
    };

    try {
      final jsonStr = jsonEncode(map);
      return await _prefs!.setString(AppConstants.appKey, jsonStr);
    } catch (e) {
      debugPrint('Error saving data: $e');
      return false;
    }
  }

  Future<String?> saveFileBytes(String id, Uint8List bytes) async {
    if (kIsWeb) {
      _webMemoryFiles[id] = bytes;
      return null;
    }

    if (_filesDir == null) await init();
    final filePath = '${_filesDir!.path}/$id';
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);
    return filePath;
  }

  Future<Uint8List?> getFileBytes(Attachment attachment) async {
    if (attachment.bytes != null && attachment.bytes!.isNotEmpty) {
      return attachment.bytes;
    }

    if (kIsWeb) {
      return _webMemoryFiles[attachment.id];
    }

    if (attachment.localPath != null && File(attachment.localPath!).existsSync()) {
      return await File(attachment.localPath!).readAsBytes();
    }

    if (_filesDir != null) {
      final path = '${_filesDir!.path}/${attachment.id}';
      final file = File(path);
      if (await file.exists()) {
        return await file.readAsBytes();
      }
    }

    return null;
  }

  Future<void> deleteFile(String id) async {
    if (kIsWeb) {
      _webMemoryFiles.remove(id);
      return;
    }

    if (_filesDir != null) {
      final file = File('${_filesDir!.path}/$id');
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  Future<int> getTotalStorageBytes(List<LogEntry> entries) async {
    int total = 0;
    final rawJson = _prefs?.getString(AppConstants.appKey);
    if (rawJson != null) {
      total += utf8.encode(rawJson).length;
    }

    for (final e in entries) {
      for (final f in e.files) {
        total += f.size;
      }
    }
    return total;
  }

  Future<void> eraseAllData() async {
    if (_prefs == null) await init();
    await _prefs!.remove(AppConstants.appKey);
    _webMemoryFiles.clear();

    if (!kIsWeb && _filesDir != null && await _filesDir!.exists()) {
      final entities = _filesDir!.listSync();
      for (final entity in entities) {
        if (entity is File) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    }
  }
}
