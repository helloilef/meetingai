import 'dart:convert';

class TaskItem {
  final String task;
  final String owner;
  final String due;

  /// Checked by the user in the Tasks tab (saved in SQLite with the task).
  bool done;

  TaskItem({
    required this.task,
    required this.owner,
    required this.due,
    this.done = false,
  });

  factory TaskItem.fromJson(Map<String, dynamic> j) {
    final rawOwner = (j['owner'] ?? '').toString().trim();
    return TaskItem(
      task: (j['task'] ?? '').toString(),
      owner: rawOwner.isEmpty ? 'Unassigned' : rawOwner,
      due: (j['due'] ?? '').toString(),
      done: j['done'] == true,
    );
  }

  Map<String, dynamic> toJson() =>
      {'task': task, 'owner': owner, 'due': due, 'done': done};

  /// True when nobody is responsible for the task.
  bool get isUnassigned {
    final o = owner.trim().toLowerCase();
    return o.isEmpty ||
        o == 'unassigned' ||
        o == 'non assigné' ||
        o == 'non assigne' ||
        o == 'n/a' ||
        o == 'none' ||
        o == 'null';
  }
}

class Meeting {
  final int? id;
  final String title;
  final DateTime createdAt;
  final String transcript;
  final String summary;
  final List<String> decisions;
  final List<TaskItem> tasks;
  final String minutes;
  final bool favorite;

  Meeting({
    this.id,
    required this.title,
    required this.createdAt,
    required this.transcript,
    required this.summary,
    required this.decisions,
    required this.tasks,
    required this.minutes,
    this.favorite = false,
  });

  Meeting copyWith({int? id, String? title, bool? favorite}) => Meeting(
        id: id ?? this.id,
        title: title ?? this.title,
        createdAt: createdAt,
        transcript: transcript,
        summary: summary,
        decisions: decisions,
        tasks: tasks,
        minutes: minutes,
        favorite: favorite ?? this.favorite,
      );

  /// Build a Meeting from the JSON returned by the backend /analyze
  factory Meeting.fromAnalysis({
    required String title,
    required String transcript,
    required Map<String, dynamic> data,
  }) {
    return Meeting(
      title: title,
      createdAt: DateTime.now(),
      transcript: transcript,
      summary: (data['summary'] ?? '').toString(),
      decisions:
          (data['decisions'] as List? ?? []).map((e) => e.toString()).toList(),
      tasks: (data['tasks'] as List? ?? [])
          .map((e) => TaskItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      minutes: (data['minutes'] ?? '').toString(),
    );
  }

  /// Meeting -> row for SQLite (the ContentValues of the course)
  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'created_at': createdAt.toIso8601String(),
        'transcript': transcript,
        'summary': summary,
        'decisions': jsonEncode(decisions),
        'tasks': jsonEncode(tasks.map((t) => t.toJson()).toList()),
        'minutes': minutes,
        'favorite': favorite ? 1 : 0,
      };

  /// Row from SQLite -> Meeting (what you do with a Cursor)
  factory Meeting.fromMap(Map<String, Object?> m) => Meeting(
        id: m['id'] as int?,
        title: m['title'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        transcript: m['transcript'] as String,
        summary: (m['summary'] ?? '') as String,
        decisions:
            List<String>.from(jsonDecode((m['decisions'] ?? '[]') as String)),
        tasks: (jsonDecode((m['tasks'] ?? '[]') as String) as List)
            .map((e) => TaskItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        minutes: (m['minutes'] ?? '') as String,
        favorite: (m['favorite'] ?? 0) == 1,
      );

  /// Tasks grouped by responsible person (the "responsables" of the project
  /// sheet). Unassigned tasks are all grouped under the key ''.
  Map<String, List<TaskItem>> get tasksByOwner {
    final map = <String, List<TaskItem>>{};
    for (final t in tasks) {
      final key = t.isUnassigned ? '' : t.owner.trim();
      map.putIfAbsent(key, () => <TaskItem>[]).add(t);
    }
    return map;
  }

  /// Names of the people who have at least one task.
  List<String> get owners =>
      tasksByOwner.keys.where((k) => k.isNotEmpty).toList();

  int get openTasks => tasks.where((t) => !t.done).length;

  /// Plain text used for sharing
  String get shareText {
    final b = StringBuffer('$title\n\n$summary\n\nDecisions:\n');
    for (final d in decisions) {
      b.writeln('- $d');
    }
    b.writeln('\nTasks:');
    for (final t in tasks) {
      b.writeln('- ${t.owner}: ${t.task} ${t.due}');
    }
    return b.toString();
  }
}
