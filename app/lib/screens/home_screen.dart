import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db.dart';
import '../models.dart';
import '../strings.dart';
import '../ui.dart';
import 'new_meeting_screen.dart';
import 'result_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// WidgetsBindingObserver = we receive the lifecycle events (Chapter 3).
class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  /// Channel to the Kotlin MainActivity: gives us the text received through an
  /// implicit ACTION_SEND intent (Chapter 4, receiving side).
  static const _channel = MethodChannel('meetingai/intent');

  final _search = TextEditingController();
  List<Meeting> _meetings = [];
  int _total = 0;
  int _openTasks = 0;
  int _ownersCount = 0;
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    debugPrint('MeetingAI: HomeScreen initState'); // ~ onCreate
    _load(); // like loading data in onCreate
    _checkSharedText();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('MeetingAI: HomeScreen lifecycle = $state');
    if (state == AppLifecycleState.resumed) {
      _load(); // ~ onResume: refresh the data
      _checkSharedText(); // a text may have been shared to us meanwhile
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    debugPrint('MeetingAI: HomeScreen dispose'); // ~ onDestroy
    super.dispose();
  }

  Future<void> _load() async {
    final db = MeetingDb.instance;
    final everything = await db.all();
    final shown = _query.isEmpty ? everything : await db.search(_query);
    final owners = <String>{};
    var open = 0;
    for (final m in everything) {
      open += m.openTasks;
      owners.addAll(m.owners.map((o) => o.toLowerCase()));
    }
    final n = await db.count();
    if (!mounted) return; // the screen may be gone after the await
    setState(() {
      _meetings = shown;
      _total = n;
      _openTasks = open;
      _ownersCount = owners.length;
      _loading = false;
    });
  }

  /// Another app shared some text with MeetingAI (implicit intent received).
  Future<void> _checkSharedText() async {
    try {
      final text = await _channel.invokeMethod<String>('getSharedText');
      if (text != null && text.trim().isNotEmpty && mounted) {
        await _openNew(initialText: text);
      }
    } on MissingPluginException {
      // not running on Android: nothing to do
    } on PlatformException {
      // ignore
    }
  }

  /// Explicit intent with data (initialText) and a result (the new Meeting).
  Future<void> _openNew({String? initialText}) async {
    final created = await Navigator.push<Meeting>(
      context,
      MaterialPageRoute(
        builder: (_) => NewMeetingScreen(initialText: initialText),
      ),
    );
    await _load(); // refresh the list
    if (created != null && mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ResultScreen(meeting: created)),
      );
      await _load();
    }
  }

  Future<void> _openMeeting(Meeting m) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResultScreen(meeting: m)),
    );
    await _load(); // task checkboxes may have changed
  }

  Future<void> _delete(Meeting m) async {
    await MeetingDb.instance.delete(m.id!);
    await _load();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(SnackBar(
      content: Text(L.t('deleted')),
      action: SnackBarAction(
        label: L.t('undo'),
        onPressed: () async {
          await MeetingDb.instance.insert(m); // put it back
          await _load();
        },
      ),
    ));
  }

  Future<void> _rename(Meeting m) async {
    final newTitle = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: m.title),
    );
    if (newTitle == null || newTitle.trim().isEmpty) return;
    await MeetingDb.instance.updateTitle(m.id!, newTitle.trim()); // U of CRUD
    await _load();
  }

  Future<void> _togglePin(Meeting m) async {
    await MeetingDb.instance.setFavorite(m.id!, !m.favorite);
    await _load();
  }

  void _actions(Meeting m) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(L.t('rename')),
              onTap: () {
                Navigator.pop(ctx);
                _rename(m);
              },
            ),
            ListTile(
              leading: Icon(m.favorite ? Icons.push_pin : Icons.push_pin_outlined),
              title: Text(m.favorite ? L.t('unpin') : L.t('pin')),
              onTap: () {
                Navigator.pop(ctx);
                _togglePin(m);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(L.t('delete')),
              onTap: () {
                Navigator.pop(ctx);
                _delete(m);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ widgets

  Widget _hero(ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [cs.primary, cs.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      L.t('hero_title'),
                      style: TextStyle(
                        color: cs.onPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      L.t('hero_sub'),
                      style: TextStyle(
                        color: cs.onPrimary.withValues(alpha: 0.9),
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Text('🎙️', style: TextStyle(fontSize: 46)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _stat(cs, '$_total', L.t('stat_meetings')),
              const SizedBox(width: 10),
              _stat(cs, '$_openTasks', L.t('stat_open')),
              const SizedBox(width: 10),
              _stat(cs, '$_ownersCount', L.t('stat_owners')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(ColorScheme cs, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    color: cs.onPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: cs.onPrimary.withValues(alpha: 0.9), fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: TextField(
        controller: _search,
        onChanged: (v) {
          _query = v.trim();
          _load();
        },
        decoration: InputDecoration(
          hintText: L.t('search'),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _search.clear();
                    _query = '';
                    _load();
                  },
                ),
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
      ),
    );
  }

  Widget _empty(bool searching) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Text(searching ? '🔍' : '🗂️', style: const TextStyle(fontSize: 56)),
          const SizedBox(height: 12),
          Text(
            searching ? L.t('no_match') : L.t('empty_title'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          if (!searching) ...[
            const SizedBox(height: 6),
            Text(L.t('empty_sub'), textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }

  Widget _card(Meeting m, ColorScheme cs) {
    final owners = m.owners;
    return Dismissible(
      key: ValueKey('meeting-${m.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: cs.errorContainer,
          borderRadius: BorderRadius.circular(22),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(Icons.delete_outline, color: cs.onErrorContainer),
      ),
      onDismissed: (_) {
        setState(() => _meetings.remove(m)); // must leave the tree at once
        _delete(m);
      },
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        color: cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _openMeeting(m),
          onLongPress: () => _actions(m),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(
                          colors: [cs.primary, cs.tertiary],
                        ),
                      ),
                      child: Icon(Icons.groups_2_rounded, color: cs.onPrimary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatDate(m.createdAt),
                            style: TextStyle(
                                fontSize: 12, color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    if (m.favorite)
                      Icon(Icons.push_pin, size: 18, color: cs.primary),
                    IconButton(
                      icon: const Icon(Icons.more_vert),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _actions(m),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Pill(
                      icon: Icons.task_alt,
                      text:
                          '${m.tasks.length} ${plural(m.tasks.length, L.t('task_word'), L.t('tasks_word'))}',
                      color: const Color(0xFFFFA94D),
                    ),
                    Pill(
                      icon: Icons.gavel_rounded,
                      text: '${m.decisions.length} ${L.t('decisions_word')}',
                      color: const Color(0xFF2EC4B6),
                    ),
                    Pill(
                      icon: Icons.person_outline,
                      text:
                          '${owners.length} ${plural(owners.length, L.t('owner_word'), L.t('owners_word'))}',
                      color: const Color(0xFFFF7AA8),
                    ),
                  ],
                ),
                if (owners.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final o in owners.take(5))
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 4),
                          child: OwnerAvatar(name: o, radius: 12),
                        ),
                      if (owners.length > 5)
                        Text('+${owners.length - 5}',
                            style: TextStyle(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(L.t('app_name'),
            style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: L.t('settings'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  _hero(cs),
                  _searchBar(),
                  if (_meetings.isEmpty) _empty(_query.isNotEmpty),
                  for (final m in _meetings) _card(m, cs),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openNew(),
        icon: const Icon(Icons.add),
        label: Text(L.t('new_meeting')),
      ),
    );
  }
}

/// Dialog with its own TextEditingController (disposed with the dialog).
class _RenameDialog extends StatefulWidget {
  final String initial;
  const _RenameDialog({required this.initial});

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(L.t('rename')),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: InputDecoration(
          labelText: L.t('title'),
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(L.t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: Text(L.t('ok')),
        ),
      ],
    );
  }
}
