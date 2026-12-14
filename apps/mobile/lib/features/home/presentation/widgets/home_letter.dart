import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/app_glass_alert_dialog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/home_letters.dart';
import '../../data/home_letter_repository.dart';
import 'home_foreground_portal.dart';
import 'home_hanging_story_cards.dart';

class HomeLetterEnvelope extends StatelessWidget {
  const HomeLetterEnvelope({
    required this.width,
    required this.count,
    required this.onTap,
    super.key,
  });

  final double width;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pin = HomeHangingCardAttachment.maybeOf(context);
    const aspectRatio = 1.75;
    final paperWidth = width * .79 * .75;
    final grip = pin?.pinTip ?? Offset(width / 2, 8);
    final size = Size(width, width * .82);
    return HomeForegroundPortal(
      portalKey: const Key('home-letter-portal'),
      layoutKey: size,
      placeholder: SizedBox.fromSize(size: size),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Semantics(
              button: true,
              label: '새 편지 $count통 열기',
              child: GestureDetector(
                key: const Key('home-letter-open'),
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: width - grip.dx,
                      top: grip.dy - 8,
                      width: paperWidth,
                      child: Transform.rotate(
                        angle: -math.atan(aspectRatio),
                        alignment: Alignment.topRight,
                        child: const AspectRatio(
                          aspectRatio: aspectRatio,
                          child: CustomPaint(
                            key: Key('home-letter-paper'),
                            painter: _EnvelopePainter(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (pin != null) pin.pin(key: const Key('home-letter-pin')),
        ],
      ),
    );
  }
}

class _EnvelopePainter extends CustomPainter {
  const _EnvelopePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paper = Offset.zero & size;
    final ink = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.5;
    final fold = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * .5, size.height * .57)
      ..lineTo(size.width, 0)
      ..moveTo(0, size.height)
      ..lineTo(size.width * .41, size.height * .4674)
      ..moveTo(size.width, size.height)
      ..lineTo(size.width * .59, size.height * .4674);
    canvas
      ..drawRect(paper, Paint()..color = Colors.white)
      ..drawPath(fold, ink)
      ..drawRect(paper, ink);
  }

  @override
  bool shouldRepaint(_EnvelopePainter oldDelegate) => false;
}

Future<void> openHomeLetter(
  BuildContext context,
  WidgetRef ref,
  List<HomeLetter> letters,
) async {
  final letter = letters.length == 1
      ? letters.first
      : await showAppGlassDialog<HomeLetter>(
          context: context,
          builder: (dialog) => AppGlassAlertDialog(
            scrollable: true,
            title: const Text('도착한 편지'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final item in letters)
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, item),
                    child: Text(item.title),
                  ),
              ],
            ),
          ),
        );
  if (letter == null || !context.mounted) return;
  final confirmed = await showAppGlassDialog<bool>(
    context: context,
    builder: (dialog) => AppGlassAlertDialog(
      scrollable: true,
      title: Text(letter.title),
      content: Text(letter.body, style: AppTextStyles.homeBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('확인'),
        ),
      ],
    ),
  );
  if (!context.mounted || confirmed != true) return;
  try {
    await ref.read(homeLetterRepositoryProvider).markRead(letter.id);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('읽음 상태를 저장하지 못했어요. 다시 시도해 주세요.')),
      );
    }
    return;
  }
  if (!context.mounted) return;
  ref.invalidate(homeLettersProvider);
}
