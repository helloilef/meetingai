import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../db.dart';
import '../models.dart';
import '../strings.dart';
import '../ui.dart';

class ResultScreen extends StatefulWidget {
  final Meeting meeting;
  const ResultScreen({super.key, required this.meeting});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> with WidgetsBindingObserver {
  Meeting get m => widget.meeting;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // listen to app lifecycle events
    debugPrint('MeetingAI: ResultScreen initState'); // ~ onCreate
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // resumed ~ onResume, inactive/paused ~ onPause, detached ~ onDestroy
    debugPrint('MeetingAI: ResultScreen lifecycle = $state');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    debugPrint('MeetingAI: ResultScreen dispose'); // ~ onDestroy
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _toggleTask(TaskItem t) async {
    setState(() => t.done = !t.done);
    if (m.id != null) {
      await MeetingDb.instance.updateTasks(m.id!, m.tasks); // U of CRUD
    }
  }

  /// Plain-text list of the tasks of one person (or of the unassigned ones).
  String _ownerText(String owner, List<TaskItem> list) {
    final b = StringBuffer('${L.t('tasks_for')} ${ownerLabel(owner)} - ${m.title}\n');
    for (final t in list) {
      b.writeln('${t.done ? '[x]' : '[ ]'} ${t.task}${t.due.isEmpty ? '' : ' (${t.due})'}');
    }
    return b.toString();
  }

  /// Files chapter: write in the internal storage of the app.
  Future<void> _saveFile() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final safe = m.title.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
      final f = File('${dir.path}/${safe}_${m.createdAt.millisecondsSinceEpoch}.md');
      await f.writeAsString(m.minutes.isEmpty ? m.shareText : m.minutes);
      _snack('${L.t('saved_to')} ${f.path}');
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _copyMinutes() async {
    await Clipboard.setData(
        ClipboardData(text: m.minutes.isEmpty ? m.shareText : m.minutes));
    _snack(L.t('copied'));
  }

  // ------------------------------------------------------------ tabs

  Widget _card({required Widget child, Color? color}) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: color ?? cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget _empty(String emoji, String text) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 8),
            Text(text),
          ],
        ),
      );

  Widget _summaryTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          Pill(icon: Icons.calendar_today, text: formatDate(m.createdAt)),
          Pill(
              icon: Icons.task_alt,
              text: '${m.tasks.length} ${L.t('tasks_word')}',
              color: const Color(0xFFFFA94D)),
          Pill(
              icon: Icons.person_outline,
              text: '${m.owners.length} ${L.t('owners_word')}',
              color: const Color(0xFFFF7AA8)),
        ]),
        const SizedBox(height: 8),
        _card(
          child: SelectableText(
            m.summary,
            style: const TextStyle(fontSize: 16.5, height: 1.45),
          ),
        ),
      ],
    );
  }

  Widget _decisionsTab() {
    if (m.decisions.isEmpty) return _empty('🤷', L.t('no_decisions'));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final d in m.decisions)
          _card(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_circle, color: Color(0xFF2EC4B6)),
                const SizedBox(width: 12),
                Expanded(
                  child: SelectableText(d,
                      style: const TextStyle(fontSize: 15.5, height: 1.4)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _tasksTab() {
    if (m.tasks.isEmpty) return _empty('🎉', L.t('no_tasks'));
    final done = m.tasks.where((t) => t.done).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('$done / ${m.tasks.length} ${L.t('tasks_done')}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: done / m.tasks.length,
            minHeight: 10,
          ),
        ),
        const SizedBox(height: 10),
        for (final t in m.tasks)
          _card(
            child: Row(
              children: [
                OwnerAvatar(name: t.isUnassigned ? '' : t.owner),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.task,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          decoration: t.done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(spacing: 6, runSpacing: 4, children: [
                        Pill(
                          icon: Icons.person_outline,
                          text: t.isUnassigned ? L.t('unassigned') : t.owner,
                          color: ownerColor(t.isUnassigned ? '' : t.owner),
                        ),
                        if (t.due.isNotEmpty)
                          Pill(
                            icon: Icons.schedule,
                            text: t.due,
                            color: const Color(0xFFFFA94D),
                          ),
                      ]),
                    ],
                  ),
                ),
                Checkbox(value: t.done, onChanged: (_) => _toggleTask(t)),
              ],
            ),
          ),
      ],
    );
  }

  /// The "responsables" of the project sheet: tasks grouped by person.
  Widget _ownersTab() {
    final groups = m.tasksByOwner;
    if (groups.isEmpty) return _empty('👥', L.t('no_tasks'));
    // named people first (A-Z), the unassigned tasks last
    final names = groups.keys.where((k) => k.isNotEmpty).toList()..sort();
    if (groups.containsKey('')) names.add('');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final name in names) _ownerCard(name, groups[name]!),
      ],
    );
  }

  Widget _ownerCard(String name, List<TaskItem> list) {
    final done = list.where((t) => t.done).length;
    final color = ownerColor(name);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OwnerAvatar(name: name, radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ownerLabel(name),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(
                      '$done / ${list.length} ${L.t('tasks_done')}',
                      style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.ios_share),
                tooltip: L.t('share_owner'),
                onPressed: () =>
                    Share.share(_ownerText(name, list), subject: m.title),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: list.isEmpty ? 0 : done / list.length,
              minHeight: 8,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          for (final t in list)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: t.done,
              onChanged: (_) => _toggleTask(t),
              title: Text(
                t.task,
                style: TextStyle(
                  decoration: t.done ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: t.due.isEmpty ? null : Text(t.due),
            ),
        ],
      ),
    );
  }

  Widget _textTab(String text, double size) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: SelectableText(text, style: TextStyle(fontSize: size, height: 1.45)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: L.t('share'),
              onPressed: () => Share.share(m.shareText, subject: m.title),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'copy') _copyMinutes();
                if (v == 'file') _saveFile();
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'copy', child: Text(L.t('copy_minutes'))),
                PopupMenuItem(value: 'file', child: Text(L.t('save_file'))),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: L.t('tab_summary')),
              Tab(text: L.t('tab_decisions')),
              Tab(text: L.t('tab_tasks')),
              Tab(text: L.t('tab_owners')),
              Tab(text: L.t('tab_minutes')),
              Tab(text: L.t('tab_transcript')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _summaryTab(),
            _decisionsTab(),
            _tasksTab(),
            _ownersTab(),
            _textTab(m.minutes.isEmpty ? m.shareText : m.minutes, 15),
            _textTab(m.transcript, 14.5),
          ],
        ),
      ),
    );
  }
}
