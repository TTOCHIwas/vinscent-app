import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_image_skeleton.dart';
import 'package:vinscent/features/characters/application/couple_character_controller.dart';
import 'package:vinscent/features/characters/data/couple_character.dart';
import 'package:vinscent/features/characters/presentation/widgets/couple_character_avatar.dart';

void main() {
  testWidgets(
    'character metadata loading reserves its size with the skeleton',
    (tester) async {
      final pending = Completer<CoupleCharacter?>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            coupleCharacterControllerProvider.overrideWithBuild(
              (ref, notifier) => pending.future,
            ),
          ],
          child: const MaterialApp(
            home: Center(
              child: CoupleCharacterAvatar(
                size: 140,
                loadingBuilder: AppImageSkeleton.builder,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(AppImageSkeleton), findsOneWidget);
      expect(
        tester.getSize(find.byType(AppImageSkeleton)),
        const Size.square(140),
      );
      pending.complete(null);
      await tester.pumpAndSettle();
      expect(find.byType(AppImageSkeleton), findsNothing);
      expect(find.byType(CharacterPlaceholder), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
