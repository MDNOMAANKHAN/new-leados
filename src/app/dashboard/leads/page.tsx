import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export default async function LeadsPage({ searchParams }: { searchParams: Promise<{ created?: string }> }) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: claims, error } = await supabase.auth.getClaims();
  if (error || !claims?.claims?.sub) redirect("/login");

  const { data: memberships } = await supabase
    .from("memberships")
    .select("organization_id")
    .eq("user_id", String(claims.claims.sub));

  const orgIds = (memberships ?? []).map((item) => item.organization_id);
  const { data: leads } = orgIds.length
    ? await supabase.from("leads")
        .select("id,title,status,source,value_amount,currency,created_at,organization_id")
        .in("organization_id", orgIds)
        .order("created_at", { ascending: false })
        .limit(100)
    : { data: [] };

  return (
    <main className="min-h-screen bg-zinc-50">
      <header className="border-b border-zinc-200 bg-white">
        <div className="mx-auto flex max-w-6xl items-center justify-between px-6 py-4">
          <Link href="/dashboard" className="font-semibold">New LeadOS / Dashboard</Link>
          <Link href="/dashboard/leads/new" className="rounded-lg bg-cyan-800 px-4 py-2 text-sm font-semibold text-white">Add lead</Link>
        </div>
      </header>
      <section className="mx-auto max-w-6xl px-6 py-10">
        <h1 className="text-3xl font-semibold tracking-tight">Leads</h1>
        <p className="mt-2 text-sm text-zinc-600">Track enquiries and move opportunities through your sales process.</p>
        {params.created && <p role="status" className="mt-4 rounded-lg bg-emerald-50 p-3 text-sm text-emerald-800">Lead created.</p>}
        <div className="mt-8 overflow-hidden rounded-xl border border-zinc-200 bg-white">
          <div className="grid grid-cols-[minmax(0,2fr)_1fr_1fr_1fr] gap-3 border-b border-zinc-200 px-5 py-3 text-xs font-semibold uppercase tracking-wide text-zinc-500">
            <span>Lead</span><span>Status</span><span>Source</span><span>Value</span>
          </div>
          {leads?.length ? leads.map((lead) => (
            <div key={lead.id} className="grid grid-cols-[minmax(0,2fr)_1fr_1fr_1fr] items-center gap-3 border-b border-zinc-100 px-5 py-4 text-sm last:border-0">
              <span className="truncate font-medium">{lead.title}</span>
              <span className="capitalize text-zinc-600">{lead.status}</span>
              <span className="capitalize text-zinc-600">{lead.source}</span>
              <span className="text-zinc-600">{lead.value_amount == null ? "—" : new Intl.NumberFormat("en-IN",{style:"currency",currency:lead.currency}).format(Number(lead.value_amount))}</span>
            </div>
          )) : <div className="px-5 py-14 text-center"><p className="font-medium">No leads yet</p><p className="mt-2 text-sm text-zinc-500">Add your first enquiry to start tracking your pipeline.</p></div>}
        </div>
      </section>
    </main>
  );
}
