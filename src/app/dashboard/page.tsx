import Link from "next/link";
import { redirect } from "next/navigation";
import { signOut } from "@/app/actions/auth";
import { createWorkspace } from "@/app/actions/workspace";
import { createClient } from "@/lib/supabase/server";

export default async function DashboardPage({ searchParams }: { searchParams: Promise<{ error?: string; created?: string }> }) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: claims, error: authError } = await supabase.auth.getClaims();
  if (authError || !claims?.claims?.sub) redirect("/login");

  const userId = String(claims.claims.sub);
  const { data: memberships } = await supabase
    .from("memberships")
    .select("organization_id, role")
    .eq("user_id", userId);

  const orgIds = (memberships ?? []).map((m) => m.organization_id);
  const { data: organizations } = orgIds.length
    ? await supabase.from("organizations").select("id,name,slug").in("id", orgIds)
    : { data: [] };

  const activeOrg = organizations?.[0];
  const { count: leadCount } = activeOrg
    ? await supabase.from("leads").select("*", { count: "exact", head: true }).eq("organization_id", activeOrg.id)
    : { count: 0 };

  return (
    <main className="min-h-screen bg-zinc-50">
      <header className="border-b border-zinc-200 bg-white">
        <div className="mx-auto flex max-w-6xl items-center justify-between px-6 py-4">
          <Link href="/" className="font-semibold tracking-tight">New LeadOS<span className="text-cyan-700">.</span></Link>
          <form action={signOut}><button className="text-sm text-zinc-600 hover:text-zinc-950">Sign out</button></form>
        </div>
      </header>
      <div className="mx-auto max-w-6xl px-6 py-10">
        <p className="text-xs font-semibold tracking-[0.18em] text-cyan-800">WORKSPACE OVERVIEW</p>
        <h1 className="mt-3 text-3xl font-semibold tracking-tight">Good to see you again.</h1>
        <p className="mt-2 text-sm text-zinc-600">Your customer relationships, in one place.</p>

        {params.error && <p role="alert" className="mt-5 rounded-lg bg-red-50 p-3 text-sm text-red-700">We couldn't complete that action. Check the workspace name and slug, then try again.</p>}
        {params.created && <p role="status" className="mt-5 rounded-lg bg-emerald-50 p-3 text-sm text-emerald-800">Workspace created successfully.</p>}

        {activeOrg ? (
          <>
            <section className="mt-8 rounded-2xl border border-zinc-200 bg-white p-6">
              <p className="text-sm text-zinc-500">Current workspace</p>
              <h2 className="mt-1 text-xl font-semibold">{activeOrg.name}</h2>
              <p className="mt-1 text-sm text-zinc-500">{activeOrg.slug}</p>
              <div className="mt-7 grid gap-4 sm:grid-cols-3">
                <div className="rounded-xl bg-zinc-50 p-4"><p className="text-sm text-zinc-500">Total leads</p><p className="mt-2 text-3xl font-semibold">{leadCount ?? 0}</p></div>
                <div className="rounded-xl bg-zinc-50 p-4"><p className="text-sm text-zinc-500">Your role</p><p className="mt-2 text-xl font-semibold">{memberships?.find(m => m.organization_id === activeOrg.id)?.role ?? "member"}</p></div>
                <div className="rounded-xl bg-zinc-50 p-4"><p className="text-sm text-zinc-500">Workspace status</p><p className="mt-2 text-xl font-semibold">Active</p></div>
              </div>
            </section>
            <section className="mt-6 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
              {["Leads","Contacts","Pipeline","Inbox","Analytics","SEO visibility"].map((item) => <div key={item} className="rounded-xl border border-zinc-200 bg-white p-5"><h3 className="font-medium">{item}</h3><p className="mt-2 text-sm text-zinc-500">Module foundation — coming in the next build phase.</p></div>)}
            </section>
          </>
        ) : (
          <section className="mt-8 max-w-xl rounded-2xl border border-zinc-200 bg-white p-6">
            <h2 className="text-lg font-semibold">Create your first workspace</h2>
            <p className="mt-2 text-sm text-zinc-600">A workspace keeps each business's contacts, leads and team members separate.</p>
            <form action={createWorkspace} className="mt-6 space-y-4">
              <label className="block text-sm font-medium">Business name<input required minLength={2} name="name" placeholder="Acme Studio" className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5" /></label>
              <label className="block text-sm font-medium">Workspace URL name<input required minLength={3} name="slug" placeholder="acme-studio" pattern="[A-Za-z0-9-]+" className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5" /><span className="mt-1 block text-xs text-zinc-500">Lowercase letters, numbers and hyphens.</span></label>
              <button className="rounded-lg bg-cyan-800 px-5 py-3 text-sm font-semibold text-white hover:bg-cyan-900">Create workspace</button>
            </form>
          </section>
        )}
      </div>
    </main>
  );
}
