import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../models/attachment.dart';
import '../models/constants.dart';
import '../models/log_entry.dart';
import '../models/settings.dart';
import 'storage_service.dart';

class BackupResult {
  final int added;
  final int updated;
  final int filesAdded;
  final int filesMissing;
  final String? error;

  const BackupResult({
    this.added = 0,
    this.updated = 0,
    this.filesAdded = 0,
    this.filesMissing = 0,
    this.error,
  });

  bool get hasError => error != null;

  String get summary {
    final parts = <String>[];
    parts.add('$added new, $updated updated');
    if (filesAdded > 0) parts.add('$filesAdded file${filesAdded == 1 ? '' : 's'}');
    final base = 'Imported: ${parts.join(', ')}.';
    if (filesMissing > 0) {
      return '$base $filesMissing file${filesMissing == 1 ? ' was' : 's were'} not in that backup.';
    }
    return base;
  }

  bool get hasFilesWarning => filesMissing > 0 && filesAdded == 0;
}

class BackupService {
  static const int _maxBackupSizeBytes = 200 * 1024 * 1024; // 200 MB

  static Future<Uint8List> createBackup({
    required List<LogEntry> entries,
    required UserSettings settings,
    required Map<String, String> signed,
    required int? lastBackup,
    required double lastHours,
    required bool includeFiles,
  }) async {
    if (includeFiles) {
      // Check total size first
      int totalBytes = 0;
      for (final e in entries) {
        for (final f in e.files) {
          totalBytes += f.size;
        }
      }
      if (totalBytes > _maxBackupSizeBytes) {
        throw Exception(
          'Your files are too big for one backup (over ${(totalBytes / 1048576).toStringAsFixed(0)} MB). '
          'Untick "Include photos and files" and keep the originals separately.',
        );
      }
    }

    final payload = <String, dynamic>{
      'app': 'englog',
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'entries': entries.map((e) => e.toJson()).toList(),
      'settings': settings.toJson(),
      'signed': signed,
      'lastBackup': lastBackup,
      'lastHours': lastHours,
    };

    if (includeFiles) {
      final filesMap = <String, dynamic>{};
      for (final entry in entries) {
        for (final f in entry.files) {
          if (filesMap.containsKey(f.id)) continue;
          final bytes = await StorageService.instance.getFileBytes(f);
          if (bytes != null && bytes.isNotEmpty) {
            filesMap[f.id] = {
              'name': f.name,
              'type': f.type,
              'data': 'data:${f.type};base64,${base64Encode(bytes)}',
            };
          }
        }
      }
      payload['files'] = filesMap;
    }

    final jsonStr = jsonEncode(payload);
    return Uint8List.fromList(utf8.encode(jsonStr));
  }

  static Future<BackupResult> importBackup({
    required Uint8List fileBytes,
    required List<LogEntry> currentEntries,
    required UserSettings currentSettings,
    required Map<String, String> currentSigned,
  }) async {
    Map<String, dynamic> decoded;
    try {
      final jsonStr = utf8.decode(fileBytes);
      decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (_) {
      return const BackupResult(error: 'That file is not a valid EngLog backup.');
    }

    if (decoded['entries'] is! List) {
      return const BackupResult(error: 'That file is not a valid EngLog backup.');
    }

    int added = 0;
    int updated = 0;
    int filesAdded = 0;
    int filesMissing = 0;

    final fileStore = decoded['files'];
    final Map<String, dynamic> fileLookup = (fileStore is Map)
        ? fileStore.cast<String, dynamic>()
        : {};

    final incomingEntries = (decoded['entries'] as List)
        .whereType<Map<String, dynamic>>()
        .map((e) => LogEntry.fromJson(e))
        .where((e) => e.id.isNotEmpty && e.date.length == 10)
        .toList();

    for (final incoming in incomingEntries) {
      final idx = currentEntries.indexWhere((e) => e.id == incoming.id);

      bool shouldProcess;
      if (idx < 0) {
        currentEntries.add(incoming);
        added++;
        shouldProcess = true;
      } else if (incoming.updatedAt > currentEntries[idx].updatedAt) {
        currentEntries[idx] = incoming;
        updated++;
        shouldProcess = true;
      } else {
        shouldProcess = false;
      }

      if (shouldProcess) {
        for (final f in incoming.files) {
          // Check if file already exists locally
          final existing = await StorageService.instance.getFileBytes(f);
          if (existing != null) continue;

          final src = fileLookup[f.id];
          if (src is Map && src['data'] is String) {
            final dataUrl = src['data'] as String;
            if (dataUrl.startsWith('data:')) {
              try {
                final commaIdx = dataUrl.indexOf(',');
                if (commaIdx > -1) {
                  final b64 = dataUrl.substring(commaIdx + 1);
                  final bytes = base64Decode(b64);
                  await StorageService.instance.saveFileBytes(f.id, Uint8List.fromList(bytes));
                  filesAdded++;
                }
              } catch (e) {
                debugPrint('Error importing file ${f.id}: $e');
                filesMissing++;
              }
            } else {
              filesMissing++;
            }
          } else {
            filesMissing++;
          }
        }
      }
    }

    // Merge signed
    final incomingSigned = decoded['signed'];
    if (incomingSigned is Map) {
      incomingSigned.forEach((k, v) {
        final key = k.toString();
        if (!currentSigned.containsKey(key)) {
          currentSigned[key] = v.toString();
        }
      });
    }

    // Merge settings (only fill blank fields)
    final incomingSettings = decoded['settings'];
    // We return the data for the caller to merge settings
    decoded['_mergedEntries'] = currentEntries;

    return BackupResult(
      added: added,
      updated: updated,
      filesAdded: filesAdded,
      filesMissing: filesMissing,
    );
  }

  static UserSettings mergeSettings(UserSettings current, Map<String, dynamic>? incomingJson) {
    if (incomingJson == null) return current;
    final inc = UserSettings.fromJson(incomingJson);

    return current.copyWith(
      name: current.name.isEmpty ? inc.name : current.name,
      regNo: current.regNo.isEmpty ? inc.regNo : current.regNo,
      regDate: current.regDate.isEmpty ? inc.regDate : current.regDate,
      supervisor: current.supervisor.isEmpty ? inc.supervisor : current.supervisor,
      supNo: current.supNo.isEmpty ? inc.supNo : current.supNo,
      employer: current.employer.isEmpty ? inc.employer : current.employer,
      competencies: (current.competencies.length == AppConstants.defaultCompetencies.length &&
              current.competencies.every((c) => AppConstants.defaultCompetencies.contains(c)))
          ? (inc.competencies.isEmpty ? current.competencies : inc.competencies)
          : current.competencies,
    );
  }
}
