import 'package:flutter/material.dart';
import 'result_screen.dart';
import '../db.dart';
import '../models.dart';
import 'new_meeting_screen.dart';
import 'settings_screen.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Meeting> _meetings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load(); // like loading data in onCreate
  }

  Future<void> _load() async {
    final list = await MeetingDb.instance.all();
    if (!mounted) return; // the screen may be gone after the await
    setState(() {
      _meetings = list;
      _loading = false;
    });
  }

  Future<void> _delete(Meeting m) async {
    setState(() => _meetings.remove(m));
    await MeetingDb.instance.delete(m.id!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MeetingAI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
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
          : _meetings.isEmpty
              ? const Center(child: Text('No meetings yet. Tap + to analyse one.'))
              : ListView.builder(
                  itemCount: _meetings.length,
                  itemBuilder: (context, i) {
                    final m = _meetings[i];
                    return Dismissible(
                      key: ValueKey(m.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red.shade100,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete),
                      ),
                      onDismissed: (_) => _delete(m),
                      child: ListTile(
                        leading: const Icon(Icons.groups),
                        title: Text(m.title),
                        subtitle: Text(
                          '${m.createdAt.toLocal().toString().substring(0, 16)} · ${m.tasks.length} tasks',
                        ),
                       onTap: () {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ResultScreen(meeting: m)),
  );
},
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
  // wait for the result of the other screen (registerForActivityResult)
  final created = await Navigator.push<Meeting>(
    context,
    MaterialPageRoute(builder: (_) => const NewMeetingScreen()),
  );
  await _load(); // refresh the list
  if (created != null && mounted) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResultScreen(meeting: created)),
    );
  }
},
        icon: const Icon(Icons.add),
        label: const Text('New meeting'),
      ),
    );
  }
}
