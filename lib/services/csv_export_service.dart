import 'dart:convert';
import 'dart:typed_data';
import '../models/log_entry.dart';

class CsvExportService {
  static String _safeCell(String? value) {
    var v = value ?? '';
    // Prevent Excel formula injection
    if (v.isNotEmpty && RegExp(r'^[=+\-@\t\r]').hasMatch(v)) {
      v = "'$v";
    }
    // Escape double quotes
    return '"${v.replaceAll('"', '""')}"';
  }

  static Uint8List generate(List<LogEntry> entries) {
    final rows = <List<String>>[
      ['Date', 'Hours', 'Project', 'Type', 'Title', 'Details', 'Competencies', 'Attached files', 'References']
    ];

    final sorted = List<LogEntry>.from(entries)
      ..sort((a, b) => a.date.compareTo(b.date) != 0 ? a.date.compareTo(b.date) : a.createdAt.compareTo(b.createdAt));

    for (final e in sorted) {
      final details = e.parts.map((p) => (p.key.isNotEmpty ? '${p.key}: ' : '') + p.value).join('\n');
      final hStr = e.hours.toStringAsFixed(e.hours.truncateToDouble() == e.hours ? 0 : 2);
      rows.add([
        e.date,
        hStr,
        e.project,
        e.type.label,
        e.type.key == 'quick' ? '' : e.title,
        details,
        e.tags.join('; '),
        e.files.map((f) => f.name).join('; '),
        e.refs.map((r) => r.formattedLine).join('; '),
      ]);
    }

    final csvContent = rows.map((r) => r.map(_safeCell).join(',')).join('\r\n');
    // Prepend UTF-8 BOM (\uFEFF)
    final bom = [0xEF, 0xBB, 0xBF];
    final csvBytes = utf8.encode(csvContent);
    return Uint8List.fromList([...bom, ...csvBytes]);
  }
}
