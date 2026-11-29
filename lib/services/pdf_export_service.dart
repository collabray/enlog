import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/log_entry.dart';
import '../models/settings.dart';
import 'storage_service.dart';

class PdfExportService {
  static final _shortDate = DateFormat('d MMM y');
  static final _monthLabel = DateFormat('MMMM y');

  static Future<Uint8List> generate({
    required List<LogEntry> entries,
    required UserSettings settings,
    required Map<String, String> signed,
    required String fromDate,
    required String toDate,
    required bool includePhotos,
  }) async {
    final pdf = pw.Document();

    final sorted = List<LogEntry>.from(entries)
      ..sort((a, b) => a.date.compareTo(b.date) != 0 ? a.date.compareTo(b.date) : a.createdAt.compareTo(b.createdAt));

    final totalHours = sorted.fold<double>(0.0, (sum, e) => sum + e.hours);

    // Pre-load images if needed
    final imageBytesMap = <String, Uint8List>{};
    if (includePhotos) {
      for (final e in sorted) {
        for (final f in e.files) {
          if (f.isImage) {
            final bytes = await StorageService.instance.getFileBytes(f);
            if (bytes != null && bytes.isNotEmpty) {
              imageBytesMap[f.id] = bytes;
            }
          }
        }
      }
    }

    final meta = <List<String>>[
      if (settings.name.isNotEmpty) ['Name', settings.name],
      if (settings.regNo.isNotEmpty || settings.regDate.isNotEmpty)
        [
          'Graduate Engineer registration',
          [settings.regNo, settings.regDate.isNotEmpty ? _fmtIsoShort(settings.regDate) : ''].where((s) => s.isNotEmpty).join(', ')
        ],
      if (settings.supervisor.isNotEmpty || settings.supNo.isNotEmpty)
        ['Supervisor', [settings.supervisor, settings.supNo].where((s) => s.isNotEmpty).join(', ')],
      if (settings.employer.isNotEmpty) ['Employer', settings.employer],
      [
        'Period covered',
        '${fromDate.isNotEmpty ? _fmtIsoShort(fromDate) : "Start"} to ${toDate.isNotEmpty ? _fmtIsoShort(toDate) : "today"}'
      ],
      ['Total hours', totalHours.toStringAsFixed(totalHours.truncateToDouble() == totalHours ? 0 : 2)],
      ['Entries', sorted.length.toString()],
    ];

    // Competency coverage
    final coverageMap = <String, List<LogEntry>>{};
    for (final c in settings.competencies) {
      coverageMap[c] = [];
    }
    for (final e in sorted) {
      for (final t in e.tags) {
        coverageMap.putIfAbsent(t, () => []).add(e);
      }
    }

    // Month groups
    final monthGroups = <String, List<LogEntry>>{};
    for (final e in sorted) {
      monthGroups.putIfAbsent(e.monthKey, () => []).add(e);
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        footer: (context) {
          final subtitle = settings.name.isNotEmpty ? ' - ${settings.name}' : '';
          return pw.Container(
            alignment: pw.Alignment.center,
            margin: const pw.EdgeInsets.only(top: 10),
            child: pw.Text(
              'EngLog logbook$subtitle - page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          );
        },
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Professional experience logbook',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
            ),
          ),
          pw.Table(
            border: pw.TableBorder(
              bottom: const pw.BorderSide(color: PdfColors.grey400, width: 0.5),
              insideHorizontal: const pw.BorderSide(color: PdfColors.grey300, width: 0.5),
            ),
            columnWidths: {
              0: const pw.FlexColumnWidth(3),
              1: const pw.FlexColumnWidth(7),
            },
            children: meta.map((r) {
              return pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                    child: pw.Text(r[0], style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                    child: pw.Text(r[1], style: const pw.TextStyle(fontSize: 10)),
                  ),
                ],
              );
            }).toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Header(
            level: 1,
            child: pw.Text(
              'Competency coverage',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
            ),
          ),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
            columnWidths: {
              0: const pw.FlexColumnWidth(7),
              1: const pw.FlexColumnWidth(1.5),
              2: const pw.FlexColumnWidth(1.5),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFE6ECF5)),
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text('Competency', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text('Entries', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text('Hours', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  ),
                ],
              ),
              ...coverageMap.entries.map((entry) {
                final cName = entry.key;
                final list = entry.value;
                final hours = list.fold<double>(0.0, (s, e) => s + e.hours);
                return pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(cName, style: const pw.TextStyle(fontSize: 9)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(list.length.toString(), style: const pw.TextStyle(fontSize: 9)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(hours.toStringAsFixed(hours.truncateToDouble() == hours ? 0 : 2), style: const pw.TextStyle(fontSize: 9)),
                    ),
                  ],
                );
              }),
            ],
          ),
          pw.SizedBox(height: 20),

          // Monthly tables
          ...monthGroups.entries.map((entry) {
            final mKey = entry.key;
            final mEntries = entry.value;
            final monthHours = mEntries.fold<double>(0.0, (s, e) => s + e.hours);

            return pw.Column(
              crossContent: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(height: 12),
                pw.Header(
                  level: 1,
                  child: pw.Text(
                    _fmtMonthLabel(mKey),
                    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
                  ),
                ),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(1.4),
                    1: const pw.FlexColumnWidth(0.9),
                    2: const pw.FlexColumnWidth(5.5),
                    3: const pw.FlexColumnWidth(2.2),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFE6ECF5)),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('Date', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('Hours', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('Activity', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('Competencies', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                      ],
                    ),
                    ...mEntries.map((e) {
                      final hStr = e.hours.toStringAsFixed(e.hours.truncateToDouble() == e.hours ? 0 : 2);
                      return pw.TableRow(
                        children: [
                          pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(_fmtIsoShort(e.date), style: const pw.TextStyle(fontSize: 8))),
                          pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(hStr, style: const pw.TextStyle(fontSize: 8))),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                if (e.project.isNotEmpty)
                                  pw.Text(e.project, style: pw.TextStyle(fontStyle: pw.FontStyle.italic, fontSize: 8, color: PdfColors.grey700)),
                                if (e.type.key != 'quick')
                                  pw.Text(e.displayTitle, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5)),
                                ...e.parts.map((part) {
                                  final prefix = part.key.isNotEmpty ? (part.key.endsWith('?') ? '${part.key} ' : '${part.key}: ') : '';
                                  return pw.RichText(
                                    text: pw.TextSpan(
                                      children: [
                                        if (prefix.isNotEmpty)
                                          pw.TextSpan(text: prefix, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8)),
                                        pw.TextSpan(text: part.value, style: const pw.TextStyle(fontSize: 8)),
                                      ],
                                    ),
                                  );
                                }),
                                ...e.refs.map((r) => pw.Text('Reference: ${r.formattedLine}', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey800))),
                                if (includePhotos)
                                  ...e.files.where((f) => f.isImage && imageBytesMap.containsKey(f.id)).map((f) {
                                    final imgBytes = imageBytesMap[f.id]!;
                                    return pw.Container(
                                      margin: const pw.EdgeInsets.only(top: 4, bottom: 4),
                                      constraints: const pw.BoxConstraints(maxHeight: 140, maxWidth: 200),
                                      child: pw.Image(pw.MemoryImage(imgBytes), fit: pw.BoxFit.contain),
                                    );
                                  }),
                                if (e.files.where((f) => !(includePhotos && f.isImage)).isNotEmpty)
                                  pw.Text(
                                    'Attached files: ${e.files.where((f) => !(includePhotos && f.isImage)).map((f) => f.name).join(", ")}',
                                    style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey800),
                                  ),
                              ],
                            ),
                          ),
                          pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(e.tags.join('; '), style: const pw.TextStyle(fontSize: 8))),
                        ],
                      );
                    }),
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF2F2F2)),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('Total', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(monthHours.toStringAsFixed(monthHours.truncateToDouble() == monthHours ? 0 : 2), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Container(),
                        pw.Container(),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Text('Supervisor: ______________________    Signature: ______________________    Date: ______________', style: const pw.TextStyle(fontSize: 8.5)),
                if (signed.containsKey(mKey))
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 3),
                    child: pw.Text('Marked as reviewed with supervisor in EngLog on ${_fmtIsoShort(signed[mKey]!)}.', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
                  ),
                pw.SizedBox(height: 14),
              ],
            );
          }),
        ],
      ),
    );

    return pdf.save();
  }

  static Future<void> printReport({
    required List<LogEntry> entries,
    required UserSettings settings,
    required Map<String, String> signed,
    required String fromDate,
    required String toDate,
    required bool includePhotos,
  }) async {
    final bytes = await generate(
      entries: entries,
      settings: settings,
      signed: signed,
      fromDate: fromDate,
      toDate: toDate,
      includePhotos: includePhotos,
    );
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
      name: 'EngLog_${settings.name.replaceAll(RegExp(r'\W+'), '_')}_$fromDate-to-$toDate.pdf',
    );
  }

  static String _fmtIsoShort(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return _shortDate.format(dt);
    } catch (_) {
      return iso;
    }
  }

  static String _fmtMonthLabel(String monthKey) {
    try {
      final dt = DateTime.parse('$monthKey-01');
      return _monthLabel.format(dt);
    } catch (_) {
      return monthKey;
    }
  }
}
