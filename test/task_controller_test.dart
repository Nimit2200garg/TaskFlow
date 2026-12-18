import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/taskflow.dart';

void main() {
  late DateTime now;
  late InMemoryTaskStorage storage;
  late TaskController controller;

  setUp(() async {
    now = DateTime(2026, 1, 5, 9, 0);
    storage = InMemoryTaskStorage();
    controller = TaskController(storage: storage, clock: () => now);
    await controller.load();
  });

  group('nested tasks', () {
    test('subtasks hang under their parent at any depth', () async {
      final onboarding = await controller.addTask(title: 'Onboard new hire');
      final docs =
          await controller.addTask(title: 'Collect documents', parentId: onboarding.id);
      final pan = await controller.addTask(title: 'PAN card', parentId: docs.id);

      expect(controller.rootTasks.map((t) => t.id), [onboarding.id]);
      expect(controller.childrenOf(onboarding.id).map((t) => t.id), [docs.id]);
      expect(controller.descendantsOf(onboarding.id).map((t) => t.id),
          [docs.id, pan.id]);
      expect(controller.ancestorsOf(pan.id).map((t) => t.id),
          [onboarding.id, docs.id]);
    });

    test('ticking a parent ticks every subtask', () async {
      final parent = await controller.addTask(title: 'Parent');
      final a = await controller.addTask(title: 'A', parentId: parent.id);
      final b = await controller.addTask(title: 'B', parentId: a.id);

      await controller.setDone(parent.id, true);

      expect(controller.byId(a.id)!.isDone, isTrue);
      expect(controller.byId(b.id)!.isDone, isTrue);
    });

    test('finishing the last open subtask ticks the parents', () async {
      final parent = await controller.addTask(title: 'Parent');
      final a = await controller.addTask(title: 'A', parentId: parent.id);
      final b = await controller.addTask(title: 'B', parentId: parent.id);

      await controller.setDone(a.id, true);
      expect(controller.byId(parent.id)!.isDone, isFalse);
      expect(controller.progressOf(parent.id), 0.5);

      await controller.setDone(b.id, true);
      expect(controller.byId(parent.id)!.isDone, isTrue);
      expect(controller.progressOf(parent.id), 1.0);
    });

    test('reopening or adding a subtask reopens the parents', () async {
      final top = await controller.addTask(title: 'Top');
      final mid = await controller.addTask(title: 'Mid', parentId: top.id);
      final leaf = await controller.addTask(title: 'Leaf', parentId: mid.id);
      await controller.setDone(top.id, true);

      await controller.setDone(leaf.id, false);
      expect(controller.byId(mid.id)!.isDone, isFalse);
      expect(controller.byId(top.id)!.isDone, isFalse);

      await controller.setDone(top.id, true);
      await controller.addTask(title: 'Another leaf', parentId: mid.id);
      expect(controller.byId(top.id)!.isDone, isFalse);
    });

    test('deleting a task removes its whole subtree', () async {
      final parent = await controller.addTask(title: 'Parent');
      final child = await controller.addTask(title: 'Child', parentId: parent.id);
      await controller.addTask(title: 'Grandchild', parentId: child.id);
      await controller.addTask(title: 'Unrelated');

      await controller.deleteTask(parent.id);

      expect(controller.allTasks.map((t) => t.title), ['Unrelated']);
    });

    test('rejects a blank title or an unknown parent', () async {
      await expectLater(controller.addTask(title: '   '), throwsArgumentError);
      await expectLater(
        controller.addTask(title: 'X', parentId: 'missing'),
        throwsArgumentError,
      );
    });
  });

  group('follow-ups', () {
    test('become due once their time passes', () async {
      final task = await controller.addTask(title: 'Appraisal');
      await controller.addFollowUp(task.id,
          note: 'Chase manager', remindAt: now.add(const Duration(hours: 2)));

      expect(controller.dueFollowUps(), isEmpty);
      expect(controller.upcomingFollowUps(), hasLength(1));

      now = now.add(const Duration(hours: 3));
      expect(controller.dueFollowUps().single.followUp.note, 'Chase manager');
    });

    test('snooze pushes it later and done closes it', () async {
      final task = await controller.addTask(title: 'Leave request');
      final f = await controller.addFollowUp(task.id,
          note: 'Check approval', remindAt: now);
      expect(controller.dueFollowUps(), hasLength(1));

      await controller.snoozeFollowUp(task.id, f.id, const Duration(days: 1));
      expect(controller.dueFollowUps(), isEmpty);

      now = now.add(const Duration(days: 2));
      expect(controller.dueFollowUps(), hasLength(1));

      await controller.setFollowUpDone(task.id, f.id, true);
      expect(controller.dueFollowUps(), isEmpty);
    });
  });

  group('persistence', () {
    test('tasks and follow-ups survive a reload', () async {
      final parent = await controller.addTask(
        title: 'Quarterly review',
        priority: TaskPriority.high,
        dueDate: DateTime(2026, 3, 31),
      );
      await controller.addTask(title: 'Self review', parentId: parent.id);
      await controller.addFollowUp(parent.id,
          note: 'Ping HR', remindAt: DateTime(2026, 3, 20, 10));

      final reloaded = TaskController(storage: storage, clock: () => now);
      await reloaded.load();

      final restored = reloaded.byId(parent.id)!;
      expect(restored.priority, TaskPriority.high);
      expect(restored.dueDate, DateTime(2026, 3, 31));
      expect(restored.followUps.single.note, 'Ping HR');
      expect(reloaded.childrenOf(parent.id).single.title, 'Self review');
    });

    test('json round trip keeps every field', () {
      final task = Task(
        id: 't1',
        parentId: 'p1',
        title: 'Title',
        notes: 'Notes',
        priority: TaskPriority.low,
        dueDate: DateTime(2026, 2, 1),
        isDone: true,
        createdAt: DateTime(2026, 1, 1),
        completedAt: DateTime(2026, 1, 2),
        followUps: [
          FollowUp(id: 'f1', note: 'n', remindAt: DateTime(2026, 1, 3)),
        ],
      );

      final copy = Task.fromJson(task.toJson());

      expect(copy.toJson(), task.toJson());
    });
  });
}
