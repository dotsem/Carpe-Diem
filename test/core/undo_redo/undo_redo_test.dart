import 'dart:async';

import 'package:carpe_diem/core/undo_redo/command.dart';
import 'package:carpe_diem/core/undo_redo/undo_redo_provider.dart';
import 'package:carpe_diem/features/common/data/repositories/interfaces.dart';
import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_unit_of_work.dart';

class MockCommand extends Mock implements Command {}

class MockCrudRepository extends Mock implements ICrudRepository<String> {}

void main() {
  group('UndoRedoNotifier', () {
    late ProviderContainer container;
    late UndoRedoNotifier notifier;
    late FakeUnitOfWork uow;

    setUp(() {
      uow = FakeUnitOfWork();
      container = ProviderContainer(
        overrides: [unitOfWorkProvider.overrideWithValue(uow)],
      );
      notifier = container.read(undoRedoProvider.notifier);
    });

    tearDown(() {
      container.dispose();
    });

    test('each operation runs once in the unit of work', () async {
      final cmd = MockCommand();
      when(cmd.execute).thenAnswer((_) async {});
      when(cmd.undo).thenAnswer((_) async {});
      when(() => cmd.description).thenReturn('Command');

      await notifier.execute(cmd);
      expect(uow.runs, 1);
      await notifier.undo();
      expect(uow.runs, 2);
      await notifier.redo();
      expect(uow.runs, 3);
      await notifier.run(() async => null);
      expect(uow.runs, 4);
    });

    test('jumpTo across three steps runs once', () async {
      final commands = List.generate(4, (_) {
        final cmd = MockCommand();
        when(cmd.execute).thenAnswer((_) async {});
        when(cmd.undo).thenAnswer((_) async {});
        when(() => cmd.description).thenReturn('Command');
        return cmd;
      });
      for (final cmd in commands) {
        await notifier.execute(cmd);
      }
      final before = uow.runs;
      await notifier.jumpTo(commands.first);
      expect(uow.runs, before + 1);
      expect(notifier.state.undoStack, [commands.first]);
    });

    test('should have initial empty state', () {
      final state = notifier.state;
      expect(state.canUndo, isFalse);
      expect(state.canRedo, isFalse);
      expect(state.undoStack, isEmpty);
      expect(state.redoStack, isEmpty);
      expect(state.isProcessing, isFalse);
      expect(state.lastOperationType, equals(UndoRedoOperationType.none));
      expect(state.copyWith().canUndo, isFalse);
    });

    test('should execute command and update stack state', () async {
      final cmd = MockCommand();
      when(cmd.execute).thenAnswer((_) async => {});
      when(() => cmd.description).thenReturn('Mock Action');

      await notifier.execute(cmd);

      verify(cmd.execute).called(1);
      final state = notifier.state;
      expect(state.canUndo, isTrue);
      expect(state.canRedo, isFalse);
      expect(state.undoStack, equals([cmd]));
      expect(state.redoStack, isEmpty);
      expect(state.undoDescription, equals('Mock Action'));
      expect(state.redoDescription, isNull);
    });

    test('should handle undo and redo operations correctly', () async {
      final cmd = MockCommand();
      when(cmd.execute).thenAnswer((_) async => {});
      when(cmd.undo).thenAnswer((_) async => {});
      when(() => cmd.description).thenReturn('Mock Action');

      await notifier.execute(cmd);
      await notifier.undo();

      verify(cmd.undo).called(1);
      expect(notifier.state.canUndo, isFalse);
      expect(notifier.state.canRedo, isTrue);
      expect(notifier.state.undoStack, isEmpty);
      expect(notifier.state.redoStack, equals([cmd]));

      await notifier.redo();

      verify(cmd.execute).called(2);
      expect(notifier.state.canUndo, isTrue);
      expect(notifier.state.canRedo, isFalse);
      expect(notifier.state.undoStack, equals([cmd]));
      expect(notifier.state.redoStack, isEmpty);
    });

    test('queues execute calls in order', () async {
      final completer = Completer<void>();
      final firstCmd = MockCommand();
      final secondCmd = MockCommand();

      when(firstCmd.execute).thenAnswer((_) => completer.future);
      when(() => firstCmd.description).thenReturn('First');
      when(secondCmd.execute).thenAnswer((_) async => {});
      when(() => secondCmd.description).thenReturn('Second');

      final future = notifier.execute(firstCmd);
      final second = notifier.execute(secondCmd);
      await Future<void>.delayed(Duration.zero);
      verifyNever(secondCmd.execute);
      completer.complete();
      await Future.wait([future, second]);
      verify(secondCmd.execute).called(1);
      expect(notifier.state.undoStack, [firstCmd, secondCmd]);
    });

    test('undo queued behind execute undoes that execute', () async {
      final gate = Completer<void>();
      final cmd = MockCommand();
      when(cmd.execute).thenAnswer((_) => gate.future);
      when(cmd.undo).thenAnswer((_) async {});
      when(() => cmd.description).thenReturn('Command');

      final execute = notifier.execute(cmd);
      final undo = notifier.undo();
      gate.complete();
      await Future.wait([execute, undo]);

      verify(cmd.undo).called(1);
      expect(notifier.state.undoStack, isEmpty);
      expect(notifier.state.redoStack, [cmd]);
    });

    test('run builds after previous operation finishes', () async {
      final gate = Completer<void>();
      final cmd = MockCommand();
      var databaseValue = 0;
      when(cmd.execute).thenAnswer((_) async {
        await gate.future;
        databaseValue = 1;
      });
      when(() => cmd.description).thenReturn('Command');

      final execute = notifier.execute(cmd);
      var observed = -1;
      final run = notifier.run(() async {
        observed = databaseValue;
        return null;
      });
      await Future<void>.delayed(Duration.zero);
      expect(observed, -1);
      gate.complete();
      await Future.wait([execute, run]);
      expect(observed, 1);
      expect(notifier.state.undoStack, [cmd]);
    });

    test('null builder leaves stacks unchanged', () async {
      await notifier.run(() async => null);
      expect(notifier.state.undoStack, isEmpty);
      expect(notifier.state.redoStack, isEmpty);
      expect(notifier.state.isProcessing, isFalse);
    });

    test('failure reaches its caller and does not poison queue', () async {
      final failed = MockCommand();
      final next = MockCommand();
      when(failed.execute).thenThrow(StateError('failed'));
      when(next.execute).thenAnswer((_) async {});
      when(() => next.description).thenReturn('Next');

      final failure = expectLater(notifier.execute(failed), throwsStateError);
      final success = notifier.execute(next);
      await Future.wait([failure, success]);
      expect(notifier.state.undoStack, [next]);
      expect(notifier.state.isProcessing, isFalse);
    });

    test('two queued undos with one command give one undo', () async {
      final cmd = MockCommand();
      when(cmd.execute).thenAnswer((_) async {});
      when(cmd.undo).thenAnswer((_) async {});
      when(() => cmd.description).thenReturn('Command');
      await notifier.execute(cmd);

      await Future.wait([notifier.undo(), notifier.undo()]);
      verify(cmd.undo).called(1);
      expect(notifier.state.redoStack, [cmd]);
    });

    test('processing transitions once for each queued operation', () async {
      final transitions = <bool>[];
      final subscription = container.listen(undoRedoProvider, (previous, next) {
        if (previous?.isProcessing != next.isProcessing) {
          transitions.add(next.isProcessing);
        }
      });
      final first = MockCommand();
      final second = MockCommand();
      for (final cmd in [first, second]) {
        when(cmd.execute).thenAnswer((_) async {});
        when(() => cmd.description).thenReturn('Command');
      }

      await Future.wait([notifier.execute(first), notifier.execute(second)]);
      expect(transitions, [true, false, true, false]);
      subscription.close();
    });

    test('nested execute from builder throws assertion', () async {
      final cmd = MockCommand();
      await expectLater(
        notifier.run(() async {
          await notifier.execute(cmd);
          return null;
        }),
        throwsA(isA<AssertionError>()),
      );
      expect(notifier.state.isProcessing, isFalse);
    });

    test('should evict oldest command when exceeding stack limit', () async {
      // populate 50 commands
      final commands = List.generate(50, (i) {
        final cmd = MockCommand();
        when(cmd.execute).thenAnswer((_) async => {});
        when(() => cmd.description).thenReturn('Command $i');
        return cmd;
      });

      for (final cmd in commands) {
        await notifier.execute(cmd);
      }

      expect(notifier.state.undoStack.length, equals(50));
      expect(notifier.state.undoStack.first, equals(commands.first));

      // push 51st command
      final extraCmd = MockCommand();
      when(extraCmd.execute).thenAnswer((_) async => {});
      when(() => extraCmd.description).thenReturn('Extra Command');

      await notifier.execute(extraCmd);

      expect(notifier.state.undoStack.length, equals(50));
      expect(notifier.state.undoStack.first, equals(commands[1]));
      expect(notifier.state.undoStack.last, equals(extraCmd));
    });

    test('should return unmodifiable lists for stacks', () async {
      final cmd = MockCommand();
      when(cmd.execute).thenAnswer((_) async => {});
      when(() => cmd.description).thenReturn('Mock Action');

      await notifier.execute(cmd);

      expect(() => notifier.state.undoStack.add(cmd), throwsUnsupportedError);
      expect(() => notifier.state.redoStack.add(cmd), throwsUnsupportedError);
    });

    test('should support jumping back and forth via jumpTo', () async {
      final c1 = MockCommand();
      final c2 = MockCommand();
      final c3 = MockCommand();

      for (final c in [c1, c2, c3]) {
        when(c.execute).thenAnswer((_) async => {});
        when(c.undo).thenAnswer((_) async => {});
        when(() => c.description).thenReturn('Cmd');
        await notifier.execute(c);
      }

      // stack: [c1, c2, c3]. jumpTo c1 should undo c3 and c2.
      await notifier.jumpTo(c1);

      verify(c3.undo).called(1);
      verify(c2.undo).called(1);
      verifyNever(c1.undo);

      expect(notifier.state.undoStack, equals([c1]));
      expect(notifier.state.redoStack, equals([c3, c2]));

      // jumpTo c3 should redo c2 and c3.
      await notifier.jumpTo(c3);

      verify(c2.execute).called(2); // once initially, once on jumpTo
      verify(c3.execute).called(2);

      expect(notifier.state.undoStack, equals([c1, c2, c3]));
      expect(notifier.state.redoStack, isEmpty);
    });

    test(
      'should handle exception during execute and leave state clean',
      () async {
        final cmd = MockCommand();
        when(cmd.execute).thenThrow(Exception('execution failed'));
        when(() => cmd.description).thenReturn('Mock Action');

        await expectLater(notifier.execute(cmd), throwsA(isA<Exception>()));

        final state = notifier.state;
        expect(state.canUndo, isFalse);
        expect(state.isProcessing, isFalse);
        expect(state.lastOperationType, equals(UndoRedoOperationType.none));
        expect(state.undoStack, isEmpty);
      },
    );

    test('jumpTo restores stacks when grouped undo fails', () async {
      final first = MockCommand();
      final second = MockCommand();
      when(first.execute).thenAnswer((_) async {});
      when(second.execute).thenAnswer((_) async {});
      when(first.undo).thenAnswer((_) async {});
      when(second.undo).thenThrow(StateError('undo'));
      when(() => first.description).thenReturn('First');
      when(() => second.description).thenReturn('Second');
      await notifier.execute(first);
      await notifier.execute(second);

      await expectLater(notifier.jumpTo(first), throwsStateError);

      expect(notifier.state.undoStack, [first, second]);
      expect(notifier.state.redoStack, isEmpty);
    });

    test('jumpTo restores stacks when grouped redo fails', () async {
      final first = MockCommand();
      final second = MockCommand();
      when(first.execute).thenAnswer((_) async {});
      when(second.execute).thenAnswer((_) async {});
      when(first.undo).thenAnswer((_) async {});
      when(second.undo).thenAnswer((_) async {});
      when(() => first.description).thenReturn('First');
      when(() => second.description).thenReturn('Second');
      await notifier.execute(first);
      await notifier.execute(second);
      await notifier.jumpTo(first);
      when(second.execute).thenThrow(StateError('redo'));

      await expectLater(notifier.jumpTo(second), throwsStateError);

      expect(notifier.state.undoStack, [first]);
      expect(notifier.state.redoStack, [second]);
    });

    test(
      'should handle exception during undo and restore command to undoStack',
      () async {
        final cmd = MockCommand();
        when(cmd.execute).thenAnswer((_) async => {});
        when(cmd.undo).thenThrow(Exception('undo failed'));
        when(() => cmd.description).thenReturn('Mock Action');

        await notifier.execute(cmd);
        await expectLater(notifier.undo(), throwsA(isA<Exception>()));

        final state = notifier.state;
        expect(state.canUndo, isTrue);
        expect(state.canRedo, isFalse);
        expect(state.undoStack, equals([cmd]));
        expect(state.redoStack, isEmpty);
        expect(state.isProcessing, isFalse);
        expect(state.lastOperationType, equals(UndoRedoOperationType.none));
      },
    );

    test(
      'should handle exception during redo and restore command to redoStack',
      () async {
        final cmd = MockCommand();
        when(cmd.execute).thenAnswer((_) async => {});
        when(cmd.undo).thenAnswer((_) async => {});
        when(() => cmd.description).thenReturn('Mock Action');

        await notifier.execute(cmd);
        await notifier.undo();

        when(cmd.execute).thenThrow(Exception('redo failed'));

        await expectLater(notifier.redo(), throwsA(isA<Exception>()));

        final state = notifier.state;
        expect(state.canUndo, isFalse);
        expect(state.canRedo, isTrue);
        expect(state.undoStack, isEmpty);
        expect(state.redoStack, equals([cmd]));
        expect(state.isProcessing, isFalse);
        expect(state.lastOperationType, equals(UndoRedoOperationType.none));
      },
    );
  });

  group('Commands Class Tests', () {
    late MockCrudRepository mockRepo;

    setUp(() {
      mockRepo = MockCrudRepository();
      when(() => mockRepo.repositoryName).thenReturn('TestItem');
    });

    test('CreateCommand triggers insert and delete', () async {
      when(() => mockRepo.insert(any())).thenAnswer((_) async => {});
      when(() => mockRepo.delete(any())).thenAnswer((_) async => {});

      final cmd = CreateCommand<String>(
        repo: mockRepo,
        item: 'item1',
        id: '1',
        displayName: 'Item One',
      );

      expect(cmd.description, equals('Create TestItem: "Item One"'));

      await cmd.execute();
      verify(() => mockRepo.insert('item1')).called(1);

      await cmd.undo();
      verify(() => mockRepo.delete('1')).called(1);
    });

    test('UpdateCommand triggers update with next and previous', () async {
      when(() => mockRepo.update(any())).thenAnswer((_) async => {});

      final cmd = UpdateCommand<String>(
        repo: mockRepo,
        previous: 'item_old',
        next: 'item_new',
        displayName: 'Item Config',
      );

      expect(cmd.description, equals('Update TestItem: "Item Config"'));

      await cmd.execute();
      verify(() => mockRepo.update('item_new')).called(1);

      await cmd.undo();
      verify(() => mockRepo.update('item_old')).called(1);
    });

    test('DeleteCommand triggers delete and insert', () async {
      when(() => mockRepo.delete(any())).thenAnswer((_) async => {});
      when(() => mockRepo.insert(any())).thenAnswer((_) async => {});

      final cmd = DeleteCommand<String>(
        repo: mockRepo,
        item: 'item1',
        id: '1',
        displayName: 'Item One',
      );

      expect(cmd.description, equals('Delete TestItem: "Item One"'));

      await cmd.execute();
      verify(() => mockRepo.delete('1')).called(1);

      await cmd.undo();
      verify(() => mockRepo.insert('item1')).called(1);
    });
  });
}
