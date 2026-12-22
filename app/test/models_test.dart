import 'package:flutter_test/flutter_test.dart';
import 'package:meeting_ai/models.dart';

void main() {
  final data = {
    'summary': 'S',
    'decisions': ['Launch on the 15th'],
    'tasks': [
      {'task': 'Prepare the demo', 'owner': 'Karim', 'due': 'Friday'},
      {'task': 'Write the guide', 'owner': 'Leila', 'due': ''},
      {'task': 'Book the room', 'owner': 'Unassigned', 'due': 'tomorrow'},
      {'task': 'Test the app', 'owner': 'Karim', 'due': ''},
    ],
    'minutes': 'M',
  };

  test('tasks are grouped by owner (the responsables)', () {
    final m = Meeting.fromAnalysis(title: 't', transcript: 'x', data: data);
    expect(m.owners.toSet(), {'Karim', 'Leila'});
    expect(m.tasksByOwner['Karim']!.length, 2);
    expect(m.tasksByOwner[''], isNotNull); // unassigned
  });

  test('toMap / fromMap keep tasks, done flag and favorite', () {
    final m = Meeting.fromAnalysis(title: 't', transcript: 'x', data: data);
    m.tasks.first.done = true;
    final back = Meeting.fromMap(m.copyWith(favorite: true).toMap());
    expect(back.tasks.first.done, true);
    expect(back.favorite, true);
    expect(back.openTasks, 3);
  });

  test('a missing owner becomes Unassigned', () {
    final t = TaskItem.fromJson({'task': 'x', 'owner': null});
    expect(t.isUnassigned, true);
  });
}
