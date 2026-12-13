import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { inviteCode, deviceFor, waitlistRequest } from "../app/invite/invitation.ts";

test("초대 코드는 프래그먼트의 유효한 6자리만 허용한다", () => {
  assert.equal(inviteCode("#abc234"), "ABC234");
  for (const input of ["", "ABC234", "#ABC230", "#ABC23I", "#ABC234&name=A", "#ABC2345", "#ABC234\n"]) {
    assert.equal(inviteCode(input), null);
  }
});

test("카카오톡 내장 브라우저도 플랫폼에 맞게 안내한다", () => {
  assert.equal(deviceFor("Mozilla/5.0 (Linux; Android 15; SM-S) KAKAOTALK"), "android");
  assert.equal(deviceFor("Mozilla/5.0 (iPhone; CPU iPhone OS 17) KAKAOTALK"), "ios");
  assert.equal(deviceFor("desktop"), "other");
});

test("출시 알림은 동의가 있어야 하고 초대 코드를 포함하지 않는다", () => {
  assert.equal(waitlistRequest("a@example.org", false), null);
  assert.equal(waitlistRequest("abc", true), null);
  assert.deepEqual(waitlistRequest(" a@example.org ", true), {
    email: "a@example.org", consent: true, version: "android-v1",
  });
});

test("정적 초대 페이지는 개인 정보 없는 공용 미리보기만 제공한다", async () => {
  const html = await readFile(new URL("../out/invite.html", import.meta.url), "utf8");
  assert.match(html, /property="og:title" content="단짠에서 초대장이 도착했어요"/);
  assert.match(html, /property="og:image" content="https:\/\/danjjan-policy.pages.dev\/invite-preview.png"/);
  assert.match(html, /name="robots" content="noindex, nofollow"/);
  assert.doesNotMatch(html, /ABC234|❤️|✨/);
  const png = await readFile(new URL("../out/invite-preview.png", import.meta.url));
  assert.equal(png.readUInt32BE(16), 1200);
  assert.equal(png.readUInt32BE(20), 630);
});

test("출시 안내의 보관 기한과 계정 분리를 공개한다", async () => {
  const html = await readFile(new URL("../out/privacy.html", import.meta.url), "utf8");
  assert.match(html, /Android 출시 알림 신청/);
  assert.match(html, /최대 180일/);
  assert.match(html, /초대 코드나 앱 계정과/);
});
