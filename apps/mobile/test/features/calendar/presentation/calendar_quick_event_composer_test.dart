import 'dart:async';
import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/features/calendar/data/calendar_quick_event_input.dart';
import 'package:vinscent/features/calendar/data/couple_calendar_event.dart';
import 'package:vinscent/features/calendar/data/couple_calendar_event_repository.dart';
import 'package:vinscent/features/calendar/presentation/couple_calendar_event_editor_screen.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_quick_event_composer.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';

import '../../../support/couple_fixtures.dart';

const _input = Key('calendar-quick-event-input');
const _add = Key('calendar-quick-event-add');
const _draw = Key('calendar-quick-event-draw');

void main() {
  for (final reducedMotion in [false, true]) {
    testWidgets(
      'a cancelled press preserves the draft with reduced motion=$reducedMotion',
      (tester) async {
        final repository = _Repository();
        await _pump(tester, repository, reducedMotion: reducedMotion);
        await tester.enterText(find.byKey(_input), '산책');
        await tester.pump();
        final press = await tester.startGesture(
          tester.getCenter(find.byKey(_add)),
        );
        await tester.pump(const Duration(milliseconds: 150));
        expect(repository.requests, isEmpty);
        await press.cancel();
        await tester.pumpAndSettle();
        expect(repository.requests, isEmpty);
        expect(
          tester.widget<TextField>(find.byKey(_input)).controller!.text,
          '산책',
        );
        await tester.tap(find.byKey(_add));
        await tester.pumpAndSettle();
        expect(repository.requests, hasLength(1));
      },
    );
  }

  for (final withReminder in [false, true]) {
    testWidgets('registers a quick event with reminder=$withReminder', (
      tester,
    ) async {
      final repository = _Repository();
      await _pump(tester, repository);
      await tester.enterText(
        find.byKey(_input),
        withReminder ? '오전 7시 조깅' : '조깅',
      );
      await tester.pump();
      await tester.tap(find.byKey(_add));
      await tester.pumpAndSettle();
      expect(repository.requests, hasLength(1));
      final request = repository.requests.single;
      expect(request.title, '조깅');
      expect(request.eventDate, DateTime(2026, 8, 2));
      expect(request.reminder.isEnabled, withReminder);
      if (withReminder) {
        expect(request.reminder.hour, 7);
        expect(request.reminder.offsetDays, 0);
      }
      expect(repository.previewBytes, isNull);
      expect(
        tester.widget<TextField>(find.byKey(_input)).controller!.text,
        isEmpty,
      );
      expect(find.byKey(_input), findsOneWidget);
    });
  }

  testWidgets('keeps the draft and event ID after a failed save', (
    tester,
  ) async {
    final repository = _Repository()..error = StateError('offline');
    await _pump(tester, repository);
    await tester.enterText(find.byKey(_input), '산책');
    await tester.pump();
    await tester.tap(find.byKey(_add));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(_input)).controller!.text, '산책');
    expect(find.text('일정을 저장하지 못했어요'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byKey(_input)))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
    repository.error = null;
    await tester.tap(find.byKey(_add));
    await tester.pumpAndSettle();
    expect(repository.requests, hasLength(2));
    expect(repository.requests.first.eventId, repository.requests.last.eventId);
  });

  testWidgets('prevents duplicate saves while a request is pending', (
    tester,
  ) async {
    final completion = Completer<void>();
    final repository = _Repository()..gate = completion.future;
    await _pump(tester, repository);
    await tester.enterText(find.byKey(_input), '산책');
    await tester.pump();
    await tester.tap(find.byKey(_add));
    await tester.pump();
    expect(tester.widget<IconButton>(find.byKey(_add)).onPressed, isNull);
    expect(tester.widget<IconButton>(find.byKey(_draw)).onPressed, isNull);
    expect(repository.requests, hasLength(1));
    completion.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('validates a time-only input before creating an event', (
    tester,
  ) async {
    final repository = _Repository();
    await _pump(tester, repository);
    await tester.enterText(find.byKey(_input), '오전 7시');
    await tester.pump();
    await tester.tap(find.byKey(_add));
    await tester.pumpAndSettle();
    expect(repository.requests, isEmpty);
    expect(
      tester.widget<TextField>(find.byKey(_input)).controller!.text,
      '오전 7시',
    );
  });

  testWidgets('blocks header and system back while a drawn event is saving', (
    tester,
  ) async {
    final completion = Completer<void>();
    addTearDown(() {
      if (!completion.isCompleted) completion.complete();
    });
    final repository = _Repository()..gate = completion.future;
    await _pump(tester, repository);
    await tester.enterText(find.byKey(_input), '산책');
    await tester.pump();
    await tester.tap(find.byKey(_draw));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('calendar-event-save')));
    await tester.pump();
    expect(repository.requests, hasLength(1));
    await tester.tap(find.byTooltip('뒤로가기'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(_input).hitTestable(), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(_input).hitTestable(), findsNothing);
    completion.complete();
    await tester.pumpAndSettle();
    expect(repository.requests, hasLength(1));
    expect(
      tester.widget<TextField>(find.byKey(_input)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('opens drawing directly and cancels without saving the draft', (
    tester,
  ) async {
    final repository = _Repository();
    await _pump(tester, repository);
    await tester.enterText(find.byKey(_input), '오후 3시 산책');
    await tester.pump();
    await tester.tap(find.byKey(_draw));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('calendar-event-drawing-canvas')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('calendar-event-basic-step')), findsNothing);
    final editor = tester.widget<CoupleCalendarEventEditorScreen>(
      find.byType(CoupleCalendarEventEditorScreen),
    );
    expect(editor.initialDate, DateTime(2026, 8, 2));
    expect(editor.quickInput!.title, '산책');
    expect(editor.quickInput!.reminder.hour, 15);
    await tester.tap(find.byTooltip('뒤로가기'));
    await tester.pumpAndSettle();
    expect(repository.requests, isEmpty);
    expect(
      tester.widget<TextField>(find.byKey(_input)).controller!.text,
      '오후 3시 산책',
    );
  });

  testWidgets('saves a drawn event with the quick title and reminder', (
    tester,
  ) async {
    final repository = _Repository();
    await _pump(tester, repository);
    await tester.enterText(find.byKey(_input), '오후 3시 산책');
    await tester.pump();
    await tester.tap(find.byKey(_draw));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('calendar-event-drawing-canvas')),
      const Offset(50, 30),
    );
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('calendar-event-save')));
      for (
        var attempt = 0;
        attempt < 100 && repository.previewBytes == null;
        attempt++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    expect(repository.previewBytes, isNotEmpty);
    await tester.pumpAndSettle();
    expect(repository.requests.single.title, '산책');
    expect(repository.requests.single.reminder.hour, 15);
    expect(repository.previewBytes, isNotEmpty);
    expect(repository.drawingBytes, isNotEmpty);
    expect(
      tester.widget<TextField>(find.byKey(_input)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('does not register after edit access is revoked', (tester) async {
    final repository = _Repository();
    final canEdit = ValueNotifier(true);
    addTearDown(canEdit.dispose);
    await _pump(tester, repository, canEdit: canEdit);
    await tester.enterText(find.byKey(_input), '산책');
    canEdit.value = false;
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_add));
    await tester.pumpAndSettle();
    expect(repository.requests, isEmpty);
  });

  testWidgets('fits a narrow screen with enlarged text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pump(tester, _Repository(), textScale: 2);
    await tester.enterText(find.byKey(_input), '오전 7시 조깅');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(_add).hitTestable(), findsOneWidget);
    expect(find.byKey(_draw).hitTestable(), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _Repository repository, {
  ValueNotifier<bool>? canEdit,
  double textScale = 1,
  bool reducedMotion = false,
}) async {
  final router = GoRouter(
    initialLocation: '/calendar',
    routes: [
      GoRoute(
        path: '/calendar',
        builder: (context, state) => Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(18),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: CalendarQuickEventComposer(
                selectedDate: DateTime(2026, 8, 2),
              ),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/calendar/event/new',
        builder: (context, state) => Scaffold(
          body: CoupleCalendarEventEditorScreen.create(
            initialDate: DateTime.parse(state.uri.queryParameters['date']!),
            quickInput: state.extra as CalendarQuickEventInput,
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        coupleControllerProvider.overrideWithBuild((ref, notifier) async {
          if (canEdit != null) {
            void onChange() => ref.invalidateSelf();
            canEdit.addListener(onChange);
            ref.onDispose(() => canEdit.removeListener(onChange));
          }
          return canEdit?.value == false
              ? null
              : activeCouple(
                  relationshipStartDate: DateTime(2026, 5, 1),
                  currentDate: DateTime(2026, 7, 26),
                );
        }),
        coupleCalendarEventRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reducedMotion,
          ),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Repository implements CoupleCalendarEventRepository {
  final requests = <CoupleCalendarEventSaveRequest>[];
  Uint8List? previewBytes;
  Uint8List? drawingBytes;
  Future<void>? gate;
  Object? error;

  @override
  Future<CoupleCalendarEvent> saveEvent({
    required String coupleId,
    required CoupleCalendarEventSaveRequest request,
    Uint8List? previewBytes,
    Uint8List? drawingDataBytes,
  }) async {
    requests.add(request);
    await gate;
    if (error != null) throw error!;
    this.previewBytes = previewBytes;
    drawingBytes = drawingDataBytes;
    return CoupleCalendarEvent(
      id: request.eventId,
      coupleId: coupleId,
      title: request.title,
      eventDate: request.eventDate,
      occurrenceDate: request.eventDate,
      repeatRule: request.repeatRule,
      memo: request.memo,
      revision: 1,
      createdByUserId: 'user',
      updatedByUserId: 'user',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      reminder: request.reminder,
    );
  }

  @override
  Future<List<CoupleCalendarEvent>> fetchOccurrences({
    required DateTime startDate,
    required DateTime endDate,
  }) async => [];

  @override
  Future<CoupleCalendarEvent?> fetchEvent(String eventId) async => null;

  @override
  Future<Uint8List> fetchArtworkDrawingData(String drawingDataPath) async =>
      Uint8List(0);

  @override
  Future<void> deleteEvent({
    required String eventId,
    required int expectedRevision,
  }) async {}
}
