import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class AppOrientationPolicy extends StatefulWidget {
  const AppOrientationPolicy({super.key, required this.child});

  final Widget child;

  @override
  State<AppOrientationPolicy> createState() => _AppOrientationPolicyState();
}

class _AppOrientationPolicyState extends State<AppOrientationPolicy>
    with WidgetsBindingObserver {
  ui.FlutterView? _view;
  bool? _portraitOnly;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _view = View.maybeOf(context);
    _updateOrientations();
  }

  @override
  void didChangeMetrics() => _updateOrientations();

  void _updateOrientations() {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    final display = _view?.display;
    if (display == null ||
        display.size.isEmpty ||
        display.devicePixelRatio <= 0) {
      return;
    }
    final portraitOnly =
        display.size.shortestSide / display.devicePixelRatio < 600;
    if (_portraitOnly == portraitOnly) return;
    _portraitOnly = portraitOnly;
    unawaited(
      SystemChrome.setPreferredOrientations(
        portraitOnly ? const [DeviceOrientation.portraitUp] : const [],
      ).catchError((Object error, StackTrace stack) {
        _portraitOnly = null;
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'app orientation policy',
          ),
        );
      }),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _view = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
