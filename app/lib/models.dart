import 'dart:convert';

class TaskItem {
  final String task;
  final String owner;
  final String due;

  TaskItem({required this.task, required this.owner, required this.due});

  factory TaskItem.fromJson(Map<String, dynamic> j) => TaskItem(
        task: (j['task'] ?? '').toString(),
        owner: (j['owner'] ?? 'Unassigned').toString(),
        due: (j['due'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {'task': task, 'owner': owner, 'due': due};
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

  Meeting({
    this.id,
    required this.title,
    required this.createdAt,
    required this.transcript,
    required this.summary,
    required this.decisions,
    required this.tasks,
    required this.minutes,
  });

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
          .map((e) => TaskItem.fromJson(Map<String, dynamic>.from(e)))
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
      };

  /// Row from SQLite -> Meeting (what you do with a Cursor)
  factory Meeting.fromMap(Map<String, Object?> m) => Meeting(
        id: m['id'] as int?,
        title: m['title'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        transcript: m['transcript'] as String,
        summary: (m['summary'] ?? '') as String,
        decisions: List<String>.from(jsonDecode((m['decisions'] ?? '[]') as String)),
        tasks: (jsonDecode((m['tasks'] ?? '[]') as String) as List)
            .map((e) => TaskItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        minutes: (m['minutes'] ?? '') as String,
      );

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
