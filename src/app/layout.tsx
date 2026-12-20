import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: {
    default: "New LeadOS — Customer relationships, organized",
    template: "%s | New LeadOS",
  },
  description: "Manage leads, conversations and customer follow-ups in one focused workspace.",
  applicationName: "New LeadOS",
  robots: { index: true, follow: true },
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
