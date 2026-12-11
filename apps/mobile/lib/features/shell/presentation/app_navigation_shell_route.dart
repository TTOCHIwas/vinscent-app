// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show MaterialPage;
import 'package:go_router/go_router.dart';

import 'app_shell.dart';

ShellRoute buildAppNavigationShellRoute({
  required List<StatefulShellBranch> branches,
  required List<RouteBase> routes,
  bool observeAttention = true,
}) {
  final branchKey = GlobalKey<StatefulNavigationShellState>();
  return ShellRoute(
    pageBuilder: (context, state, child) {
      final selectedBranch = _branchIn(
        GoRouter.of(context).routerDelegate.currentConfiguration.matches,
      );
      final location = _browsingLocation(state.uri.path);
      return CupertinoPage<void>(
        key: state.pageKey,
        canPop: false,
        child: AppShell(
          location: location,
          navigationShellKey: selectedBranch == null ? null : branchKey,
          selectedIndex:
              selectedBranch ?? (location.startsWith('/monthly') ? 2 : 0),
          rootBackHandledByChild: location == '/monthly',
          observeAttention: observeAttention,
          child: child,
        ),
      );
    },
    routes: [
      StatefulShellRoute.indexedStack(
        key: branchKey,
        pageBuilder: (context, state, shell) =>
            MaterialPage<void>(key: state.pageKey, canPop: false, child: shell),
        branches: branches,
      ),
      ...routes,
    ],
  );
}

String _browsingLocation(String location) {
  if (location.startsWith('/calendar/event')) return '/calendar';
  if (location == '/home/question/edit') return '/home/question';
  if (location.startsWith('/home/recordings/')) return '/home/recordings';
  if (location == '/settings/character') return '/settings';
  return location;
}

int? _branchIn(List<RouteMatchBase> matches) {
  int? result;
  for (final match in matches) {
    if (match is ShellRouteMatch) {
      result = _branchIn(match.matches) ?? result;
    } else if (match is ImperativeRouteMatch) {
      result = _branchIn(match.matches.matches) ?? result;
    } else if (match.route case GoRoute(:final path)) {
      result = switch (path) {
        '/home' => 0,
        '/calendar' => 1,
        '/ai' => 2,
        _ => result,
      };
    }
  }
  return result;
}
