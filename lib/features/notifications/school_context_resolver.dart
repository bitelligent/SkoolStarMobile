import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:skoolzstar/core/network/api_client.dart';
import 'package:skoolzstar/core/network/api_endpoints.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/utils/json_utils.dart';
import 'package:skoolzstar/data/models/auth/app_role.dart';
import 'package:skoolzstar/data/models/auth/auth_context.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/data/repositories/chat_repository.dart';
import 'package:skoolzstar/features/parent/common/children_cubit.dart';

/// Puts a parent in the right school before a notification's item opens.
///
/// Pushes and notification rows say nothing about the school. Per backend:
/// * **chat** threads open from any context: nothing to do;
/// * **leave**: `GET /api/LeaveApplications/{id}` works across schools and
///   returns `instituteId`, which names the `Parent:{instituteId}` context;
/// * **feedback**: only visible in its own school's context and carries no
///   school id, so each of the parent's schools is tried in turn.
class SchoolContextResolver {
  SchoolContextResolver({
    required ApiClient api,
    required AuthRepository auth,
    required ChildrenCubit children,
  }) : _api = api,
       _auth = auth,
       _children = children;

  final ApiClient _api;
  final AuthRepository _auth;
  final ChildrenCubit _children;

  bool get _isParent => _auth.session.value.role?.usesParentModule ?? false;

  /// The account's schools in the active role (parent or student).
  List<AuthContext> get _parentContexts => [
    for (final c in _auth.availableContexts)
      if (c.appRole == _auth.session.value.role) c,
  ];

  /// Switches to the school of leave request [leaveId] (when it is another
  /// one) and selects its child, so the leave screen shows it. Returns
  /// whether the request was found; errors leave the context unchanged.
  Future<bool> prepareLeave(String leaveId) async {
    if (!_isParent) return false;
    final Object? json;
    try {
      json = await _api.get(ApiEndpoints.leaveById(leaveId));
    } on UnauthorizedException {
      rethrow;
    } on ApiException catch (e) {
      debugPrint('Leave $leaveId not available: $e');
      return false;
    }
    if (json is! Json) return false;
    final instituteId = json.intOrNull('instituteId');
    final studentId = json.strOrNull('studentId');

    final target = _parentContexts
        .where((c) => c.instituteId == instituteId)
        .firstOrNull;
    if (target != null && target.contextKey != _auth.session.value.contextKey) {
      await _auth.selectContext(target.contextKey);
    }
    if (studentId != null) await _selectChild(studentId);
    return true;
  }

  /// Finds the feedback thread of teacher observation [observationId] in
  /// the current school, then in the parent's other schools (switching to
  /// each). Ends in the school that has it, or back where it started.
  Future<String?> findFeedbackThread(
    String observationId,
    ChatRepository chat,
  ) async {
    final current = await chat.feedbackThreadIdFor(observationId);
    if (current != null || !_isParent) return current;

    final start = _auth.session.value.contextKey;
    final others = [
      for (final c in _parentContexts)
        if (c.contextKey != start) c,
    ];
    if (others.isEmpty) return null;

    for (final c in others) {
      try {
        await _auth.selectContext(c.contextKey);
        final id = await chat.feedbackThreadIdFor(observationId);
        if (id != null) return id;
      } on UnauthorizedException {
        rethrow;
      } on ApiException catch (e) {
        debugPrint('Feedback lookup in ${c.contextKey} failed: $e');
      }
    }
    if (start != null && _auth.session.value.contextKey != start) {
      try {
        await _auth.selectContext(start);
      } on ApiException catch (e) {
        debugPrint('Could not return to $start: $e');
      }
    }
    return null;
  }

  /// Waits for the children of the (possibly new) school, then selects one.
  Future<void> _selectChild(String studentId) async {
    try {
      final loaded = _children.state is ChildrenLoaded
          ? _children.state
          : await _children.stream
                .firstWhere((s) => s is ChildrenLoaded || s is ChildrenError)
                .timeout(const Duration(seconds: 10));
      if (loaded is! ChildrenLoaded) return;
      final child = loaded.children.where((c) => c.id == studentId).firstOrNull;
      if (child != null) await _children.select(child);
    } on TimeoutException {
      // The leave screen still opens on whichever child is selected.
    }
  }
}
