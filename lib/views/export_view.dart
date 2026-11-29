import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/backup_service.dart';
import '../services/csv_export_service.dart';
import '../services/docx_export_service.dart';
import '../services/pdf_export_service.dart';
import '../state/app_state.dart';
import '../widgets/toast.dart';
import 'package:file_picker/file_picker.dart';

class ExportView extends StatefulWidget {
  const ExportView({super.key});

  @override
  State<ExportView> createState() => _ExportViewState();
}

class _ExportViewState extends State<ExportView> {
  TextEditingController? _fromCtrl;
  TextEditingController? _toCtrl;
  bool _includePhotosDoc = true;
  bool _includeFilesBackup = true;
  bool _loadingWord = false;
  bool _loadingPdf = false;
  bool _loadingCsv = false;
  bool _loadingBackup = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final firstDate = state.settings.regDate.isNotEmpty
        ? state.settings.regDate
        : state.entries.isNotEmpty
            ? (state.entries.map((e) => e.date).toList()..sort()).first
            : AppState.todayIso;
    _fromCtrl = TextEditingController(text: firstDate);
    _toCtrl = TextEditingController(text: AppState.todayIso);
  }

  @override
  void dispose() {
    _fromCtrl?.dispose();
    _toCtrl?.dispose();
    super.dispose();
  }

  List<dynamic> _rangeEntries(AppState state) {
    final from = _fromCtrl?.text ?? '0000-01-01';
    final to = _toCtrl?.text ?? '9999-12-31';
    return state.entries
        .where((e) => e.date.compareTo(from) >= 0 && e.date.compareTo(to) <= 0)
        .toList();
  }

  Future<void> _shareBytes(Uint8List bytes, String filename, String mimeType) async {
    if (kIsWeb) {
      ToastService.show(context, 'Download started.');
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path, mimeType: mimeType)], subject: filename);
    } catch (e) {
      if (mounted) ToastService.show(context, 'Could not share the file: $e', isError: true);
    }
  }

  Future<void> _buildWord(AppState state) async {
    final entries = _rangeEntries(state);
    if (entries.isEmpty) {
      ToastService.show(context, 'No entries in this date range.', isError: true);
      return;
    }
    setState(() => _loadingWord = true);
    try {
      final docxBytes = await DocxExportService.build(
        entries: entries.cast(),
        settings: state.settings,
        signed: state.signed,
        fromDate: _fromCtrl?.text ?? '',
        toDate: _toCtrl?.text ?? '',
        includePhotos: _includePhotosDoc,
      );
      final name = _fileBase(state);
      await _shareBytes(docxBytes, '$name.docx', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document');
      if (mounted) ToastService.show(context, 'Word file ready.');
    } catch (e) {
      if (mounted) ToastService.show(context, 'Could not build the Word file: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loadingWord = false);
    }
  }

  Future<void> _buildPdf(AppState state) async {
    final entries = _rangeEntries(state);
    if (entries.isEmpty) {
      ToastService.show(context, 'No entries in this date range.', isError: true);
      return;
    }
    setState(() => _loadingPdf = true);
    try {
      await PdfExportService.printReport(
        entries: entries.cast(),
        settings: state.settings,
        signed: state.signed,
        fromDate: _fromCtrl?.text ?? '',
        toDate: _toCtrl?.text ?? '',
        includePhotos: _includePhotosDoc,
      );
      if (mounted) ToastService.show(context, 'PDF ready.');
    } catch (e) {
      if (mounted) ToastService.show(context, 'Could not build the PDF: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loadingPdf = false);
    }
  }

  Future<void> _buildCsv(AppState state) async {
    final entries = _rangeEntries(state);
    if (entries.isEmpty) {
      ToastService.show(context, 'No entries in this date range.', isError: true);
      return;
    }
    setState(() => _loadingCsv = true);
    try {
      final csvBytes = CsvExportService.generate(entries.cast());
      final name = _fileBase(state);
      await _shareBytes(csvBytes, '$name.csv', 'text/csv');
      if (mounted) ToastService.show(context, 'CSV downloaded.');
    } catch (e) {
      if (mounted) ToastService.show(context, 'Could not build the CSV.', isError: true);
    } finally {
      if (mounted) setState(() => _loadingCsv = false);
    }
  }

  Future<void> _doBackup(AppState state) async {
    setState(() => _loadingBackup = true);
    try {
      final backupBytes = await BackupService.createBackup(
        entries: state.entries,
        settings: state.settings,
        signed: state.signed,
        lastBackup: state.lastBackup,
        lastHours: state.lastHours,
        includeFiles: _includeFilesBackup,
      );
      final name = 'englog-backup-${AppState.todayIso}.json';
      await state.markBackupDone();
      await _shareBytes(backupBytes, name, 'application/json');
      if (mounted) ToastService.show(context, 'Backup downloaded. Keep it somewhere safe.');
    } catch (e) {
      if (mounted) ToastService.show(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _loadingBackup = false);
    }
  }

  Future<void> _doImport(AppState state) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final bytes = result.files.first.bytes;
      if (bytes == null) {
        ToastService.show(context, 'Could not read that file.', isError: true);
        return;
      }

      final backupResult = await state.importBackup(bytes);
      if (mounted) {
        if (backupResult.hasError) {
          ToastService.show(context, backupResult.error!, isError: true);
        } else {
          ToastService.show(context, backupResult.summary, isError: backupResult.hasFilesWarning);
        }
      }
    } catch (e) {
      if (mounted) ToastService.show(context, 'Could not read that file.', isError: true);
    }
  }

  String _fileBase(AppState state) {
    final name = (state.settings.name.trim().isEmpty ? 'logbook' : state.settings.name.trim())
        .replaceAll(RegExp(r'\W+'), '_');
    final from = _fromCtrl?.text ?? 'start';
    final to = _toCtrl?.text ?? 'today';
    return 'EngLog_${name}_${from}_to_$to';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final rangeCount = _rangeEntries(state).length;

    final lastBackupStr = state.lastBackup != null
        ? 'Last backup ${_fmtTimestamp(state.lastBackup!)}'
        : 'No backup yet';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text('Export and backup', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Turn your entries into a document for your supervisor and for EBK, or keep a backup.',
            style: TextStyle(fontSize: 13, color: colorScheme.onSurface.withOpacity(0.6))),
        const SizedBox(height: 14),

        // Logbook document card
        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Logbook document', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text('$rangeCount entr${rangeCount == 1 ? "y" : "ies"} in range',
                        style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.6))),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('From', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                              const SizedBox(height: 4),
                              TextField(
                                controller: _fromCtrl,
                                decoration: const InputDecoration(hintText: 'YYYY-MM-DD', isDense: true),
                                keyboardType: TextInputType.datetime,
                                onChanged: (_) => setState(() {}),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('To', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                              const SizedBox(height: 4),
                              TextField(
                                controller: _toCtrl,
                                decoration: const InputDecoration(hintText: 'YYYY-MM-DD', isDense: true),
                                keyboardType: TextInputType.datetime,
                                onChanged: (_) => setState(() {}),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      value: _includePhotosDoc,
                      onChanged: (v) => setState(() => _includePhotosDoc = v ?? true),
                      title: const Text('Include photos in the document', style: TextStyle(fontSize: 13)),
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton(
                          onPressed: _loadingWord ? null : () => _buildWord(state),
                          child: _loadingWord
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Download Word file'),
                        ),
                        OutlinedButton(
                          onPressed: _loadingPdf ? null : () => _buildPdf(state),
                          child: _loadingPdf
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Print or save as PDF'),
                        ),
                        OutlinedButton(
                          onPressed: _loadingCsv ? null : () => _buildCsv(state),
                          child: _loadingCsv
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Download CSV'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Each month ends with a line for your supervisor to sign. Ask EBK and your supervisor whether they want a particular layout before you submit.',
                      style: TextStyle(fontSize: 11, color: colorScheme.onSurface.withOpacity(0.55)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Backup card
        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Backup and moving between devices', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text(lastBackupStr, style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.6))),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your entries and files are saved only in this browser on this device. To use EngLog on your phone and laptop, download a backup here, then open it on the other device with Import. Entries merge, so nothing is overwritten by an older copy.',
                      style: TextStyle(fontSize: 13, color: colorScheme.onSurface.withOpacity(0.65)),
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      value: _includeFilesBackup,
                      onChanged: (v) => setState(() => _includeFilesBackup = v ?? true),
                      title: const Text('Include photos and files (makes the backup bigger)', style: TextStyle(fontSize: 13)),
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton(
                          onPressed: _loadingBackup ? null : () => _doBackup(state),
                          child: _loadingBackup
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Download backup'),
                        ),
                        OutlinedButton(
                          onPressed: () => _doImport(state),
                          child: const Text('Import backup'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _fmtTimestamp(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}
