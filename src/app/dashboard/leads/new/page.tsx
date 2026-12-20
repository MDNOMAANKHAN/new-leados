import Link from "next/link";
import { redirect } from "next/navigation";
import { createLead } from "@/app/actions/leads";
import { createClient } from "@/lib/supabase/server";

export default async function NewLeadPage({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: claims, error } = await supabase.auth.getClaims();
  if (error || !claims?.claims?.sub) redirect("/login");

  const { data: memberships } = await supabase
    .from("memberships")
    .select("organization_id,role")
    .eq("user_id", String(claims.claims.sub));

  const allowed = (memberships ?? []).filter((m) => ["owner","admin","manager"].includes(m.role));
  if (!allowed.length) redirect("/dashboard?error=no-workspace-permission");

  const ids = allowed.map((m) => m.organization_id);
  const { data: orgs } = await supabase.from("organizations").select("id,name").in("id",ids);

  return (
    <main className="min-h-screen bg-zinc-50 px-6 py-10">
      <section className="mx-auto max-w-xl rounded-2xl border border-zinc-200 bg-white p-7">
        <Link href="/dashboard/leads" className="text-sm text-zinc-500 hover:text-zinc-950">← Back to leads</Link>
        <h1 className="mt-6 text-2xl font-semibold">Add a lead</h1>
        <p className="mt-2 text-sm text-zinc-600">Record a new customer enquiry.</p>
        {params.error && <p role="alert" className="mt-4 rounded-lg bg-red-50 p-3 text-sm text-red-700">Please check the details and try again.</p>}
        <form action={createLead} className="mt-7 space-y-4">
          <label className="block text-sm font-medium">Workspace<select name="organizationId" required className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5">{orgs?.map((org) => <option key={org.id} value={org.id}>{org.name}</option>)}</select></label>
          <label className="block text-sm font-medium">Lead / customer name<input name="title" required minLength={2} maxLength={160} className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5" placeholder="Aarav Sharma — website enquiry" /></label>
          <label className="block text-sm font-medium">Email<input name="email" type="email" className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5" /></label>
          <label className="block text-sm font-medium">Phone<input name="phone" type="tel" maxLength={30} className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5" /></label>
          <label className="block text-sm font-medium">Source<select name="source" className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5"><option value="manual">Manual</option><option value="website">Website</option><option value="referral">Referral</option><option value="social">Social media</option><option value="campaign">Campaign</option></select></label>
          <label className="block text-sm font-medium">Notes<textarea name="description" rows={4} maxLength={4000} className="mt-1 w-full rounded-lg border border-zinc-300 px-3 py-2.5" /></label>
          <button className="w-full rounded-lg bg-cyan-800 px-5 py-3 text-sm font-semibold text-white hover:bg-cyan-900">Save lead</button>
        </form>
      </section>
    </main>
  );
}
