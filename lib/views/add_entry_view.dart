import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../models/attachment.dart';
import '../models/constants.dart';
import '../models/entry_type.dart';
import '../models/external_reference.dart';
import '../models/log_entry.dart';
import '../services/attachment_service.dart';
import '../services/storage_service.dart';
import '../state/app_state.dart';
import '../widgets/toast.dart';
import 'package:speech_to_text/speech_to_text.dart';

class AddEntryView extends StatefulWidget {
  final LogEntry? editingEntry;
  final bool startAsStar;

  const AddEntryView({super.key, this.editingEntry, this.startAsStar = false});

  @override
  State<AddEntryView> createState() => AddEntryViewState();
}

class AddEntryViewState extends State<AddEntryView> {
  late EntryType _mode;
  late TextEditingController _dateCtrl;
  late TextEditingController _hoursCtrl;
  late TextEditingController _projectCtrl;
  late TextEditingController _titleCtrl;
  final Map<String, TextEditingController> _sectionCtrls = {};
  Set<String> _selectedTags = {};
  List<Attachment> _draftFiles = [];
  List<ExternalReference> _draftRefs = [];
  Set<String> _removedFileIds = {};
  bool _saving = false;

  final _imagePicker = ImagePicker();
  final _stt = SpeechToText();
  bool _sttAvailable = false;
  String? _listeningKey;

  @override
  void initState() {
    super.initState();
    final e = widget.editingEntry;
    _mode = e?.type ?? (widget.startAsStar ? EntryType.star : EntryType.quick);

    final today = AppState.todayIso;
    _dateCtrl = TextEditingController(text: e?.date ?? today);
    _hoursCtrl = TextEditingController(
      text: e != null ? _fmtHours(e.hours) : '8',
    );
    _projectCtrl = TextEditingController(text: e?.project ?? '');
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _selectedTags = Set<String>.from(e?.tags ?? []);
    _draftFiles = e != null ? List<Attachment>.from(e.files) : [];
    _draftRefs = e != null ? List<ExternalReference>.from(e.refs) : [];

    // Build section controllers
    for (final type in EntryType.values) {
      for (final sec in type.sections) {
        _sectionCtrls.putIfAbsent(
          sec.key,
          () => TextEditingController(text: e?.sectionTexts[sec.key] ?? ''),
        );
      }
    }

    _initStt();
  }

