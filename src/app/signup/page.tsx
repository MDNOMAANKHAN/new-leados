import Link from "next/link";
import { signUp } from "@/app/actions/auth";

export default async function SignupPage({ searchParams }: { searchParams: Promise<{ error?: string; success?: string }> }) {
  const { error, success } = await searchParams;
  return (
    <main className="flex min-h-screen items-center justify-center px-6 py-12">
      <section className="w-full max-w-md rounded-2xl border border-zinc-200 bg-white p-8 shadow-sm">
        <Link href="/" className="text-sm font-semibold">← New LeadOS</Link>
        <h1 className="mt-8 text-2xl font-semibold tracking-tight">Create your account</h1>
        <p className="mt-2 text-sm text-zinc-600">Start with a secure workspace for your business.</p>
        {error && <p role="alert" className="mt-4 rounded-lg bg-red-50 p-3 text-sm text-red-700">Please check your details. Passwords must be at least 10 characters.</p>}
        {success && <p role="status" className="mt-4 rounded-lg bg-emerald-50 p-3 text-sm text-emerald-800">Check your email to confirm your account.</p>}
        <form action={signUp} className="mt-7 space-y-4">
          <label className="block text-sm font-medium">Full name<input required minLength={2} name="fullName" autoComplete="name" className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5 outline-none focus:border-cyan-700" /></label>
          <label className="block text-sm font-medium">Email<input required name="email" type="email" autoComplete="email" className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5 outline-none focus:border-cyan-700" /></label>
          <label className="block text-sm font-medium">Password<input required minLength={10} name="password" type="password" autoComplete="new-password" className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5 outline-none focus:border-cyan-700" /><span className="mt-1 block text-xs text-zinc-500">Use at least 10 characters.</span></label>
          <button className="w-full rounded-lg bg-cyan-800 px-4 py-3 text-sm font-semibold text-white hover:bg-cyan-900">Create account</button>
        </form>
        <p className="mt-6 text-sm text-zinc-600">Already registered? <Link href="/login" className="font-semibold text-cyan-800">Sign in</Link></p>
      </section>
    </main>
  );
}
