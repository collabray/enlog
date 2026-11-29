import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/attachment.dart';
import '../models/entry_type.dart';
import '../models/log_entry.dart';
import '../services/storage_service.dart';
import '../state/app_state.dart';
import '../views/add_entry_view.dart';
import '../widgets/toast.dart';

class LogbookView extends StatefulWidget {
  const LogbookView({super.key});

  @override
  State<LogbookView> createState() => _LogbookViewState();
}

class _LogbookViewState extends State<LogbookView> {
  String _search = '';
  String _filterTag = '';
  String _filterType = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final allTags = state.allTags;

    final filtered = state.entries.where((e) {
      if (_filterTag.isNotEmpty && !e.tags.contains(_filterTag)) return false;
      if (_filterType.isNotEmpty && e.type.key != _filterType) return false;
      if (_search.isNotEmpty && !e.matchesSearch(_search)) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date) != 0 ? b.date.compareTo(a.date) : b.createdAt.compareTo(a.createdAt));

    // Group by month
    final groups = <String, List<LogEntry>>{};
    for (final e in filtered) {
      groups.putIfAbsent(e.monthKey, () => []).add(e);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Logbook', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Every entry, newest first, grouped by month.',
                  style: TextStyle(fontSize: 13, color: colorScheme.onSurface.withOpacity(0.6))),
              const SizedBox(height: 10),
              // Search + filters
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Search entries',
                  prefixIcon: Icon(Icons.search, size: 20),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      value: _filterTag.isEmpty ? '' : _filterTag,
                      items: [
                        const DropdownMenuItem(value: '', child: Text('All competencies', style: TextStyle(fontSize: 13))),
                        ...allTags.map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis))),
                      ],
                      onChanged: (v) => setState(() => _filterTag = v ?? ''),
                      decoration: const InputDecoration(isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: _filterType.isEmpty ? '' : _filterType,
                      items: [
                        const DropdownMenuItem(value: '', child: Text('All types', style: TextStyle(fontSize: 13))),
                        ...EntryType.values.map((t) => DropdownMenuItem(value: t.key, child: Text(t.label, style: const TextStyle(fontSize: 13)))),
                      ],
                      onChanged: (v) => setState(() => _filterType = v ?? ''),
                      decoration: const InputDecoration(isDense: true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: state.entries.isEmpty
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Your logbook is empty.', style: TextStyle(color: colorScheme.onSurface.withOpacity(0.55))),
                            const SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: () {
                                // Navigate to Add tab - handled in parent
                              },
                              child: const Text('Add your first entry'),
                            ),
                          ],
                        )
                      : Text('No entries match your search. Clear the filters to see everything.',
                          style: TextStyle(color: colorScheme.onSurface.withOpacity(0.55))),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  itemCount: groups.length,
                  itemBuilder: (context, groupIdx) {
                    final monthKey = groups.keys.elementAt(groupIdx);
                    final monthEntries = groups[monthKey]!;
                    final monthHours = monthEntries.fold<double>(0.0, (s, e) => s + e.hours);
                    final isSigned = state.signed.containsKey(monthKey);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(_fmtMonthLabel(monthKey),
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(width: 10),
                            Text(
                              '${_fmtHours(monthHours)} h in ${monthEntries.length} entr${monthEntries.length == 1 ? "y" : "ies"}',
                              style: TextStyle(fontSize: 13, color: colorScheme.onSurface.withOpacity(0.55)),
                            ),
                            const Spacer(),
                            Checkbox(
                              value: isSigned,
                              onChanged: (v) => state.setMonthSigned(monthKey, v ?? false),
                            ),
                            GestureDetector(
                              onTap: () => state.setMonthSigned(monthKey, !isSigned),
                              child: Text(
                                isSigned
                                    ? 'Reviewed ${_fmtIsoShort(state.signed[monthKey]!)}'
                                    : 'Reviewed with supervisor',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ...monthEntries.map((e) => _EntryCard(entry: e)),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _fmtMonthLabel(String monthKey) {
    try {
      final dt = DateTime.parse('$monthKey-01');
      const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
      return '${months[dt.month - 1]} ${dt.year}';
    } catch (_) { return monthKey; }
  }

  String _fmtIsoShort(String iso) {
    try {
      final dt = DateTime.parse(iso);
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) { return iso; }
  }

  String _fmtHours(double h) =>
      h == h.truncateToDouble() ? h.toInt().toString() : h.toStringAsFixed(1);
}

class _EntryCard extends StatelessWidget {
  final LogEntry entry;

  const _EntryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final state = context.read<AppState>();

    final dt = DateTime.tryParse(entry.date);
    const weekdays = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final dayStr = dt != null ? '${dt.day}' : '?';
    final wdStr = dt != null ? weekdays[dt.weekday - 1] : '';
    final moStr = dt != null ? '${months[dt.month - 1]} ${dt.year}' : '';
    final hStr = entry.hours == entry.hours.truncateToDouble()
        ? entry.hours.toInt().toString()
        : entry.hours.toStringAsFixed(1);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        margin: EdgeInsets.zero,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Date stamp
              Container(
                width: 72,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                decoration: BoxDecoration(
                  border: Border(right: BorderSide(color: colorScheme.outlineVariant, width: 1.5)),
                  color: colorScheme.surface.withOpacity(0.5),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(dayStr, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, height: 1)),
                    Text(wdStr, style: TextStyle(fontSize: 11, color: colorScheme.onSurface.withOpacity(0.55))),
                    Text(moStr, style: TextStyle(fontSize: 10, color: colorScheme.onSurface.withOpacity(0.55))),
                    const SizedBox(height: 6),
                    Text('$hStr h', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ],
                ),
              ),
              // Body
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _TypeBadge(type: entry.type),
                          if (entry.project.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(entry.project, style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.6))),
                          ],
                        ],
                      ),
                      if (entry.type != EntryType.quick) ...[
                        const SizedBox(height: 4),
                        Text(entry.displayTitle, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ],
                      const SizedBox(height: 4),
                      ...entry.parts.take(2).map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          (p.key.isNotEmpty ? '${p.key}: ' : '') + p.value,
                          style: const TextStyle(fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )),
                      if (entry.files.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _FileGallery(files: entry.files, entry: entry),
                      ],
                      if (entry.tags.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: entry.tags.map((t) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                            decoration: BoxDecoration(
                              border: Border.all(color: colorScheme.outline.withOpacity(0.4)),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(t, style: TextStyle(fontSize: 11, color: colorScheme.onSurface.withOpacity(0.65))),
                          )).toList(),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => Scaffold(
                                  appBar: AppBar(title: const Text('Edit entry')),
                                  body: SingleChildScrollView(
                                    padding: const EdgeInsets.all(16),
                                    child: AddEntryView(editingEntry: entry),
                                  ),
                                ),
                              ));
                            },
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2)),
                            child: const Text('Edit', style: TextStyle(fontSize: 12)),
                          ),
                          if (entry.type == EntryType.quick) ...[
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () {
                                Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => Scaffold(
                                    appBar: AppBar(title: const Text('Develop as STAR-E')),
                                    body: SingleChildScrollView(
                                      padding: const EdgeInsets.all(16),
                                      child: AddEntryView(editingEntry: entry, startAsStar: true),
                                    ),
                                  ),
                                ));
                              },
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2)),
                              child: const Text('Develop as STAR-E', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Delete entry?'),
                                  content: const Text('Delete this entry and its attached files? This cannot be undone.'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              );
                              if (confirmed == true) {
                                await state.deleteEntry(entry.id);
                                if (context.mounted) ToastService.show(context, 'Entry deleted.');
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                            ),
                            child: const Text('Delete', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final EntryType type;
  const _TypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    Color bg;
    Color fg;
    switch (type) {
      case EntryType.star:
        bg = const Color(0xFFF5C400); fg = const Color(0xFF17202E); break;
      case EntryType.reflect:
        bg = colorScheme.primary; fg = colorScheme.onPrimary; break;
      case EntryType.calc:
        bg = const Color(0xFF17202E); fg = Colors.white; break;
      case EntryType.design:
        bg = colorScheme.primaryContainer; fg = colorScheme.primary; break;
      default:
        bg = colorScheme.surface; fg = colorScheme.onSurface;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: type == EntryType.design ? colorScheme.primary : bg, width: 1.5),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(type.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class _FileGallery extends StatelessWidget {
  final List<Attachment> files;
  final LogEntry entry;

  const _FileGallery({required this.files, required this.entry});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: files.map((f) {
        if (f.isImage) {
          return GestureDetector(
            onTap: () => _openFile(context, f),
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                border: Border.all(color: colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(4),
                color: colorScheme.surface,
              ),
              child: f.bytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: Image.memory(f.bytes!, fit: BoxFit.cover),
                    )
                  : _LazyImage(attachment: f),
            ),
          );
        } else {
          return GestureDetector(
            onTap: () => _openFile(context, f),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    color: const Color(0xFF17202E),
                    child: Text(f.extensionUpper, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 6),
                  Text(f.name, style: const TextStyle(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          );
        }
      }).toList(),
    );
  }

  Future<void> _openFile(BuildContext context, Attachment f) async {
    final bytes = await StorageService.instance.getFileBytes(f);
    if (bytes == null) {
      if (context.mounted) ToastService.show(context, 'That file is not on this device. Import a backup that includes files.', isError: true);
      return;
    }
    if (f.isImage && context.mounted) {
      showDialog(
        context: context,
        builder: (_) => Dialog(
          insetPadding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(f.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  )),
                  IconButton(onPressed: () => Navigator.pop(_), icon: const Icon(Icons.close)),
                ],
              ),
              Image.memory(bytes, fit: BoxFit.contain),
            ],
          ),
        ),
      );
    }
  }
}

class _LazyImage extends StatefulWidget {
  final Attachment attachment;
  const _LazyImage({required this.attachment});

  @override
  State<_LazyImage> createState() => _LazyImageState();
}

class _LazyImageState extends State<_LazyImage> {
  dynamic _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final b = await StorageService.instance.getFileBytes(widget.attachment);
    if (mounted) setState(() => _bytes = b);
  }

  @override
  Widget build(BuildContext context) {
    if (_bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Image.memory(_bytes, fit: BoxFit.cover),
      );
    }
    return const Center(child: Icon(Icons.image_outlined, size: 20));
  }
}
