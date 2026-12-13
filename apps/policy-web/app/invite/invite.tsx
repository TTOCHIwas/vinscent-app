"use client";

import Image from "next/image";
import { useEffect, useState, type FormEvent } from "react";
import { policyRelease } from "../policy-release";
import { deviceFor, inviteCode, waitlistRequest } from "./invitation";
import styles from "./invite.module.css";

const store = "https://apps.apple.com/kr/app/id6801395995";
const endpoint = process.env.NEXT_PUBLIC_ANDROID_WAITLIST_URL ??
  (process.env.NODE_ENV === "production"
    ? "https://danjjan-api.vinscentlab.com/functions/v1/android-waitlist"
    : "");

export default function Invite() {
  const [invitation, setInvitation] = useState<{
    code: string | null;
    android: boolean;
  } | null>(null);

  useEffect(() => {
    function sync() {
      setInvitation({
        code: inviteCode(window.location.hash),
        android: deviceFor(navigator.userAgent) === "android",
      });
    }
    sync();
    window.addEventListener("hashchange", sync);
    return () => window.removeEventListener("hashchange", sync);
  }, []);

  return (
    <main className={styles.page}>
      <div className={styles.brand}>
        <Image src="/invite-preview.png" alt="단짠" width={1200} height={630} priority />
      </div>
      {!invitation ? (
        <p role="status">초대장을 열고 있어요…</p>
      ) : !invitation.code ? (
        <>
          <h1>초대 코드를 찾을 수 없어요</h1>
          <p>상대방에게 링크를 다시 보내 달라고 하거나<br />6자리 코드를 받아 앱에 입력해 주세요.</p>
        </>
      ) : (
        <>
          {invitation.android ? <AndroidNotice /> : (
            <IphoneInvite key={invitation.code} code={invitation.code} />
          )}
          <button className={styles.switcher} type="button" onClick={() =>
            setInvitation({ ...invitation, android: !invitation.android })}>
            {invitation.android ? "iPhone에서 연결하기" : "Android 출시 알림 받기"}
          </button>
        </>
      )}
      <noscript>초대장을 열려면 자바스크립트를 켜 주세요.</noscript>
    </main>
  );
}

function IphoneInvite({ code }: { code: string }) {
  const [feedback, setFeedback] = useState("");
  async function copy() {
    try {
      await navigator.clipboard.writeText(code);
      setFeedback("초대 코드를 복사했어요.");
    } catch {
      setFeedback("코드를 길게 눌러 직접 복사해 주세요.");
    }
  }
  return (
    <>
      <h1>초대장이 도착했어요!</h1>
      <p>단짠을 설치하고 초대 코드를 입력해 주세요.</p>
      <div className={styles.code}>
        <span>{code}</span>
        <button type="button" aria-label="초대 코드 복사" onClick={copy}>
          <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.65" aria-hidden="true">
            <rect x="3" y="7" width="14" height="14" rx="3" />
            <path d="M7 7V6a3 3 0 0 1 3-3h8a3 3 0 0 1 3 3v8a3 3 0 0 1-3 3h-1"/>
          </svg>
        </button>
      </div>
      <div className={styles.feedback} role="status">{feedback}</div>
      <a className={styles.primary} href={store}>App Store에서 다운로드</a>
      <a className={styles.open} href="vinscent://invite/couple">이미 설치했다면 앱 열기</a>
    </>
  );
}

function AndroidNotice() {
  const [status, setStatus] = useState<"idle" | "sending" | "sent" | "failed" | "limited" | "mail">("idle");
  const [email, setEmail] = useState("");
  const [consent, setConsent] = useState(false);
  const request = waitlistRequest(email, consent);
  const contact = policyRelease.publicContactEmail;
  const sending = status === "sending";

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!request || sending) return;
    if (!endpoint) {
      const subject = encodeURIComponent("단짠 Android 출시 알림 신청");
      const body = encodeURIComponent("출시 알림 신청 이메일 " + request.email +
        "\n출시 알림을 위한 이메일 수집·이용에 동의합니다. (android-v1)");
      setStatus("mail");
      window.location.href = "mailto:" + contact + "?subject=" + subject + "&body=" + body;
      return;
    }
    setStatus("sending");
    try {
      const response = await fetch(endpoint, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(request),
        credentials: "omit",
        referrerPolicy: "no-referrer",
        redirect: "error",
        signal: AbortSignal.timeout(12000),
      });
      if (response.status === 429) {
        setStatus("limited");
        return;
      }
      if (!response.ok || (await response.json()).accepted !== true) throw new Error();
      setEmail("");
      setConsent(false);
      setStatus("sent");
    } catch {
      setStatus("failed");
    }
  }

  if (status === "sent") return (
    <section role="status">
      <h1>출시 알림을 신청했어요</h1>
      <p>Android에서 단짠을 만날 수 있게 되면<br />이메일로 알려드릴게요.</p>
    </section>
  );

  return (
    <>
      <h1>갤럭시에서도 곧 만나요!</h1>
      <p>지금은 아이폰에서 먼저 만날 수 있어요.<br />Android 출시 소식을 이메일로 보내드릴게요.</p>
      <form className={styles.form} onSubmit={submit}>
        <input aria-label="이메일 주소" type="email" autoComplete="email" placeholder="이메일 주소"
          required maxLength={254} disabled={sending} value={email}
          onChange={(e) => { setEmail(e.target.value); setStatus("idle"); }} />
        <label>
          <input type="checkbox" required checked={consent} disabled={sending}
            onChange={(e) => setConsent(e.target.checked)} />
          출시 알림을 위한 개인정보 수집·이용 동의
        </label>
        <details>
          <summary>수집 항목과 보관 기간</summary>
          Android 출시 안내 1회 발송을 위해 이메일 주소를 수집해요.
          발송하거나 동의를 철회하면 삭제하며, 신청일부터 최대 180일간 보관해요.
          동의하지 않아도 되지만 알림 신청은 할 수 없어요.
          철회 요청은 <a href={"mailto:" + contact}>{contact}</a>로 보내 주세요.
        </details>
        <button className={styles.primary} type="submit" disabled={!request || sending}>
          {sending ? "신청 중…" : endpoint ? "Android 출시 알림 받기" : "메일로 출시 알림 신청하기"}
        </button>
        <div className={styles.note} role="status">
          {status === "limited" ? "신청이 몰리고 있어요. 1분 뒤에 다시 시도해 주세요."
            : status === "failed" ? "신청하지 못했어요. 잠시 후 다시 시도해 주세요."
            : status === "mail" ? "메일 앱에서 전송해야 신청돼요. 열리지 않으면 " + contact + "로 문의해 주세요."
            : endpoint ? "출시 안내에만 사용해요." : "메일 앱에서 전송하면 신청이 완료돼요."}
        </div>
      </form>
    </>
  );
}
