import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'views/add_entry_view.dart';
import 'views/export_view.dart';
import 'views/logbook_view.dart';
import 'views/progress_view.dart';
import 'views/settings_view.dart';
import 'widgets/app_scaffold.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appState = AppState();
  await appState.initialize();

  runApp(
    ChangeNotifierProvider.value(
      value: appState,
      child: const EngLogApp(),
    ),
  );
}

// ─── Root App Widget ──────────────────────────────────────────────────────────

class EngLogApp extends StatelessWidget {
  const EngLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final themeId = state.currentTheme;
        final isDark = themeId.id == AppThemeId.midnight;

        return MaterialApp(
          title: 'EngLog',
          debugShowCheckedModeBanner: false,
          theme: EngLogTheme.lightTheme(themeId),
          darkTheme: EngLogTheme.darkTheme(themeId),
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: const _RootNavigator(),
        );
      },
    );
  }
}

// ─── Root Navigator ───────────────────────────────────────────────────────────

class _RootNavigator extends StatefulWidget {
  const _RootNavigator();

  @override
  State<_RootNavigator> createState() => _RootNavigatorState();
}

class _RootNavigatorState extends State<_RootNavigator> {
  int _currentIndex = 0;

  static const _tabs = [
    _TabInfo(label: 'Add Entry', icon: Icons.add_circle_outline,
        activeIcon: Icons.add_circle),
    _TabInfo(label: 'Logbook', icon: Icons.book_outlined,
        activeIcon: Icons.book),
    _TabInfo(label: 'Progress', icon: Icons.bar_chart_outlined,
        activeIcon: Icons.bar_chart),
    _TabInfo(label: 'Export', icon: Icons.upload_file_outlined,
        activeIcon: Icons.upload_file),
    _TabInfo(label: 'Settings', icon: Icons.settings_outlined,
        activeIcon: Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return AppScaffold(
      currentIndex: _currentIndex,
      onTabChanged: (i) => setState(() => _currentIndex = i),
      tabs: _tabs
          .map((t) => AppTabItem(
                label: t.label,
                icon: t.icon,
                activeIcon: t.activeIcon,
              ))
          .toList(),
      headerStats: _HeaderStats(state: state),
      banners: [
        if (state.storageError != null)
          _StorageErrorBanner(message: state.storageError!),
        if (state.needsBackupReminder)
          const _BackupReminderBanner(),
      ],
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          AddEntryView(),
          LogbookView(),
          ProgressView(),
          ExportView(),
          SettingsView(),
        ],
      ),
    );
  }
}

class _TabInfo {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const _TabInfo({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

// ─── Header Stats ─────────────────────────────────────────────────────────────

class _HeaderStats extends StatelessWidget {
  final AppState state;
  const _HeaderStats({required this.state});

  String _fmtHours(double h) {
    if (h >= 1000) return '${(h / 1000).toStringAsFixed(1)}k';
    return h.toStringAsFixed(h == h.roundToDouble() ? 0 : 1);
  }

  @override
  Widget build(BuildContext context) {
    if (state.entries.isEmpty) return const SizedBox.shrink();

    final streak = state.weekdayStreak;
    final hours = state.totalHours;

    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Text(
        '${_fmtHours(hours)} h\n'
        '$streak day${streak == 1 ? '' : 's'} in a row',
        style: TextStyle(
          color: Colors.white.withOpacity(0.85),
          fontSize: 11,
          height: 1.4,
        ),
        textAlign: TextAlign.right,
      ),
    );
  }
}

// ─── Banners ──────────────────────────────────────────────────────────────────

class _StorageErrorBanner extends StatelessWidget {
  final String message;
  const _StorageErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      content: Text(
        'Storage error: $message',
        style: TextStyle(
            color: Theme.of(context).colorScheme.onErrorContainer),
      ),
      actions: [
        TextButton(
          onPressed: () => context.read<AppState>().clearStorageError(),
          child: const Text('Dismiss'),
        ),
      ],
    );
  }
}

class _BackupReminderBanner extends StatelessWidget {
  const _BackupReminderBanner();

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      backgroundColor:
          Theme.of(context).colorScheme.secondaryContainer.withOpacity(0.9),
      content: Text(
        'You haven\'t backed up in a while. Export a JSON backup from the Export tab.',
        style: TextStyle(
            color: Theme.of(context).colorScheme.onSecondaryContainer),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              context.read<AppState>().dismissBackupReminder(),
          child: const Text('Dismiss'),
        ),
      ],
    );
  }
}
