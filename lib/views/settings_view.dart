import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/constants.dart';
import '../models/settings.dart';
import '../services/storage_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/toast.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final _formKey = GlobalKey<FormState>();

  // Personal / professional fields
  late TextEditingController _nameCtrl;
  late TextEditingController _regNoCtrl;
  late TextEditingController _supervisorCtrl;
  late TextEditingController _supNoCtrl;
  late TextEditingController _employerCtrl;
  late TextEditingController _competenciesCtrl;

  DateTime? _regDate;
  late AppThemeId _selectedTheme;

  bool _saving = false;
  String? _storageSizeLabel;
  bool _loadingStorage = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppState>().settings;
    _nameCtrl = TextEditingController(text: settings.fullName);
    _regNoCtrl = TextEditingController(text: settings.regNo);
    _supervisorCtrl = TextEditingController(text: settings.supervisor);
    _supNoCtrl = TextEditingController(text: settings.supervisorNo);
    _employerCtrl = TextEditingController(text: settings.employer);
    _competenciesCtrl = TextEditingController(
      text: settings.competencies.join('\n'),
    );
    _regDate = settings.regDate;
    _selectedTheme = context.read<AppState>().currentTheme;
    _loadStorageSize();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _regNoCtrl.dispose();
    _supervisorCtrl.dispose();
    _supNoCtrl.dispose();
    _employerCtrl.dispose();
    _competenciesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStorageSize() async {
    setState(() => _loadingStorage = true);
    try {
      final bytes = await StorageService.instance.getTotalStorageBytes();
      if (mounted) {
        setState(() {
          _storageSizeLabel = _formatBytes(bytes);
          _loadingStorage = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingStorage = false);
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _pickRegDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _regDate ?? now,
      firstDate: DateTime(1990),
      lastDate: now,
    );
    if (picked != null) setState(() => _regDate = picked);
  }

  String _formatDate(DateTime? d) {
    if (d == null) return 'Not set';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  List<String> _parseCompetencies() {
    return _competenciesCtrl.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final state = context.read<AppState>();
      final updated = state.settings.copyWith(
        fullName: _nameCtrl.text.trim(),
        regNo: _regNoCtrl.text.trim(),
        regDate: _regDate,
        supervisor: _supervisorCtrl.text.trim(),
        supervisorNo: _supNoCtrl.text.trim(),
        employer: _employerCtrl.text.trim(),
        competencies: _parseCompetencies(),
        themeKey: _selectedTheme.key,
      );
      await state.saveSettings(updated);
      if (mounted) {
        ToastService.show(context, 'Settings saved ✓');
      }
    } catch (e) {
      if (mounted) {
        ToastService.show(context, 'Error saving settings: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _eraseAllData() async {
    // First confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Erase all data?'),
        content: const Text(
          'This will permanently delete all log entries, attachments, and settings. '
          'This cannot be undone.\n\nType "ERASE" to confirm.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    // Second confirmation — type "ERASE"
    String typed = '';
    final doubleConfirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Type ERASE to confirm'),
              content: TextField(
                autofocus: true,
                decoration: const InputDecoration(hintText: 'ERASE'),
                onChanged: (v) => setDialogState(() => typed = v),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: typed == 'ERASE'
                      ? () => Navigator.pop(ctx, true)
                      : null,
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(ctx).colorScheme.error,
                  ),
                  child: const Text('Erase everything'),
                ),
              ],
            );
          },
        );
      },
    );
    if (doubleConfirmed != true) return;

    setState(() => _saving = true);
    try {
      await context.read<AppState>().eraseAllData();
      if (mounted) {
        // Reset local controllers
        _nameCtrl.text = '';
        _regNoCtrl.text = '';
        _supervisorCtrl.text = '';
        _supNoCtrl.text = '';
        _employerCtrl.text = '';
        _competenciesCtrl.text =
            AppConstants.defaultCompetencies.join('\n');
        setState(() {
          _regDate = null;
          _selectedTheme = AppThemeId.blueprint;
        });
        ToastService.show(context, 'All data erased.');
        await _loadStorageSize();
      }
    } catch (e) {
      if (mounted) {
        ToastService.show(context, 'Error erasing data: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        // ── Professional Details ──────────────────────────────────────
        _SectionHeader(title: 'Professional Details', icon: Icons.badge_outlined),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LabeledField(
                label: 'Full Name',
                child: TextFormField(
                  controller: _nameCtrl,
                  decoration: _inputDec('e.g. Jane Omondi'),
                  textCapitalization: TextCapitalization.words,
                ),
              ),
              const SizedBox(height: 12),
              _LabeledField(
                label: 'EBK Registration Date',
                child: GestureDetector(
                  onTap: _pickRegDate,
                  child: InputDecorator(
                    decoration: _inputDec('Tap to pick date'),
                    child: Text(
                      _formatDate(_regDate),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: _regDate == null
                            ? theme.hintColor
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _LabeledField(
                label: 'EBK Registration Number',
                child: TextFormField(
                  controller: _regNoCtrl,
                  decoration: _inputDec('e.g. EBK/GR/0001'),
                  textCapitalization: TextCapitalization.characters,
                ),
              ),
              const SizedBox(height: 12),
              _LabeledField(
                label: 'Supervisor Name',
                child: TextFormField(
                  controller: _supervisorCtrl,
                  decoration: _inputDec('e.g. John Kamau'),
                  textCapitalization: TextCapitalization.words,
                ),
              ),
              const SizedBox(height: 12),
              _LabeledField(
                label: 'Supervisor EBK Number',
                child: TextFormField(
                  controller: _supNoCtrl,
                  decoration: _inputDec('e.g. EBK/GR/0002'),
                  textCapitalization: TextCapitalization.characters,
                ),
              ),
              const SizedBox(height: 12),
              _LabeledField(
                label: 'Employer',
                child: TextFormField(
                  controller: _employerCtrl,
                  decoration: _inputDec('Organisation / company name'),
                  textCapitalization: TextCapitalization.words,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // ── Competency Areas ─────────────────────────────────────────
        _SectionHeader(
            title: 'Competency Areas', icon: Icons.checklist_rtl_outlined),
        Text(
          'One competency per line. These appear as tags on each log entry.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _competenciesCtrl,
          maxLines: null,
          minLines: 6,
          decoration: _inputDec('One competency per line…'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.restore, size: 18),
            label: const Text('Restore default list'),
            onPressed: () {
              setState(() {
                _competenciesCtrl.text =
                    AppConstants.defaultCompetencies.join('\n');
              });
            },
          ),
        ),

        const SizedBox(height: 24),

        // ── Colour Theme ─────────────────────────────────────────────
        _SectionHeader(title: 'Colour Theme', icon: Icons.palette_outlined),
        const SizedBox(height: 8),
        _ThemePicker(
          selected: _selectedTheme,
          onChanged: (t) => setState(() => _selectedTheme = t),
        ),

        const SizedBox(height: 24),

        // ── Save Button ───────────────────────────────────────────────
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Saving…' : 'Save Settings'),
            onPressed: _saving ? null : _save,
          ),
        ),

        const SizedBox(height: 32),

        // ── Storage Info ─────────────────────────────────────────────
        _SectionHeader(title: 'Storage', icon: Icons.storage_outlined),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.folder_open_outlined,
                    color: colorScheme.primary, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('App Storage Used',
                          style: theme.textTheme.labelLarge),
                      const SizedBox(height: 2),
                      _loadingStorage
                          ? const SizedBox(
                              height: 16,
                              width: 80,
                              child: LinearProgressIndicator(),
                            )
                          : Text(
                              _storageSizeLabel ?? '—',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold),
                            ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadingStorage ? null : _loadStorageSize,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        // ── Install Help ──────────────────────────────────────────────
        _SectionHeader(title: 'Install App', icon: Icons.install_mobile_outlined),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InstallHelpContent(),
              ],
            ),
          ),
        ),

        const SizedBox(height: 32),

        // ── Danger Zone ───────────────────────────────────────────────
        _SectionHeader(
          title: 'Danger Zone',
          icon: Icons.warning_amber_rounded,
          color: colorScheme.error,
        ),
        Card(
          color: colorScheme.errorContainer.withOpacity(0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colorScheme.error.withOpacity(0.4)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Erase All Data',
                  style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.error, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Permanently deletes every log entry, all attachments, and all settings. '
                  'This action cannot be undone. Export a backup first.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.delete_forever),
                  label: const Text('Erase all data'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error),
                  ),
                  onPressed: _saving ? null : _eraseAllData,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 48),

        // App version note
        Center(
          child: Text(
            'EngLog v${AppConstants.appVersion}',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  InputDecoration _inputDec(String hint) =>
      InputDecoration(hintText: hint, border: const OutlineInputBorder());
}

// ─── Sub-widgets ─────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color? color;

  const _SectionHeader({required this.title, required this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: c, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: theme.textTheme.titleMedium
                ?.copyWith(color: c, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;

  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

// ─── Theme Picker ─────────────────────────────────────────────────────────────

class _ThemePicker extends StatelessWidget {
  final AppThemeId selected;
  final ValueChanged<AppThemeId> onChanged;

  const _ThemePicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: AppThemeId.values.map((t) {
        final def = EngLogTheme.byId(t);
        final isSelected = t == selected;
        return GestureDetector(
          onTap: () => onChanged(t),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? def.primary.withOpacity(0.12)
                  : Colors.transparent,
              border: Border.all(
                color: isSelected ? def.primary : Colors.grey.withOpacity(0.4),
                width: isSelected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ColorSwatch(def.primary, def.accent),
                const SizedBox(width: 8),
                Text(
                  def.label,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? def.primary : null,
                  ),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.check_circle, size: 16, color: def.primary),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  final Color primary;
  final Color accent;
  const _ColorSwatch(this.primary, this.accent);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
                border: Border.all(
                    color: Theme.of(context).colorScheme.surface, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Install Help (platform-aware) ───────────────────────────────────────────

class _InstallHelpContent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (kIsWeb) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Install as a PWA',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          _helpRow(Icons.phone_android, 'Android / Chrome',
              'Open the browser menu → "Add to Home Screen"'),
          _helpRow(Icons.phone_iphone, 'iPhone / Safari',
              'Tap the Share icon → "Add to Home Screen"'),
          _helpRow(Icons.computer, 'Desktop / Chrome',
              'Click the ⊕ icon in the address bar → "Install"'),
        ],
      );
    } else if (!kIsWeb && Platform.isAndroid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Android native app',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            'You are running the native Android app. No installation steps needed.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      );
    } else if (!kIsWeb && Platform.isIOS) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('iOS native app',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            'You are running the native iOS app. No installation steps needed.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      );
    } else {
      return Text(
        'Install EngLog as a PWA from the web version, or run the native app directly on Android / iOS.',
        style: theme.textTheme.bodySmall,
      );
    }
  }

  Widget _helpRow(IconData icon, String platform, String instruction) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 13),
                children: [
                  TextSpan(
                    text: '$platform: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: instruction),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
