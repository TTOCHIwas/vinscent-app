export function inviteCode(hash: string) {
  return hash.length === 7 && /^#[A-HJ-NP-Z2-9]{6}$/i.test(hash)
    ? hash.slice(1).toUpperCase() : null;
}

export function deviceFor(userAgent: string) {
  if (/Android/i.test(userAgent)) return "android";
  if (/iPhone|iPad|iPod/i.test(userAgent)) return "ios";
  return "other";
}

export function waitlistRequest(email: string, consent: boolean) {
  const address = email.trim();
  if (!consent || address.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(address)) {
    return null;
  }
  return { email: address, consent: true, version: "android-v1" };
}
