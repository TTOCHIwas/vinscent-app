import type { Metadata } from "next";
import Invite from "./invite";

const title = "단짠에서 초대장이 도착했어요";
const description = "그릴수록 우리답게, 나눌수록 가깝게";

export const metadata: Metadata = {
  title: { absolute: title },
  description,
  robots: { index: false, follow: false },
  referrer: "no-referrer",
  openGraph: {
    title,
    description,
    siteName: "단짠",
    type: "website",
    locale: "ko_KR",
    images: [{
      url: "https://danjjan-policy.pages.dev/invite-preview.png",
      width: 1200, height: 630, alt: "단짠",
    }],
  },
};

export default function InvitePage() {
  return <Invite />;
}
