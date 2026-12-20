import Link from "next/link";
import { signIn } from "@/app/actions/auth";

export default async function LoginPage({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  const { error } = await searchParams;
  return (
    <main className="flex min-h-screen items-center justify-center px-6 py-12">
      <section className="w-full max-w-md rounded-2xl border border-zinc-200 bg-white p-8 shadow-sm">
        <Link href="/" className="text-sm font-semibold">← New LeadOS</Link>
        <h1 className="mt-8 text-2xl font-semibold tracking-tight">Welcome back</h1>
        <p className="mt-2 text-sm text-zinc-600">Sign in to your business workspace.</p>
        {error && <p role="alert" className="mt-4 rounded-lg bg-red-50 p-3 text-sm text-red-700">Sign-in failed. Check your details and try again.</p>}
        <form action={signIn} className="mt-7 space-y-4">
          <label className="block text-sm font-medium">Email<input required name="email" type="email" autoComplete="email" className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5 outline-none focus:border-cyan-700" /></label>
          <label className="block text-sm font-medium">Password<input required name="password" type="password" autoComplete="current-password" className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5 outline-none focus:border-cyan-700" /></label>
          <button className="w-full rounded-lg bg-zinc-950 px-4 py-3 text-sm font-semibold text-white hover:bg-zinc-800">Sign in</button>
        </form>
        <p className="mt-6 text-sm text-zinc-600">New to LeadOS? <Link href="/signup" className="font-semibold text-cyan-800">Create an account</Link></p>
      </section>
    </main>
  );
}
