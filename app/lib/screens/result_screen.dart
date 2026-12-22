import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models.dart';

class ResultScreen extends StatefulWidget {
  final Meeting meeting;
  const ResultScreen({super.key, required this.meeting});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // listen to app lifecycle events
    debugPrint('MeetingAI: ResultScreen initState'); // ~ onCreate
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // resumed ~ onResume, inactive/paused ~ onPause, detached ~ onDestroy
    debugPrint('MeetingAI: lifecycle = $state');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    debugPrint('MeetingAI: ResultScreen dispose'); // ~ onDestroy
    super.dispose();
  }

  Widget _page(Widget child) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final m = widget.meeting;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(m.title),
         actions: [
  IconButton(
    icon: const Icon(Icons.share),
    onPressed: () => Share.share(m.shareText, subject: m.title),
  ),
],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Summary'),
              Tab(text: 'Decisions'),
              Tab(text: 'Tasks'),
              Tab(text: 'Minutes'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _page(SelectableText(m.summary, style: const TextStyle(fontSize: 17, height: 1.4))),
            m.decisions.isEmpty
                ? const Center(child: Text('No decisions detected.'))
                : ListView(
                    children: [
                      for (final d in m.decisions)
                        ListTile(
                          leading: const Icon(Icons.check_circle_outline),
                          title: Text(d),
                        ),
                    ],
                  ),
            m.tasks.isEmpty
                ? const Center(child: Text('No tasks detected.'))
                : ListView(
                    padding: const EdgeInsets.all(8),
                    children: [
                      for (final t in m.tasks)
                        Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Text(t.owner.isEmpty ? '?' : t.owner[0].toUpperCase()),
                            ),
                            title: Text(t.task),
                            subtitle: Text(
                              t.due.isEmpty ? t.owner : '${t.owner} · ${t.due}',
                            ),
                          ),
                        ),
                    ],
                  ),
            _page(SelectableText(m.minutes, style: const TextStyle(fontSize: 15, height: 1.4))),
          ],
        ),
      ),
    );
  }
}
