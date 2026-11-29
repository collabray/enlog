import 'attachment.dart';
import 'entry_type.dart';
import 'external_reference.dart';

class LogEntry {
  final String id;
  final String date; // YYYY-MM-DD
  final double hours;
  final String project;
  final EntryType type;
  final String title;
  final List<String> tags;
  final Map<String, String> sectionTexts;
  final List<Attachment> files;
  final List<ExternalReference> refs;
  final int createdAt;
  final int updatedAt;

  const LogEntry({
    required this.id,
    required this.date,
    required this.hours,
    this.project = '',
    required this.type,
    this.title = '',
    this.tags = const [],
    this.sectionTexts = const {},
    this.files = const [],
    this.refs = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  String get monthKey => date.length >= 7 ? date.substring(0, 7) : '';

  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    final txt = (sectionTexts['text'] ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (txt.isNotEmpty) {
      return txt.length > 70 ? '${txt.substring(0, 67)}...' : txt;
    }
    return 'Untitled entry';
  }

  List<MapEntry<String, String>> get parts {
    if (type == EntryType.quick) {
      final t = sectionTexts['text']?.trim() ?? '';
      return t.isNotEmpty ? [MapEntry('', t)] : [];
    }
    final out = <MapEntry<String, String>>[];
    for (final def in type.sections) {
      final val = sectionTexts[def.key]?.trim() ?? '';
      if (val.isNotEmpty) {
        out.add(MapEntry(def.label, val));
      }
    }
    return out;
  }

  bool matchesSearch(String query) {
    if (query.trim().isEmpty) return true;
    final q = query.trim().toLowerCase();
    final combined = StringBuffer();
    combined.write('$project $title ');
    for (final v in sectionTexts.values) {
      combined.write('$v ');
    }
    combined.write(tags.join(' '));
    combined.write(' ');
    for (final f in files) {
      combined.write('${f.name} ');
    }
    for (final r in refs) {
      combined.write('${r.name} ${r.rev} ${r.tool} ${r.link} ');
    }
    return combined.toString().toLowerCase().contains(q);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'date': date,
      'hours': hours,
      'project': project,
      'type': type.key,
      'title': title,
      'tags': tags,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'files': files.map((f) => f.toJson()).toList(),
      'refs': refs.map((r) => r.toJson()).toList(),
    };
    for (final entry in sectionTexts.entries) {
      if (entry.value.trim().isNotEmpty) {
        map[entry.key] = entry.value.trim();
      }
    }
    return map;
  }

  factory LogEntry.fromJson(Map<String, dynamic> json, {Map<String, String>? localFilePaths}) {
    final type = EntryType.fromKey((json['type'] ?? 'quick').toString());
    final sectionTexts = <String, String>{};
    const textKeys = [
      'text', 's', 't', 'a', 'r', 'e',
      'w', 'sw', 'nw',
      'cp', 'ci', 'cm', 'cr', 'cc',
      'dr', 'dk', 'dd', 'ds', 'dn'
    ];
    for (final k in textKeys) {
      if (json.containsKey(k) && json[k] != null) {
        final val = json[k].toString().trim();
        if (val.isNotEmpty) {
          sectionTexts[k] = val;
        }
      }
    }

    final rawFiles = json['files'];
    final filesList = <Attachment>[];
    if (rawFiles is List) {
      for (final f in rawFiles) {
        if (f is Map<String, dynamic>) {
          final id = f['id']?.toString() ?? '';
          filesList.add(Attachment.fromJson(f, localPath: localFilePaths?[id]));
        }
      }
    }

    final rawRefs = json['refs'];
    final refsList = <ExternalReference>[];
    if (rawRefs is List) {
      for (final r in rawRefs) {
        if (r is Map<String, dynamic>) {
          final ref = ExternalReference.fromJson(r);
          if (ref.isNotEmpty) {
            refsList.add(ref);
          }
        }
      }
    }

    final rawTags = json['tags'];
    final tagsList = <String>[];
    if (rawTags is List) {
      for (final t in rawTags) {
        if (t != null && t.toString().trim().isNotEmpty) {
          tagsList.add(t.toString().trim());
        }
      }
    }

    final rawHours = (json['hours'] as num?)?.toDouble() ?? 0.0;
    final clampedHours = rawHours.clamp(0.0, 24.0);

    final cAt = (json['createdAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch;
    final uAt = (json['updatedAt'] as num?)?.toInt() ?? cAt;

    return LogEntry(
      id: (json['id'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      hours: clampedHours,
      project: (json['project'] ?? '').toString(),
      type: type,
      title: (json['title'] ?? '').toString(),
      tags: tagsList,
      sectionTexts: sectionTexts,
      files: filesList,
      refs: refsList,
      createdAt: cAt,
      updatedAt: uAt,
    );
  }

  LogEntry copyWith({
    String? id,
    String? date,
    double? hours,
    String? project,
    EntryType? type,
    String? title,
    List<String>? tags,
    Map<String, String>? sectionTexts,
    List<Attachment>? files,
    List<ExternalReference>? refs,
    int? createdAt,
    int? updatedAt,
  }) {
    return LogEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      hours: hours ?? this.hours,
      project: project ?? this.project,
      type: type ?? this.type,
      title: title ?? this.title,
      tags: tags ?? this.tags,
      sectionTexts: sectionTexts ?? this.sectionTexts,
      files: files ?? this.files,
      refs: refs ?? this.refs,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