  Future<void> _initStt() async {
    if (kIsWeb) return;
    final available = await _stt.initialize(
      onStatus: (status) {
        // 'done' or 'notListening' means the engine stopped on its own
        if (status == SpeechToText.doneStatus ||
            status == SpeechToText.notListeningStatus) {
          if (mounted) setState(() => _listeningKey = null);
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() => _listeningKey = null);
          // Only show a toast for real errors, not the benign "no match" error
          if (error.errorMsg != 'error_no_match') {
            ToastService.show(context, 'Dictation stopped: ${error.errorMsg}',
                isError: true);
          }
        }
      },
    );
    if (mounted) setState(() => _sttAvailable = available);
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _hoursCtrl.dispose();
    _projectCtrl.dispose();
    _titleCtrl.dispose();
    for (final c in _sectionCtrls.values) {
      c.dispose();
    }
    if (_listeningKey != null) _stt.stop();
    super.dispose();
  }

  String _fmtHours(double h) =>
      h == h.truncateToDouble() ? h.toInt().toString() : h.toString();

  void _setMode(EntryType mode) {
    setState(() {
      _mode = mode;
      if (_selectedTags.isEmpty) {
        final state = context.read<AppState>();
        List<String> keywords = [];
        if (mode == EntryType.calc) keywords = ['technical'];
        if (mode == EntryType.design) keywords = ['design'];
        if (keywords.isNotEmpty) {
          _selectedTags = Set<String>.from(state.matchTagsForKeywords(keywords));
        }
      }
    });
    _stopListening();
  }

  Future<void> _pickCamera() async {
    try {
      final xFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (xFile != null) await _ingestFile(await xFile.readAsBytes(), xFile.name, xFile.mimeType ?? 'image/jpeg');
    } catch (e) {
      if (mounted) ToastService.show(context, 'Could not access the camera.', isError: true);
    }
  }

  Future<void> _pickFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(allowMultiple: true, withData: true);
      if (result == null) return;
      for (final pf in result.files) {
        final bytes = pf.bytes;
        if (bytes != null) {
          await _ingestFile(bytes, pf.name, pf.extension != null ? _mimeFromExt(pf.extension!) : 'application/octet-stream');
        }
      }
    } catch (e) {
      if (mounted) ToastService.show(context, 'Could not open the file picker.', isError: true);
    }
  }

  String _mimeFromExt(String ext) {
    switch (ext.toLowerCase()) {
      case 'jpg': case 'jpeg': return 'image/jpeg';
      case 'png': return 'image/png';
      case 'gif': return 'image/gif';
      case 'webp': return 'image/webp';
      case 'pdf': return 'application/pdf';
      case 'csv': return 'text/csv';
      case 'xlsx': return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'docx': return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      default: return 'application/octet-stream';
    }
  }

  Future<void> _ingestFile(Uint8List bytes, String name, String mime) async {
    if (_draftFiles.length >= AppConstants.maxFilesPerEntry) {
      if (mounted) ToastService.show(context, 'You can attach up to ${AppConstants.maxFilesPerEntry} files to one entry.', isError: true);
      return;
    }
    try {
      final att = await AttachmentService.processFile(bytes: bytes, fileName: name, mimeType: mime);
      setState(() => _draftFiles.add(att));
    } catch (e) {
      if (mounted) ToastService.show(context, e.toString(), isError: true);
    }
  }

  void _removeFile(String id) {
    final att = _draftFiles.firstWhere((f) => f.id == id, orElse: () => Attachment(id: id, name: '', type: '', size: 0));
    if (widget.editingEntry?.files.any((f) => f.id == id) == true) {
      _removedFileIds.add(id);
    }
    setState(() => _draftFiles.removeWhere((f) => f.id == id));
  }

  void _addRef() {
    if (_draftRefs.length >= AppConstants.maxRefsPerEntry) return;
    setState(() => _draftRefs.add(const ExternalReference()));
  }

  void _updateRef(int i, ExternalReference ref) {
    setState(() => _draftRefs[i] = ref);
  }

  void _removeRef(int i) {
    setState(() => _draftRefs.removeAt(i));
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  void _applyTemplate(int index) {
    final tpl = AppConstants.templates[index];
    final ctrl = _sectionCtrls['text']!;
    final existing = ctrl.text.trim();
    ctrl.text = existing.isNotEmpty ? '$existing\n\n${tpl.text}' : tpl.text;
    ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length);

    final state = context.read<AppState>();
    final matched = state.matchTagsForKeywords(tpl.keywords);
    setState(() {
      for (final t in matched) {
        _selectedTags.add(t);
      }
    });
  }

  Future<void> _toggleMic(String sectionKey) async {
    if (!_sttAvailable) return;
    if (_listeningKey == sectionKey) {
      await _stopListening();
      return;
    }
    await _stopListening();
    try {
      await _stt.listen(
        onResult: (result) {
          // Append every partial result so the user sees live feedback, then
          // let the final result overwrite to avoid duplicates.
          final ctrl = _sectionCtrls[sectionKey];
          if (ctrl == null || result.recognizedWords.isEmpty) return;
          if (result.finalResult) {
            final cur = ctrl.text;
            final add = result.recognizedWords;
            ctrl.text =
                (cur.isNotEmpty && !cur.endsWith(' ')) ? '$cur $add ' : '$cur$add ';
            ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length);
          }
        },
        // Allow up to 3 minutes of continuous dictation; pause detection at 5 s.
        listenFor: const Duration(minutes: 3),
        pauseFor: const Duration(seconds: 5),
        // Use device locale so it works on all devices without a hard-coded locale
        localeId: null,
        partialResults: true,
        cancelOnError: false,
      );
      if (_stt.isListening) {
        setState(() => _listeningKey = sectionKey);
        ToastService.show(context, 'Listening… tap the microphone again to stop.');
      } else {
        ToastService.show(context, 'Could not start dictation.', isError: true);
      }
    } catch (e) {
      ToastService.show(context, 'Dictation unavailable on this device.', isError: true);
    }
  }

  Future<void> _stopListening() async {
    if (_stt.isListening) await _stt.stop();
    if (mounted) setState(() => _listeningKey = null);
  }

  Future<void> _submit() async {
    if (_saving) return;
    final dateStr = _dateCtrl.text.trim();
    final hoursRaw = double.tryParse(_hoursCtrl.text.trim());

    if (dateStr.isEmpty || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateStr)) {
      ToastService.show(context, 'Choose a valid date for this entry.', isError: true);
      return;
    }
    if (hoursRaw == null || hoursRaw < 0 || hoursRaw > 24) {
      ToastService.show(context, 'Enter hours worked, from 0 to 24.', isError: true);
      return;
    }

    final sections = _mode == EntryType.quick ? ['text'] : _mode.sections.map((s) => s.key).toList();
    final hasContent = sections.any((k) => (_sectionCtrls[k]?.text.trim().isNotEmpty ?? false));
    if (!hasContent) {
      ToastService.show(context, _mode == EntryType.quick ? 'Write what you did before saving.' : 'Fill in at least one section before saving.', isError: true);
      return;
    }
    if (_mode != EntryType.quick && _titleCtrl.text.trim().isEmpty) {
      ToastService.show(context, 'Add a short title so you can find this entry later.', isError: true);
      return;
    }

    setState(() => _saving = true);

    final state = context.read<AppState>();
    final id = widget.editingEntry?.id ?? state.generateEntryId();

    final sectionTexts = <String, String>{};
    for (final k in sections) {
      final val = _sectionCtrls[k]?.text.trim() ?? '';
      if (val.isNotEmpty) sectionTexts[k] = val;
    }

    final cleanRefs = _draftRefs.where((r) => r.isNotEmpty).toList();

    final entry = LogEntry(
      id: id,
      date: dateStr,
      hours: hoursRaw,
      project: _projectCtrl.text.trim(),
      type: _mode,
      title: _mode == EntryType.quick ? '' : _titleCtrl.text.trim(),
      tags: _selectedTags.toList(),
      sectionTexts: sectionTexts,
      files: _draftFiles,
      refs: cleanRefs,
      createdAt: widget.editingEntry?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );

    // Delete removed files from storage
    for (final fid in _removedFileIds) {
      await StorageService.instance.deleteFile(fid);
    }

    final ok = await state.saveEntry(entry);
    setState(() => _saving = false);

    if (ok) {
      final wasEdit = widget.editingEntry != null;
      ToastService.show(context, wasEdit ? 'Changes saved.' : 'Entry saved.');
      if (mounted) {
        if (wasEdit) {
          Navigator.of(context).pop();
        } else {
          _resetForm();
        }
      }
    } else {
      ToastService.show(context, 'Could not save your entry. Try freeing up storage.', isError: true);
    }
  }

  void _resetForm() {
    _stopListening();
    final state = context.read<AppState>();
    setState(() {
      _mode = EntryType.quick;
      _dateCtrl.text = AppState.todayIso;
      _hoursCtrl.text = _fmtHours(state.lastHours);
      _projectCtrl.text = '';
      _titleCtrl.text = '';
      for (final c in _sectionCtrls.values) {
        c.text = '';
      }
      _selectedTags = {};
      _draftFiles = [];
      _draftRefs = [];
      _removedFileIds = {};
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isEditing = widget.editingEntry != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEditing ? 'Edit entry' : 'Add an entry',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (!isEditing) ...[
            const SizedBox(height: 4),
            Text(
              'Record what you did while it is fresh. Add a photo of your working instead of typing it out.',
              style: TextStyle(color: colorScheme.onSurface.withOpacity(0.6), fontSize: 14),
            ),
          ],
          if (!isEditing && state.entries.isEmpty) ...[
            const SizedBox(height: 12),
            _WelcomeCard(),
          ],
          if (!isEditing && state.weeklyAllEntries.length >= 2 && state.weeklyQuickEntries.isNotEmpty) ...[
            const SizedBox(height: 12),
            _WeeklyReviewCard(
              quickEntries: state.weeklyQuickEntries.take(5).toList(),
              totalHours: state.weeklyAllEntries.fold(0.0, (s, e) => s + e.hours),
              totalCount: state.weeklyAllEntries.length,
            ),
          ],
          const SizedBox(height: 12),
          _EntryFormCard(
            mode: _mode,
            isEditing: isEditing,
            dateCtrl: _dateCtrl,
            hoursCtrl: _hoursCtrl,
            projectCtrl: _projectCtrl,
            titleCtrl: _titleCtrl,
            sectionCtrls: _sectionCtrls,
            selectedTags: _selectedTags,
            allTags: state.allTags,
            draftFiles: _draftFiles,
            draftRefs: _draftRefs,
            recentProjects: state.recentProjects,
            listeningKey: _listeningKey,
            sttAvailable: _sttAvailable,
            saving: _saving,
            onModeChanged: _setMode,
            onTagToggled: _toggleTag,
            onTemplateApplied: _applyTemplate,
            onPickCamera: _pickCamera,
            onPickFiles: _pickFiles,
            onRemoveFile: _removeFile,
            onAddRef: _addRef,
            onUpdateRef: _updateRef,
            onRemoveRef: _removeRef,
            onToggleMic: _toggleMic,
            onSubmit: _submit,
            onCancel: isEditing ? () => Navigator.of(context).pop() : null,
          ),
        ],
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How to use EngLog', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'Quick is for an ordinary day. STAR-E is for a task worth showing a panel: Situation, Task, Action, Result, Evaluation. '
              'Reflection is for a mistake or a hard lesson. Calculation and Design are for working out and drawing: '
              'write a few lines and attach a photo of your working, a PDF or a screenshot.',
              style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withOpacity(0.65)),
            ),
            const SizedBox(height: 8),
            Text(
              'Tag each entry with the competencies it proves. The Progress page then shows which ones still have no evidence.',
              style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withOpacity(0.65)),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyReviewCard extends StatelessWidget {
  final List<LogEntry> quickEntries;
  final double totalHours;
  final int totalCount;

  const _WeeklyReviewCard({
    required this.quickEntries,
    required this.totalHours,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hStr = totalHours == totalHours.truncateToDouble() ? totalHours.toInt().toString() : totalHours.toStringAsFixed(1);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Weekly review', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  Text('$hStr h in $totalCount entries this week',
                      style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withOpacity(0.6))),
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
                    'Pick the note that best shows your work and develop it into a STAR-E entry. It replaces the quick note, so your hours are not counted twice.',
                    style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withOpacity(0.65)),
                  ),
                  const SizedBox(height: 8),
                  ...quickEntries.map((e) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_fmtDate(e.date)}  ${e.displayTitle}',
                              style: const TextStyle(fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () {
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => Scaffold(
                                  appBar: AppBar(title: const Text('Develop as STAR-E')),
                                  body: AddEntryView(editingEntry: e, startAsStar: true),
                                ),
                              ));
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              textStyle: const TextStyle(fontSize: 13),
                            ),
                            child: const Text('Develop as STAR-E'),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmtDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}

