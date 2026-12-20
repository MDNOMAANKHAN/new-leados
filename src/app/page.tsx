import Link from "next/link";

export default function HomePage() {
  return (
    <main className="min-h-screen bg-white text-zinc-950">
      <header className="mx-auto flex max-w-6xl items-center justify-between px-6 py-6">
        <Link href="/" className="text-lg font-semibold tracking-tight">New LeadOS<span className="text-cyan-700">.</span></Link>
        <nav className="flex items-center gap-5 text-sm text-zinc-600">
          <Link href="/login" className="hover:text-zinc-950">Sign in</Link>
          <Link href="/signup" className="rounded-full bg-zinc-950 px-4 py-2 font-medium text-white hover:bg-zinc-800">Get started</Link>
        </nav>
      </header>
      <section className="mx-auto max-w-6xl px-6 pb-28 pt-24">
        <p className="text-xs font-semibold tracking-[0.2em] text-cyan-800">CUSTOMER CONVERSATIONS, ORGANIZED</p>
        <h1 className="mt-6 max-w-4xl text-5xl font-semibold leading-[1.05] tracking-tight sm:text-7xl">Turn every enquiry into a better customer relationship.</h1>
        <p className="mt-7 max-w-2xl text-lg leading-8 text-zinc-600">New LeadOS brings leads, conversations and follow-ups into one focused workspace for growing businesses.</p>
        <div className="mt-9 flex flex-wrap gap-3">
          <Link href="/signup" className="rounded-full bg-cyan-800 px-6 py-3 text-sm font-semibold text-white hover:bg-cyan-900">Create a workspace</Link>
          <Link href="/login" className="rounded-full border border-zinc-300 px-6 py-3 text-sm font-semibold hover:bg-zinc-50">Sign in</Link>
        </div>
        <div className="mt-20 grid gap-4 border-t border-zinc-200 pt-8 sm:grid-cols-3">
          {[
            ["Capture", "Bring website enquiries into one shared inbox."],
            ["Convert", "Track every opportunity from new to won."],
            ["Understand", "See customer activity and business performance."],
          ].map(([title, body]) => <div key={title}><h2 className="font-semibold">{title}</h2><p className="mt-2 text-sm leading-6 text-zinc-600">{body}</p></div>)}
        </div>
      </section>
    </main>
  );
}
