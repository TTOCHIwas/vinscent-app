// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/record_date_label.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_event_artwork.dart';
import 'package:vinscent/features/questions/data/daily_question_answer_state.dart';
import 'package:vinscent/features/questions/presentation/widgets/question_answer_sections.dart';
import 'package:vinscent/features/story_loops/data/story_loop_question_detail.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_preview_surface.dart';

import '../../../support/story_loop_fixtures.dart';
import 'calendar_screen_test_support.dart';

void main() {
  for (final size in [
    const Size(390, 844),
    const Size(600, 840),
    const Size(790, 1240),
    const Size(1024, 1366),
    const Size(1024, 768),
  ]) {
    testWidgets(
      'date header and content follow the portrait detail bounds at $size',
      (tester) async {
        _setViewport(tester, size);
        final date = DateTime(2026, 5, 5);
        await pumpCalendar(
          tester,
          initialDate: date,
          repository: FakeStoryLoopReadRepository(
            details: {date: sampleStoryLoopDetail(coupleDate: date)},
          ),
          calendarEvents: [
            calendarEvent(id: 'event', title: '함께하는 일정', date: date),
          ],
        );
        final portrait = size.width >= 600 && size.height > size.width;
        final story = tester.getRect(
          find.byKey(const Key('calendar-story-detail-content')),
        );
        final event = tester.getRect(
          find.byKey(const ValueKey('calendar-event-row-surface-event')),
        );
        if (portrait) {
          final expectedWidth = size.width == 1024 ? 840.0 : size.width - 64;
          expect(story.width, closeTo(expectedWidth, .1));
          expect(
            story.left,
            closeTo(tester.getRect(find.byType(RecordDateLabel)).left, .1),
          );
        } else {
          expect(story.width, size.width < 560 ? size.width - 40 : 520);
        }
        expect(event.left, closeTo(story.left, .1));
        expect(event.width, story.width);
        final pairWidth = portrait
            ? (story.width.clamp(0, 720) - 16) / 2
            : (story.width - 16) / 2;
        for (final card in tester.widgetList<StoryCardPreviewSurface>(
          find.byType(StoryCardPreviewSurface),
        )) {
          expect(card.width, closeTo(pairWidth, .1));
        }
        final artwork = tester.widget<CalendarEventArtwork>(
          find.descendant(
            of: find.byKey(const ValueKey('calendar-event-row-surface-event')),
            matching: find.byType(CalendarEventArtwork),
          ),
        );
        expect(artwork.size, portrait ? 64 : 44);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('one tablet card uses more room than one slot of a pair', (
    tester,
  ) async {
    _setViewport(tester, const Size(790, 1240));
    final date = DateTime(2026, 5, 5);
    await pumpCalendar(
      tester,
      initialDate: date,
      repository: FakeStoryLoopReadRepository(
        details: {
          date: sampleStoryLoopDetail(
            coupleDate: date,
            cardCount: 1,
            cards: [sampleDetailCard()],
          ),
        },
      ),
    );
    final card = tester.widget<StoryCardPreviewSurface>(
      find.byType(StoryCardPreviewSurface).first,
    );
    expect(card.width, 420);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'tablet answers share a row only when text has enough room, scale $scale',
      (tester) async {
        _setViewport(tester, const Size(790, 1240));
        final date = DateTime(2026, 5, 5);
        await pumpCalendar(
          tester,
          initialDate: date,
          textScaleFactor: scale,
          repository: FakeStoryLoopReadRepository(
            details: {date: sampleStoryLoopDetail(coupleDate: date)},
          ),
        );
        final mine = tester.getRect(find.byType(MyQuestionAnswerSection));
        final partner = tester.getRect(
          find.byType(PartnerQuestionAnswerSection),
        );
        if (scale == 1) {
          expect(mine.top, closeTo(partner.top, .1));
          expect(mine.right, lessThan(partner.left));
        } else {
          expect(partner.top, greaterThan(mine.bottom));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('tablet layout keeps an unrevealed partner answer private', (
    tester,
  ) async {
    _setViewport(tester, const Size(790, 1240));
    final date = DateTime(2026, 5, 5);
    await pumpCalendar(
      tester,
      initialDate: date,
      repository: FakeStoryLoopReadRepository(
        details: {
          date: sampleStoryLoopDetail(
            coupleDate: date,
            question: StoryLoopQuestionDetail(
              question: sampleDailyQuestion(assignedDate: date),
              answerState: sampleAnswerState(
                hasMyAnswer: false,
                hasPartnerAnswer: true,
                answerCount: 1,
              ),
            ),
          ),
        },
      ),
    );
    expect(find.text('상대 답변'), findsNothing);
    expect(
      find.text(PartnerQuestionAnswerSection.historyHiddenMessage),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.byType(PartnerQuestionAnswerSection)).dy,
      greaterThan(
        tester.getBottomLeft(find.byType(MyQuestionAnswerSection)).dy,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a partner answer without reveal data stays in one column', (
    tester,
  ) async {
    _setViewport(tester, const Size(790, 1240));
    final date = DateTime(2026, 5, 5);
    final complete = sampleAnswerState();
    await pumpCalendar(
      tester,
      initialDate: date,
      repository: FakeStoryLoopReadRepository(
        details: {
          date: sampleStoryLoopDetail(
            coupleDate: date,
            question: StoryLoopQuestionDetail(
              question: sampleDailyQuestion(assignedDate: date),
              answerState: DailyQuestionAnswerState(
                dailyQuestionId: complete.dailyQuestionId,
                status: complete.status,
                myAnswerId: complete.myAnswerId,
                myAnswerText: complete.myAnswerText,
                partnerAnswerExists: true,
                answerCount: 2,
              ),
            ),
          ),
        },
      ),
    );
    expect(find.text('상대 답변'), findsNothing);
    expect(
      tester.getTopLeft(find.byType(PartnerQuestionAnswerSection)).dy,
      greaterThan(
        tester.getBottomLeft(find.byType(MyQuestionAnswerSection)).dy,
      ),
    );
    expect(tester.takeException(), isNull);
  });
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
