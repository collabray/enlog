import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/constants.dart';
import '../models/settings.dart';
import '../services/storage_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _regNo;
  late final TextEditingController _regDate;
  late final TextEditingController _supervisor;
  late final TextEditingController _supNo;
  late final TextEditingController _employer;
  late final TextEditingController _competencies;
  bool _saving = false;
  String? _storageLabel;
  AppThemeId _themeId = AppThemeId.blueprint;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final settings = state.settings;
    _name = TextEditingController(text: settings.name);
    _regNo = TextEditingController(text: settings.regNo);
    _regDate = TextEditingController(text: settings.regDate);
    _supervisor = TextEditingController(text: settings.supervisor);
    _supNo = TextEditingController(text: settings.supNo);
    _employer = TextEditingController(text: settings.employer);
    _competencies = TextEditingController(text: settings.competencies.join('\n'));
    _themeId = state.currentTheme.id;
    _loadStorageSize();
  }

  @override
  void dispose() {
    _name.dispose();
    _regNo.dispose();
    _regDate.dispose();
    _supervisor.dispose();
    _supNo.dispose();
    _employer.dispose();
    _competencies.dispose();
    super.dispose();
  }

  Future<void> _loadStorageSize() async {
    try {
      final state = context.read<AppState>();
      final bytes = await StorageService.instance.getTotalStorageBytes(state.entries);
      if (mounted) setState(() => _storageLabel = _formatBytes(bytes));
    } catch (_) {
      if (mounted) setState(() => _storageLabel = 'Unavailable');
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final state = context.read<AppState>();
      final updated = state.settings.copyWith(
        name: _name.text.trim(),
        regNo: _regNo.text.trim(),
        regDate: _regDate.text.trim(),
        supervisor: _supervisor.text.trim(),
        supNo: _supNo.text.trim(),
        employer: _employer.text.trim(),
        competencies: _competencies.text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
      );
      await state.saveSettings(updated);
      final definition = EngLogTheme.all.firstWhere((t) => t.id == _themeId);
      await state.setTheme(definition.key);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _erase() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Erase all data?'),
        content: const Text('This permanently deletes all log entries, attachments, and settings.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Erase')),
        ],
      ),
    );
    if (confirmed == true) {
      await context.read<AppState>().eraseAllData();
      if (mounted) setState(() {
        _name.clear();
        _regNo.clear();
        _regDate.clear();
        _supervisor.clear();
        _supNo.clear();
        _employer.clear();
        _competencies.text = AppConstants.defaultCompetencies.join('\n');
        _themeId = AppThemeId.blueprint;
      });
    }
  }

  Widget _field(String label, TextEditingController controller, {int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      maxLines: lines,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
    ),
  );

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('Professional details', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      Form(
        key: _formKey,
        child: Column(children: [
          _field('Full name', _name),
          _field('Registration number', _regNo),
          _field('Registration date (YYYY-MM-DD)', _regDate),
          _field('Supervisor name', _supervisor),
          _field('Supervisor registration number', _supNo),
          _field('Employer', _employer),
          _field('Competencies (one per line)', _competencies, lines: 6),
        ]),
      ),
      DropdownButtonFormField<AppThemeId>(
        value: _themeId,
        decoration: const InputDecoration(labelText: 'Colour theme'),
        items: AppThemeId.values.map((id) => DropdownMenuItem(value: id, child: Text(id.name))).toList(),
        onChanged: (id) { if (id != null) setState(() => _themeId = id); },
      ),
      const SizedBox(height: 16),
      FilledButton.icon(onPressed: _saving ? null : _save, icon: const Icon(Icons.save), label: Text(_saving ? 'Saving…' : 'Save settings')),
      const SizedBox(height: 24),
      Text('Storage used: ${_storageLabel ?? 'Loading…'}'),
      TextButton.icon(onPressed: _loadStorageSize, icon: const Icon(Icons.refresh), label: const Text('Refresh storage size')),
      const Divider(height: 32),
      OutlinedButton.icon(onPressed: _erase, icon: const Icon(Icons.delete_forever), label: const Text('Erase all data')),
      const SizedBox(height: 12),
      Center(child: Text('EngLog v${AppConstants.appVersion}')),
    ],
  );
}
