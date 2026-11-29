import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:intl/intl.dart';
import '../models/attachment.dart';
import '../models/log_entry.dart';
import '../models/settings.dart';
import 'storage_service.dart';

class DocxExportService {
  static final _shortDate = DateFormat('d MMM y');
  static final _monthLabel = DateFormat('MMMM y');

  static String _xe(String s) {
    return s
        .replaceAll(RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F]'), '')
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }

  static String _wRun(String text, {bool b = false, bool i = false, String? color, int? sz}) {
    final rpr = StringBuffer();
    if (b) rpr.write('<w:b/>');
    if (i) rpr.write('<w:i/>');
    if (color != null) rpr.write('<w:color w:val="$color"/>');
    if (sz != null) rpr.write('<w:sz w:val="$sz"/>');

    final lines = text.split('\n');
    final out = StringBuffer();
    for (int idx = 0; idx < lines.length; idx++) {
      out.write('<w:r>');
      if (rpr.isNotEmpty) out.write('<w:rPr>$rpr</w:rPr>');
      if (idx > 0) out.write('<w:br/>');
      out.write('<w:t xml:space="preserve">${_xe(lines[idx])}</w:t>');
      out.write('</w:r>');
    }
    return out.toString();
  }

  static String _wPara(String inner, {String? style, bool keepNext = false, int? before, int? after}) {
    final ppr = StringBuffer();
    if (style != null) ppr.write('<w:pStyle w:val="$style"/>');
    if (keepNext) ppr.write('<w:keepNext/>');
    if (before != null || after != null) {
      ppr.write('<w:spacing');
      if (before != null) ppr.write(' w:before="$before"');
      if (after != null) ppr.write(' w:after="$after"');
      ppr.write('/>');
    }
    return '<w:p>${ppr.isNotEmpty ? '<w:pPr>$ppr</w:pPr>' : ''}$inner</w:p>';
  }

  static String _wTable(List<int> widths, List<DocxRow> rows, {bool plain = false}) {
    String line(String c) => 'w:val="single" w:sz="4" w:space="0" w:color="$c"';
    final borders = plain
        ? '<w:tblBorders><w:insideH ${line("DDDDDD")}/><w:bottom ${line("DDDDDD")}/></w:tblBorders>'
        : '<w:tblBorders><w:top ${line("888888")}/><w:left ${line("888888")}/><w:bottom ${line("888888")}/><w:right ${line("888888")}/><w:insideH ${line("888888")}/><w:insideV ${line("888888")}/></w:tblBorders>';

    final totalWidth = widths.reduce((a, b) => a + b);
    final buf = StringBuffer();
    buf.write('<w:tbl><w:tblPr><w:tblW w:w="$totalWidth" w:type="dxa"/>$borders<w:tblLayout w:type="fixed"/><w:tblCellMar><w:top w:w="40" w:type="dxa"/><w:left w:w="90" w:type="dxa"/><w:bottom w:w="40" w:type="dxa"/><w:right w:w="90" w:type="dxa"/></w:tblCellMar></w:tblPr><w:tblGrid>');
    for (final w in widths) {
      buf.write('<w:gridCol w:w="$w"/>');
    }
    buf.write('</w:tblGrid>');

    for (final r in rows) {
      buf.write('<w:tr><w:trPr>${r.noSplit ? '<w:cantSplit/>' : ''}${r.header ? '<w:tblHeader/>' : ''}</w:trPr>');
      int ci = 0;
      for (final c in r.cells) {
        final span = c.span;
        int w = 0;
        for (int i = ci; i < ci + span && i < widths.length; i++) {
          w += widths[i];
        }
        ci += span;
        buf.write('<w:tc><w:tcPr><w:tcW w:w="$w" w:type="dxa"/>${span > 1 ? '<w:gridSpan w:val="$span"/>' : ''}${c.fill != null ? '<w:shd w:val="clear" w:color="auto" w:fill="${c.fill}"/>' : ''}</w:tcPr>${c.xml.isNotEmpty ? c.xml : _wPara('')}</w:tc>');
      }
      buf.write('</w:tr>');
    }
    buf.write('</w:tbl>');
    return buf.toString();
  }

