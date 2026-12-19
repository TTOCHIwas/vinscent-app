import assert from 'node:assert/strict';
import test from 'node:test';

import {
  appEventTypes,
  notificationBodyFor,
  notificationTypeFor,
  preferenceColumnFor,
  routeFor,
} from '../../functions/send-app-notification/notification_contract.ts';

const asynchronousAiEvents = [
  'ai_direct_answer_ready',
  'ai_direct_answer_failed',
  'ai_focused_partner_waiting',
] as const;

test('home letters respect space preferences and open the home screen', () => {
  for (const event of ['service_notice', 'recording_slot_reward'] as const) {
    assert.equal(notificationTypeFor(event), 'couple_activity');
    assert.equal(preferenceColumnFor(event), 'couple_activity_enabled');
    assert.equal(routeFor(event), '/home');
    assert.ok(notificationBodyFor(event).length > 0);
  }
});

test('routes asynchronous AI updates through the shared AI notification path', () => {
  for (const eventType of asynchronousAiEvents) {
    assert.equal(notificationTypeFor(eventType), 'ai_update');
    assert.equal(preferenceColumnFor(eventType), 'ai_updates_enabled');
    assert.equal(routeFor(eventType), '/ai');
    assert.notEqual(notificationBodyFor(eventType).trim(), '');
  }
});

test('keeps direct question notification bodies private', () => {
  assert.equal(
    notificationBodyFor('ai_direct_answer_ready'),
    '물어본 질문에 답을 준비했어',
  );
  assert.equal(
    notificationBodyFor('ai_direct_answer_failed'),
    '이번에는 답을 준비하지 못했어... 다시 물어봐 줘',
  );
});

test('retired AI feedback is not a dispatchable event', () => {
  assert.equal(appEventTypes.some((type: string) => type === 'ai_feedback_ready'), false);
});

test('routes memory review notifications to the memory screen', () => {
  assert.equal(routeFor('ai_memory_review_ready'), '/ai/memories');
});
