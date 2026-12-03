import 'dart:async';

import 'package:carpe_diem/core/constants/app_constants.dart';
import 'package:carpe_diem/core/undo_redo/command.dart';
import 'package:carpe_diem/core/undo_redo/unit_of_work.dart';
import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum UndoRedoOperationType { execute, undo, redo, none }

class UndoRedoState {
  final bool canUndo;
  final bool canRedo;
  final String? undoDescription;
  final String? redoDescription;
  final bool isProcessing;
  final UndoRedoOperationType lastOperationType;
  final List<Command> undoStack;
  final List<Command> redoStack;

  const UndoRedoState({
    required this.canUndo,
    required this.canRedo,
    this.isProcessing = false,
    this.lastOperationType = UndoRedoOperationType.none,
    this.undoDescription,
    this.redoDescription,
    this.undoStack = const [],
    this.redoStack = const [],
  });

  UndoRedoState copyWith({
    bool? canUndo,
    bool? canRedo,
    bool? isProcessing,
    UndoRedoOperationType? lastOperationType,
    String? undoDescription,
    String? redoDescription,
    List<Command>? undoStack,
    List<Command>? redoStack,
  }) {
    return UndoRedoState(
      canUndo: canUndo ?? this.canUndo,
      canRedo: canRedo ?? this.canRedo,
      isProcessing: isProcessing ?? this.isProcessing,
      lastOperationType: lastOperationType ?? this.lastOperationType,
      undoDescription: undoDescription ?? this.undoDescription,
      redoDescription: redoDescription ?? this.redoDescription,
      undoStack: undoStack ?? this.undoStack,
      redoStack: redoStack ?? this.redoStack,
    );
  }
}

class UndoRedoNotifier extends Notifier<UndoRedoState> {
  late IUnitOfWork _uow;
  final _undoStack = <Command>[];
  final _redoStack = <Command>[];
  Future<void> _tail = Future.value();

  Future<T> _serial<T>(Future<T> Function() op) {
    assert(
      Zone.current[#undoRedoLock] != true,
      'nested undo/redo op deadlocks',
    );
    final result = _tail.then(
      (_) => runZoned(() => _uow.run(op), zoneValues: {#undoRedoLock: true}),
    );
    // why: one failed op must not poison every op queued after it
    _tail = result.then((_) {}, onError: (_) {});
    return result;
  }

  @override
  UndoRedoState build() {
    _uow = ref.watch(unitOfWorkProvider);
    return const UndoRedoState(canUndo: false, canRedo: false);
  }

  /// Builds and executes a command in order with other undo/redo operations.
  /// A null command is skipped. Errors leave the stacks unchanged.
  Future<void> run(Future<Command?> Function() build) => _serial(() async {
    state = state.copyWith(
      isProcessing: true,
      lastOperationType: UndoRedoOperationType.execute,
    );
    try {
      final cmd = await build();
      if (cmd != null) {
        await _executeNow(cmd);
      } else {
        _updateState(UndoRedoOperationType.none);
      }
    } catch (_) {
      _updateState(UndoRedoOperationType.none);
      rethrow;
    }
  });

  Future<void> execute(Command cmd) => _serial(() => _executeNow(cmd));

  Future<void> _executeNow(Command cmd) async {
    state = state.copyWith(
      isProcessing: true,
      lastOperationType: UndoRedoOperationType.execute,
    );
    try {
      await cmd.execute();
      _undoStack.add(cmd);
      if (_undoStack.length > AppConstants.maxUndoRedoStackSize) {
        _undoStack.removeAt(0);
      }
      _redoStack.clear();
      _updateState(UndoRedoOperationType.execute);
    } catch (e) {
      _updateState(UndoRedoOperationType.none);
      rethrow;
    }
  }

  Future<void> undo() => _serial(_undoNow);

  Future<void> _undoNow() async {
    if (_undoStack.isEmpty) return;
    state = state.copyWith(
      isProcessing: true,
      lastOperationType: UndoRedoOperationType.undo,
    );
    final cmd = _undoStack.removeLast();
    try {
      await cmd.undo();
      _redoStack.add(cmd);
      _updateState(UndoRedoOperationType.undo);
    } catch (e) {
      _undoStack.add(cmd);
      _updateState(UndoRedoOperationType.none);
      rethrow;
    }
  }

  Future<void> redo() => _serial(_redoNow);

  Future<void> _redoNow() async {
    if (_redoStack.isEmpty) return;
    state = state.copyWith(
      isProcessing: true,
      lastOperationType: UndoRedoOperationType.redo,
    );
    final cmd = _redoStack.removeLast();
    try {
      await cmd.execute();
      _undoStack.add(cmd);
      _updateState(UndoRedoOperationType.redo);
    } catch (e) {
      _redoStack.add(cmd);
      _updateState(UndoRedoOperationType.none);
      rethrow;
    }
  }

  Future<void> jumpTo(Command targetCommand) =>
      _serial(() => _jumpToNow(targetCommand));

  Future<void> _jumpToNow(Command targetCommand) async {
    final undoIndex = _undoStack.indexOf(targetCommand);
    if (undoIndex != -1) {
      final undosCount = _undoStack.length - 1 - undoIndex;
      if (undosCount <= 0) return;

      state = state.copyWith(
        isProcessing: true,
        lastOperationType: UndoRedoOperationType.undo,
      );
      final revertedCommands = <Command>[];
      try {
        for (var i = 0; i < undosCount; i++) {
          if (_undoStack.isEmpty) break;
          final cmd = _undoStack.removeLast();
          revertedCommands.add(cmd);
          await cmd.undo();
          _redoStack.add(cmd);
        }
        _updateState(UndoRedoOperationType.undo);
      } catch (e) {
        for (final cmd in revertedCommands.reversed) {
          _redoStack.remove(cmd);
          _undoStack.add(cmd);
        }
        _updateState(UndoRedoOperationType.none);
        rethrow;
      }
    } else {
      final redoIndex = _redoStack.indexOf(targetCommand);
      if (redoIndex != -1) {
        final redoesCount = _redoStack.length - redoIndex;
        if (redoesCount <= 0) return;

        state = state.copyWith(
          isProcessing: true,
          lastOperationType: UndoRedoOperationType.redo,
        );
        final executedCommands = <Command>[];
        try {
          for (var i = 0; i < redoesCount; i++) {
            if (_redoStack.isEmpty) break;
            final cmd = _redoStack.removeLast();
            executedCommands.add(cmd);
            await cmd.execute();
            _undoStack.add(cmd);
          }
          _updateState(UndoRedoOperationType.redo);
        } catch (e) {
          for (final cmd in executedCommands.reversed) {
            _undoStack.remove(cmd);
            _redoStack.add(cmd);
          }
          _updateState(UndoRedoOperationType.none);
          rethrow;
        }
      }
    }
  }

  void _updateState(UndoRedoOperationType type) {
    state = UndoRedoState(
      canUndo: _undoStack.isNotEmpty,
      canRedo: _redoStack.isNotEmpty,
      lastOperationType: type,
      undoDescription: _undoStack.isNotEmpty
          ? _undoStack.last.description
          : null,
      redoDescription: _redoStack.isNotEmpty
          ? _redoStack.last.description
          : null,
      undoStack: List.unmodifiable(_undoStack),
      redoStack: List.unmodifiable(_redoStack),
    );
  }
}

final undoRedoProvider = NotifierProvider<UndoRedoNotifier, UndoRedoState>(() {
  return UndoRedoNotifier();
});
