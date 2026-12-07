import 'package:flutter/widgets.dart';

class AppPresentationAnchorScope extends StatefulWidget {
  const AppPresentationAnchorScope({super.key, required this.child});
  final Widget child;

  static Offset? recentPointer(BuildContext context) => context
      .findAncestorStateOfType<_AppPresentationAnchorScopeState>()
      ?.recentPointer;

  @override
  State<AppPresentationAnchorScope> createState() =>
      _AppPresentationAnchorScopeState();
}

class _AppPresentationAnchorScopeState
    extends State<AppPresentationAnchorScope> {
  final _clock = Stopwatch()..start();
  Offset? _position;
  Duration? _recordedAt;

  Offset? get recentPointer {
    final recordedAt = _recordedAt;
    return recordedAt != null &&
            _clock.elapsed - recordedAt < const Duration(seconds: 1)
        ? _position
        : null;
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (event) {
      _position = event.position;
      _recordedAt = _clock.elapsed;
    },
    child: widget.child,
  );

  @override
  void dispose() {
    _clock.stop();
    super.dispose();
  }
}

Offset? appPresentationAnchor(BuildContext context) {
  final scope = context
      .findAncestorStateOfType<_AppPresentationAnchorScopeState>();
  final media = MediaQuery.of(scope?.context ?? context);
  if (media.size.width <= media.size.height || media.displayFeatures.isEmpty) {
    return null;
  }
  final pointer = AppPresentationAnchorScope.recentPointer(context);
  if (pointer != null) return pointer;
  final renderObject = context.findRenderObject();
  return renderObject is RenderBox && renderObject.hasSize
      ? renderObject.localToGlobal(renderObject.size.center(Offset.zero))
      : null;
}