// ---- Main Entry Form Card ----

class _EntryFormCard extends StatelessWidget {
  final EntryType mode;
  final bool isEditing;
  final TextEditingController dateCtrl;
  final TextEditingController hoursCtrl;
  final TextEditingController projectCtrl;
  final TextEditingController titleCtrl;
  final Map<String, TextEditingController> sectionCtrls;
  final Set<String> selectedTags;
  final List<String> allTags;
  final List<Attachment> draftFiles;
  final List<ExternalReference> draftRefs;
  final List<String> recentProjects;
  final String? listeningKey;
  final bool sttAvailable;
  final bool saving;
  final void Function(EntryType) onModeChanged;
  final void Function(String) onTagToggled;
  final void Function(int) onTemplateApplied;
  final VoidCallback onPickCamera;
  final VoidCallback onPickFiles;
  final void Function(String) onRemoveFile;
  final VoidCallback onAddRef;
  final void Function(int, ExternalReference) onUpdateRef;
  final void Function(int) onRemoveRef;
  final void Function(String) onToggleMic;
  final VoidCallback onSubmit;
  final VoidCallback? onCancel;

  const _EntryFormCard({
    required this.mode,
    required this.isEditing,
    required this.dateCtrl,
    required this.hoursCtrl,
    required this.projectCtrl,
    required this.titleCtrl,
    required this.sectionCtrls,
    required this.selectedTags,
    required this.allTags,
    required this.draftFiles,
    required this.draftRefs,
    required this.recentProjects,
    required this.listeningKey,
    required this.sttAvailable,
    required this.saving,
    required this.onModeChanged,
    required this.onTagToggled,
    required this.onTemplateApplied,
    required this.onPickCamera,
    required this.onPickFiles,
    required this.onRemoveFile,
    required this.onAddRef,
    required this.onUpdateRef,
    required this.onRemoveRef,
    required this.onToggleMic,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(isEditing ? 'Edit entry' : 'New entry',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(
                  _fmtDateLong(dateCtrl.text),
                  style: TextStyle(fontSize: 13, color: colorScheme.onSurface.withOpacity(0.55)),
                ),
              ],
            ),
          ),
          const Divider(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mode selector
                _ModeSelector(currentMode: mode, onChanged: onModeChanged),
                const SizedBox(height: 12),
                // Date + Hours
                Row(
                  children: [
                    Expanded(
                      child: _FormField(
                        label: 'Date',
                        child: TextFormField(
                          controller: dateCtrl,
                          decoration: const InputDecoration(hintText: 'YYYY-MM-DD'),
                          keyboardType: TextInputType.datetime,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FormField(
                        label: 'Hours worked',
                        child: TextFormField(
                          controller: hoursCtrl,
                          decoration: const InputDecoration(hintText: '0–24'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Project
                _FormField(
                  label: 'Project or site',
                  child: Autocomplete<String>(
                    optionsBuilder: (v) {
                      if (v.text.trim().isEmpty) return const [];
                      return recentProjects.where((p) => p.toLowerCase().contains(v.text.toLowerCase()));
                    },
                    fieldViewBuilder: (context, ctrl, focusNode, onSubmitted) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (ctrl.text != projectCtrl.text) {
                          ctrl.text = projectCtrl.text;
                          ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length);
                        }
                      });
                      ctrl.addListener(() => projectCtrl.text = ctrl.text);
                      return TextField(
                        controller: ctrl,
                        focusNode: focusNode,
                        decoration: const InputDecoration(hintText: 'For example, boiler maintenance'),
                        maxLength: 120,
                        buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                      );
                    },
                    onSelected: (value) => projectCtrl.text = value,
                  ),
                ),
                const SizedBox(height: 12),

                // Mode-specific fields
                if (mode != EntryType.quick) ...[
                  _FormField(
                    label: 'Short title',
                    child: TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(hintText: mode.titlePlaceholder),
                      maxLength: 120,
                      buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Section fields
                if (mode == EntryType.quick) ...[
                  _SectionField(
                    sectionKey: 'text',
                    label: 'What did you do?',
                    rows: 6,
                    ctrl: sectionCtrls['text']!,
                    isListening: listeningKey == 'text',
                    sttAvailable: sttAvailable,
                    onMicTap: sttAvailable ? () => onToggleMic('text') : null,
                    templates: AppConstants.templates,
                    onTemplateApplied: onTemplateApplied,
                  ),
                ] else
                  ...mode.sections.map((sec) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _SectionField(
                      sectionKey: sec.key,
                      label: sec.label,
                      rows: sec.defaultRows,
                      ctrl: sectionCtrls[sec.key]!,
                      isListening: listeningKey == sec.key,
                      sttAvailable: sttAvailable,
                      onMicTap: sttAvailable ? () => onToggleMic(sec.key) : null,
                      showBadge: true,
                    ),
                  )),

                const SizedBox(height: 4),
                // Attachments
                _AttachmentsSection(
                  files: draftFiles,
                  onPickCamera: onPickCamera,
                  onPickFiles: onPickFiles,
                  onRemove: onRemoveFile,
                ),
                const SizedBox(height: 12),

                // External refs
                _RefsSection(
                  refs: draftRefs,
                  onAdd: onAddRef,
                  onUpdate: onUpdateRef,
                  onRemove: onRemoveRef,
                ),
                const SizedBox(height: 12),

                // Tags
                _TagsSection(allTags: allTags, selectedTags: selectedTags, onToggle: onTagToggled),
                const SizedBox(height: 8),
                Text(
                  "Leave out client names, prices and anything confidential. Your supervisor can add detail later.",
                  style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.55)),
                ),
                const SizedBox(height: 14),

                // Actions
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: saving ? null : onSubmit,
                      child: saving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(isEditing ? 'Save changes' : 'Save entry'),
                    ),
                    if (onCancel != null) ...[
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: onCancel,
                        child: const Text('Cancel'),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fmtDateLong(String iso) {
    try {
      final dt = DateTime.parse(iso);
      const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      const months = ['January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'];
      return '${weekdays[dt.weekday - 1]}, ${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final Widget child;

  const _FormField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 5),
        child,
      ],
    );
  }
}

class _ModeSelector extends StatelessWidget {
  final EntryType currentMode;
  final void Function(EntryType) onChanged;

  const _ModeSelector({required this.currentMode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final types = EntryType.values;
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: types.map((t) {
            final selected = t == currentMode;
            return GestureDetector(
              onTap: () => onChanged(t),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? colorScheme.primary : colorScheme.surface,
                  border: Border.all(
                    color: selected ? colorScheme.primary : colorScheme.outline.withOpacity(0.5),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      t.subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: selected ? colorScheme.onPrimary.withOpacity(0.8) : colorScheme.onSurface.withOpacity(0.55),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _SectionField extends StatelessWidget {
  final String sectionKey;
  final String label;
  final int rows;
  final TextEditingController ctrl;
  final bool isListening;
  final bool sttAvailable;
  final VoidCallback? onMicTap;
  final bool showBadge;
  final List<EntryTemplate>? templates;
  final void Function(int)? onTemplateApplied;

  const _SectionField({
    required this.sectionKey,
    required this.label,
    required this.rows,
    required this.ctrl,
    required this.isListening,
    required this.sttAvailable,
    this.onMicTap,
    this.showBadge = false,
    this.templates,
    this.onTemplateApplied,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hint = AppConstants.sectionHints[sectionKey] ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (showBadge)
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  label[0].toUpperCase(),
                  style: TextStyle(color: colorScheme.onPrimary, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            Expanded(
              child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ),
            if (sttAvailable && onMicTap != null)
              GestureDetector(
                onTap: onMicTap,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: isListening ? colorScheme.error : colorScheme.surface,
                    border: Border.all(color: isListening ? colorScheme.error : colorScheme.outline.withOpacity(0.5)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(
                    isListening ? Icons.mic : Icons.mic_none,
                    size: 18,
                    color: isListening ? Colors.white : colorScheme.onSurface,
                  ),
                ),
              ),
          ],
        ),
        if (templates != null && onTemplateApplied != null) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: templates!.asMap().entries.map((entry) {
              return GestureDetector(
                onTap: () => onTemplateApplied!(entry.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    border: Border.all(color: colorScheme.outline.withOpacity(0.5)),
                    borderRadius: BorderRadius.circular(4),
                    color: colorScheme.surface,
                  ),
                  child: Text(entry.value.name, style: const TextStyle(fontSize: 12)),
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 5),
        TextField(
          controller: ctrl,
          maxLines: rows,
          decoration: InputDecoration(
            hintText: hint,
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }
}

class _AttachmentsSection extends StatelessWidget {
  final List<Attachment> files;
  final VoidCallback onPickCamera;
  final VoidCallback onPickFiles;
  final void Function(String) onRemove;

  const _AttachmentsSection({
    required this.files,
    required this.onPickCamera,
    required this.onPickFiles,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Evidence',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
            OutlinedButton.icon(
              onPressed: onPickCamera,
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: const Text('Take photo'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: onPickFiles,
              icon: const Icon(Icons.attach_file, size: 18),
              label: const Text('Add files'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...files.map((f) => _AttachmentItem(file: f, onRemove: () => onRemove(f.id))),
        Text(
          'Photos are shrunk to save space. Only attach work you are allowed to keep copies of.',
          style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.55)),
        ),
      ],
    );
  }
}

class _AttachmentItem extends StatelessWidget {
  final Attachment file;
  final VoidCallback onRemove;

  const _AttachmentItem({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              border: Border.all(color: colorScheme.outline.withOpacity(0.4)),
              borderRadius: BorderRadius.circular(4),
              color: colorScheme.surface,
            ),
            child: file.isImage && file.bytes != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: Image.memory(file.bytes!, fit: BoxFit.cover),
                  )
                : Center(
                    child: Text(file.extensionUpper,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(file.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis),
                Text(file.formattedSize, style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.55))),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: onRemove,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 10)),
            child: const Text('Remove', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _RefsSection extends StatelessWidget {
  final List<ExternalReference> refs;
  final VoidCallback onAdd;
  final void Function(int, ExternalReference) onUpdate;
  final void Function(int) onRemove;

  const _RefsSection({required this.refs, required this.onAdd, required this.onUpdate, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Files kept elsewhere', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            OutlinedButton(
              onPressed: onAdd,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 10)),
              child: const Text('Add a reference', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        ...refs.asMap().entries.map((entry) => _RefRow(
          ref: entry.value,
          index: entry.key,
          onUpdate: (ref) => onUpdate(entry.key, ref),
          onRemove: () => onRemove(entry.key),
        )),
        Text(
          'CAD files are too big to store here. Note the name, revision and where to find it.',
          style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.55)),
        ),
      ],
    );
  }
}

class _RefRow extends StatelessWidget {
  final ExternalReference ref;
  final int index;
  final void Function(ExternalReference) onUpdate;
  final VoidCallback onRemove;

  const _RefRow({required this.ref, required this.index, required this.onUpdate, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _SmallField(
                    label: 'File name',
                    value: ref.name,
                    hint: 'Bracket_v3.sldprt',
                    maxLength: 160,
                    onChanged: (v) => onUpdate(ref.copyWith(name: v)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SmallField(
                    label: 'Revision',
                    value: ref.rev,
                    hint: 'Rev B',
                    maxLength: 60,
                    onChanged: (v) => onUpdate(ref.copyWith(rev: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _SmallField(
                    label: 'Software',
                    value: ref.tool,
                    hint: 'SolidWorks',
                    maxLength: 80,
                    onChanged: (v) => onUpdate(ref.copyWith(tool: v)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SmallField(
                    label: 'Link or location',
                    value: ref.link,
                    hint: 'OneDrive link or folder path',
                    maxLength: 500,
                    onChanged: (v) => onUpdate(ref.copyWith(link: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: onRemove,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
                child: const Text('Remove this reference', style: TextStyle(fontSize: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallField extends StatelessWidget {
  final String label;
  final String value;
  final String hint;
  final int maxLength;
  final void Function(String) onChanged;

  const _SmallField({required this.label, required this.value, required this.hint, required this.maxLength, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11)),
        const SizedBox(height: 3),
        TextFormField(
          initialValue: value,
          decoration: InputDecoration(hintText: hint, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
          maxLength: maxLength,
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13),
        ),
      ],
    );
  }
}

class _TagsSection extends StatelessWidget {
  final List<String> allTags;
  final Set<String> selectedTags;
  final void Function(String) onToggle;

  const _TagsSection({required this.allTags, required this.selectedTags, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Competencies this entry shows', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: allTags.map((tag) {
            final selected = selectedTags.contains(tag);
            return GestureDetector(
              onTap: () => onToggle(tag),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: selected ? colorScheme.primary : colorScheme.surface,
                  border: Border.all(color: selected ? colorScheme.primary : colorScheme.outline.withOpacity(0.4), width: 1.5),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
