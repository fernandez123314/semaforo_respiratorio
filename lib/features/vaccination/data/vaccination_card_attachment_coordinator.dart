import 'dart:async';
import 'dart:collection';

/// Shared coordination for vaccination-card photo storage and attachment rows.
///
/// Child-scoped operations for the same child run one at a time, while
/// operations for different children may proceed concurrently. Reconciliation
/// runs exclusively: it waits for active child operations to finish and holds
/// new ones until its pass completes.
///
/// Callers must not invoke another coordinated operation from inside an
/// operation callback. All locks are released in `finally`, including after
/// errors.
class VaccinationCardAttachmentCoordinator {
  final Map<int, Future<void>> _childLanes = <int, Future<void>>{};
  final Queue<Completer<void>> _sharedWaiters = Queue<Completer<void>>();
  final Queue<Completer<void>> _exclusiveWaiters = Queue<Completer<void>>();
  int _activeShared = 0;
  bool _exclusiveActive = false;

  /// Runs [action] serialized against other operations for [childId] and
  /// against reconciliation passes.
  Future<T> runForChild<T>(int childId, Future<T> Function() action) async {
    final Future<void> previous =
        _childLanes[childId] ?? Future<void>.value();
    final Completer<void> laneCompleter = Completer<void>();
    final Future<void> laneDone = laneCompleter.future;
    _childLanes[childId] = laneDone;

    try {
      await previous;
      await _acquireShared();
      try {
        return await action();
      } finally {
        _releaseShared();
      }
    } finally {
      laneCompleter.complete();
      if (identical(_childLanes[childId], laneDone)) {
        _childLanes.remove(childId);
      }
    }
  }

  /// Runs a reconciliation [action] exclusively against all coordinated child
  /// operations.
  Future<T> runReconciliation<T>(Future<T> Function() action) {
    if (!_exclusiveActive &&
        _activeShared == 0 &&
        _exclusiveWaiters.isEmpty) {
      _exclusiveActive = true;
      return _runExclusive(action);
    }
    final Completer<void> waiter = Completer<void>();
    _exclusiveWaiters.add(waiter);
    return waiter.future.then((_) => _runExclusive(action));
  }

  Future<T> _runExclusive<T>(Future<T> Function() action) async {
    try {
      return await action();
    } finally {
      _releaseExclusive();
    }
  }

  Future<void> _acquireShared() {
    if (!_exclusiveActive && _exclusiveWaiters.isEmpty) {
      _activeShared++;
      return Future<void>.value();
    }
    final Completer<void> waiter = Completer<void>();
    _sharedWaiters.add(waiter);
    return waiter.future;
  }

  void _releaseShared() {
    if (_activeShared <= 0) {
      return;
    }
    _activeShared--;
    if (_activeShared == 0 && _exclusiveWaiters.isNotEmpty) {
      _startExclusive(_exclusiveWaiters.removeFirst());
    }
  }

  void _releaseExclusive() {
    _exclusiveActive = false;
    if (_exclusiveWaiters.isNotEmpty) {
      if (_activeShared == 0) {
        _startExclusive(_exclusiveWaiters.removeFirst());
      }
      return;
    }
    while (_sharedWaiters.isNotEmpty) {
      final Completer<void> waiter = _sharedWaiters.removeFirst();
      _activeShared++;
      waiter.complete();
    }
  }

  void _startExclusive(Completer<void> waiter) {
    _exclusiveActive = true;
    waiter.complete();
  }
}
