"use server";

import { z } from "zod";
import { redirect } from "next/navigation";
import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";

const leadSchema = z.object({
  organizationId: z.string().uuid(),
  title: z.string().trim().min(2).max(160),
  email: z.string().trim().email().max(254).optional().or(z.literal("")),
  phone: z.string().trim().max(30).optional(),
  source: z.enum(["manual", "website", "referral", "social", "campaign"]).default("manual"),
  description: z.string().trim().max(4000).optional(),
});

export async function createLead(formData: FormData) {
  const parsed = leadSchema.safeParse({
    organizationId: formData.get("organizationId"),
    title: formData.get("title"),
    email: formData.get("email") || "",
    phone: formData.get("phone") || "",
    source: formData.get("source") || "manual",
    description: formData.get("description") || "",
  });

  if (!parsed.success) redirect("/dashboard/leads/new?error=invalid");

  const supabase = await createClient();
  const { data: claims, error: authError } = await supabase.auth.getClaims();
  const userId = claims?.claims?.sub;
  if (authError || !userId) redirect("/login");

  const { data: membership } = await supabase
    .from("memberships")
    .select("role")
    .eq("organization_id", parsed.data.organizationId)
    .eq("user_id", String(userId))
    .maybeSingle();

  if (!membership || !["owner", "admin", "manager"].includes(membership.role)) {
    redirect("/dashboard?error=not-authorized");
  }

  const { data: lead, error } = await supabase
    .from("leads")
    .insert({
      organization_id: parsed.data.organizationId,
      title: parsed.data.title,
      source: parsed.data.source,
      description: parsed.data.description || null,
      created_by: String(userId),
    })
    .select("id")
    .single();

  if (error || !lead) redirect("/dashboard/leads/new?error=save-failed");

  if (parsed.data.email || parsed.data.phone) {
    const [firstName, ...rest] = parsed.data.title.split(" ");
    const { data: contact } = await supabase
      .from("contacts")
      .insert({
        organization_id: parsed.data.organizationId,
        first_name: firstName || "New",
        last_name: rest.join(" ") || null,
        email: parsed.data.email || null,
        phone: parsed.data.phone || null,
        created_by: String(userId),
      })
      .select("id")
      .maybeSingle();

    if (contact?.id) {
      await supabase.from("leads").update({ contact_id: contact.id }).eq("id", lead.id);
    }
  }

  await supabase.from("audit_logs").insert({
    organization_id: parsed.data.organizationId,
    actor_id: String(userId),
    action: "lead.created",
    entity_type: "lead",
    entity_id: lead.id,
  });

  revalidatePath("/dashboard/leads");
  redirect("/dashboard/leads?created=1");
}