  static Future<Uint8List> build({
    required List<LogEntry> entries,
    required UserSettings settings,
    required Map<String, String> signed,
    required String fromDate,
    required String toDate,
    required bool includePhotos,
  }) async {
    final media = <_DocxMedia>[];
    final embedded = <String>{};
    int picId = 1;

    final sorted = List<LogEntry>.from(entries)
      ..sort((a, b) => a.date.compareTo(b.date) != 0 ? a.date.compareTo(b.date) : a.createdAt.compareTo(b.createdAt));

    final totalHours = sorted.fold<double>(0.0, (sum, e) => sum + e.hours);

    Future<String> makeImageXml(Attachment f) async {
      if (!f.isImage) return '';
      final bytes = await StorageService.instance.getFileBytes(f);
      if (bytes == null || bytes.isEmpty) return '';

      int w = f.w > 0 ? f.w : 800;
      int h = f.h > 0 ? f.h : 600;

      final n = media.length + 1;
      final ext = f.type.contains('png') ? 'png' : 'jpg';
      final rid = 'rIdImg$n';
      final name = 'image$n.$ext';
      media.add(_DocxMedia(rid: rid, name: name, bytes: bytes));
      embedded.add(f.id);

      final k = [2952000.0 / w, 3240000.0 / h, 9525.0].reduce((a, b) => a < b ? a : b);
      final cx = (w * k).round();
      final cy = (h * k).round();
      final id = picId++;

      final drawing = '<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="$cx" cy="$cy"/><wp:docPr id="$id" name="Picture $id" descr="${_xe(f.name)}"/><wp:cNvGraphicFramePr><a:graphicFrameLocks noChangeAspect="1"/></wp:cNvGraphicFramePr><a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:pic><pic:nvPicPr><pic:cNvPr id="$id" name="${_xe(name)}"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed="$rid"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$cx" cy="$cy"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r>';
      return _wPara(drawing, before: 60, after: 60);
    }

    final body = StringBuffer();
    body.write(_wPara(_wRun('Professional experience logbook'), style: 'Heading1'));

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

    body.write(_wTable([2900, 6738], meta.map((r) => DocxRow(cells: [DocxCell(_wPara(_wRun(r[0], b: true))), DocxCell(_wPara(_wRun(r[1])))] )).toList(), plain: true));

    // Competency coverage
    body.write(_wPara(_wRun('Competency coverage'), style: 'Heading2'));
    final coverageMap = <String, List<LogEntry>>{};
    for (final c in settings.competencies) {
      coverageMap[c] = [];
    }
    for (final e in sorted) {
      for (final t in e.tags) {
        coverageMap.putIfAbsent(t, () => []).add(e);
      }
    }

    final covRows = <DocxRow>[
      DocxRow(header: true, cells: ['Competency', 'Entries', 'Hours'].map((t) => DocxCell(_wPara(_wRun(t, b: true)), fill: 'E6ECF5')).toList())
    ];
    coverageMap.forEach((cName, list) {
      final hours = list.fold<double>(0.0, (s, e) => s + e.hours);
      covRows.add(DocxRow(cells: [
        DocxCell(_wPara(_wRun(cName))),
        DocxCell(_wPara(_wRun(list.length.toString()))),
        DocxCell(_wPara(_wRun(hours.toStringAsFixed(hours.truncateToDouble() == hours ? 0 : 2)))),
      ]));
    });
    body.write(_wTable([6838, 1400, 1400], covRows));

    // Group entries by month
    final monthGroups = <String, List<LogEntry>>{};
    for (final e in sorted) {
      monthGroups.putIfAbsent(e.monthKey, () => []).add(e);
    }

    for (final entry in monthGroups.entries) {
      final mKey = entry.key;
      final mEntries = entry.value;

      body.write(_wPara(_wRun(_fmtMonthLabel(mKey)), style: 'Heading2'));
      final rows = <DocxRow>[
        DocxRow(header: true, cells: ['Date', 'Hours', 'Activity', 'Competencies'].map((t) => DocxCell(_wPara(_wRun(t, b: true)), fill: 'E6ECF5')).toList())
      ];

      for (final e in mEntries) {
        final actBuf = StringBuffer();
        if (e.project.isNotEmpty) {
          actBuf.write(_wPara(_wRun(e.project, i: true, color: '555555')));
        }
        if (e.type.key != 'quick') {
          actBuf.write(_wPara(_wRun(e.displayTitle, b: true)));
        }
        for (final part in e.parts) {
          final prefix = part.key.isNotEmpty ? (part.key.endsWith('?') ? '${part.key} ' : '${part.key}: ') : '';
          actBuf.write(_wPara((prefix.isNotEmpty ? _wRun(prefix, b: true) : '') + _wRun(part.value)));
        }
        for (final r in e.refs) {
          actBuf.write(_wPara(_wRun('Reference: ', b: true, sz: 19) + _wRun(r.formattedLine, sz: 19)));
        }

        if (includePhotos) {
          for (final f in e.files) {
            if (f.isImage) {
              actBuf.write(await makeImageXml(f));
            }
          }
        }

        final nonEmbeddedFiles = e.files.where((f) => !embedded.contains(f.id)).toList();
        if (nonEmbeddedFiles.isNotEmpty) {
          actBuf.write(_wPara(_wRun('Attached files: ', b: true, sz: 19) + _wRun(nonEmbeddedFiles.map((f) => f.name).join(', '), sz: 19)));
        }

        final hStr = e.hours.toStringAsFixed(e.hours.truncateToDouble() == e.hours ? 0 : 2);
        rows.add(DocxRow(
          noSplit: e.files.isEmpty,
          cells: [
            DocxCell(_wPara(_wRun(_fmtIsoShort(e.date)))),
            DocxCell(_wPara(_wRun(hStr))),
            DocxCell(actBuf.toString()),
            DocxCell(_wPara(_wRun(e.tags.join('; ')))),
          ],
        ));
      }

      final monthHours = mEntries.fold<double>(0.0, (s, e) => s + e.hours);
      final mHoursStr = monthHours.toStringAsFixed(monthHours.truncateToDouble() == monthHours ? 0 : 2);
      rows.add(DocxRow(cells: [
        DocxCell(_wPara(_wRun('Total', b: true)), fill: 'F2F2F2'),
        DocxCell(_wPara(_wRun(mHoursStr, b: true)), fill: 'F2F2F2'),
        DocxCell(_wPara(''), span: 2, fill: 'F2F2F2'),
      ]));

      body.write(_wTable([1300, 800, 5338, 2200], rows));
      body.write(_wPara(_wRun('Supervisor: ______________________    Signature: ______________________    Date: ______________', sz: 20), before: 200, after: 200));

      if (signed.containsKey(mKey)) {
        final signDate = signed[mKey]!;
        body.write(_wPara(_wRun('Marked as reviewed with supervisor in EngLog on ${_fmtIsoShort(signDate)}.', sz: 18, color: '555555')));
      }
    }

    const ns = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"';
    final documentXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document $ns><w:body>$body<w:sectPr><w:footerReference w:type="default" r:id="rIdFooter"/><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="567" w:footer="567" w:gutter="0"/></w:sectPr></w:body></w:document>';
    const wNs = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"';
    const stylesXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:styles $wNs><w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:sz w:val="21"/><w:szCs w:val="21"/><w:lang w:val="en-GB"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after="60" w:line="259" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults><w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style><w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:pPr><w:keepNext/><w:spacing w:before="0" w:after="160"/><w:outlineLvl w:val="0"/></w:pPr><w:rPr><w:b/><w:color w:val="17202E"/><w:sz w:val="40"/><w:szCs w:val="40"/></w:rPr></w:style><w:style w:type="paragraph" w:styleId="Heading2"><w:name w:val="heading 2"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:pPr><w:keepNext/><w:pBdr><w:bottom w:val="single" w:sz="8" w:space="2" w:color="1B4A99"/></w:pBdr><w:spacing w:before="320" w:after="120"/><w:outlineLvl w:val="1"/></w:pPr><w:rPr><w:b/><w:color w:val="1B4A99"/><w:sz w:val="28"/><w:szCs w:val="28"/></w:rPr></w:style></w:styles>';

    String fr(String o) => '<w:r><w:rPr><w:sz w:val="16"/><w:color w:val="666666"/></w:rPr>$o</w:r>';
    final footerTitle = 'EngLog logbook${settings.name.isNotEmpty ? " - ${settings.name}" : ""} - page ';
    final footerXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:ftr $wNs><w:p><w:pPr><w:jc w:val="center"/></w:pPr>${fr("<w:t xml:space=\"preserve\">${_xe(footerTitle)}</w:t>")}${fr("<w:fldChar w:fldCharType=\"begin\"/>")}${fr("<w:instrText xml:space=\"preserve\"> PAGE </w:instrText>")}${fr("<w:fldChar w:fldCharType=\"separate\"/>")}${fr("<w:t>1</w:t>")}${fr("<w:fldChar w:fldCharType=\"end\"/>")}</w:p></w:ftr>';

    final relsBuf = StringBuffer();
    relsBuf.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/><Relationship Id="rIdFooter" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" Target="footer1.xml"/>');
    for (final m in media) {
      relsBuf.write('<Relationship Id="${m.rid}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/${m.name}"/>');
    }
    relsBuf.write('</Relationships>');

    const typesXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Default Extension="jpg" ContentType="image/jpeg"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/><Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/><Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/></Types>';
    const rootRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>';

    final archive = Archive();
    void addText(String name, String content) {
      final bytes = utf8.encode(content);
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }

    addText('[Content_Types].xml', typesXml);
    addText('_rels/.rels', rootRels);
    addText('word/document.xml', documentXml);
    addText('word/styles.xml', stylesXml);
    addText('word/footer1.xml', footerXml);
    addText('word/_rels/document.xml.rels', relsBuf.toString());

    for (final m in media) {
      archive.addFile(ArchiveFile('word/media/${m.name}', m.bytes.length, m.bytes));
    }

    final zipBytes = ZipEncoder().encode(archive);
    return Uint8List.fromList(zipBytes ?? []);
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

class DocxRow {
  final List<DocxCell> cells;
  final bool header;
  final bool noSplit;

  const DocxRow({required this.cells, this.header = false, this.noSplit = true});
}

class DocxCell {
  final String xml;
  final int span;
  final String? fill;

  const DocxCell(this.xml, {this.span = 1, this.fill});
}

class _DocxMedia {
  final String rid;
  final String name;
  final Uint8List bytes;

  const _DocxMedia({required this.rid, required this.name, required this.bytes});
}
