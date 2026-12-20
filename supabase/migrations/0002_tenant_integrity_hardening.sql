-- Tenant integrity and notification visibility hardening.
-- This migration is additive and intended for a fresh New LeadOS database.

-- Composite unique keys allow foreign keys to prove tenant ownership.
alter table public.contacts add constraint contacts_org_id_id_uq unique (organization_id,id);
alter table public.leads add constraint leads_org_id_id_uq unique (organization_id,id);
alter table public.pipelines add constraint pipelines_org_id_id_uq unique (organization_id,id);
alter table public.widget_configs add constraint widget_configs_org_id_id_uq unique (organization_id,id);
alter table public.conversations add constraint conversations_org_id_id_uq unique (organization_id,id);
alter table public.seo_audits add constraint seo_audits_org_id_id_uq unique (organization_id,id);

-- Prevent cross-organization references even if a client submits foreign IDs.
alter table public.leads
  add constraint leads_contact_same_org_fk
  foreign key (organization_id,contact_id)
  references public.contacts(organization_id,id)
  on delete set null (contact_id);

alter table public.pipeline_stages
  add constraint stages_pipeline_same_org_fk
  foreign key (organization_id,pipeline_id)
  references public.pipelines(organization_id,id)
  on delete cascade;

alter table public.activities
  add constraint activities_lead_same_org_fk
  foreign key (organization_id,lead_id)
  references public.leads(organization_id,id)
  on delete set null (lead_id),
  add constraint activities_contact_same_org_fk
  foreign key (organization_id,contact_id)
  references public.contacts(organization_id,id)
  on delete set null (contact_id);

alter table public.conversations
  add constraint conversations_widget_same_org_fk
  foreign key (organization_id,widget_id)
  references public.widget_configs(organization_id,id)
  on delete set null (widget_id),
  add constraint conversations_lead_same_org_fk
  foreign key (organization_id,lead_id)
  references public.leads(organization_id,id)
  on delete set null (lead_id);

alter table public.messages
  add constraint messages_conversation_same_org_fk
  foreign key (organization_id,conversation_id)
  references public.conversations(organization_id,id)
  on delete cascade;

alter table public.analytics_events
  add constraint analytics_lead_same_org_fk
  foreign key (organization_id,lead_id)
  references public.leads(organization_id,id)
  on delete set null (lead_id);

alter table public.seo_issues
  add constraint seo_issue_audit_same_org_fk
  foreign key (organization_id,audit_id)
  references public.seo_audits(organization_id,id)
  on delete cascade;

-- Notifications are user-specific unless user_id is null (workspace-wide).
drop policy if exists notifications_select_member on public.notifications;
drop policy if exists notifications_insert_manager on public.notifications;
drop policy if exists notifications_update_manager on public.notifications;
drop policy if exists notifications_delete_admin on public.notifications;

create policy notifications_select_recipient
on public.notifications for select to authenticated
using (
  (select private.is_org_member(organization_id))
  and (user_id is null or user_id = (select auth.uid()))
);

create policy notifications_insert_manager
on public.notifications for insert to authenticated
with check (
  (select private.has_org_role(organization_id,array['owner','admin','manager']::public.member_role[]))
);

create policy notifications_update_recipient
on public.notifications for update to authenticated
using (
  user_id = (select auth.uid())
  and (select private.is_org_member(organization_id))
)
with check (
  user_id = (select auth.uid())
  and (select private.is_org_member(organization_id))
);

create policy notifications_delete_admin
on public.notifications for delete to authenticated
using (
  (select private.has_org_role(organization_id,array['owner','admin']::public.member_role[]))
);

-- Plan catalogue is intentionally public; it contains no customer or billing data.
drop policy if exists plans_select_active on public.plans;
create policy plans_select_active
on public.plans for select to anon, authenticated
using (active = true);
grant select on public.plans to anon;

-- created_by is immutable after workspace creation.
create or replace function private.prevent_org_creator_change()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if new.created_by is distinct from old.created_by then
    raise exception 'Organization creator cannot be changed';
  end if;
  return new;
end;
$$;
revoke all on function private.prevent_org_creator_change() from public;
create trigger organizations_creator_immutable
before update on public.organizations
for each row execute function private.prevent_org_creator_change();

-- Create the default pipeline and stages inside the same transaction.
create or replace function public.create_organization(org_name text, org_slug text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  new_id uuid;
  new_pipeline_id uuid;
  caller uuid;
  clean_slug text;
begin
  caller := (select auth.uid());
  clean_slug := lower(trim(coalesce(org_slug,'')));

  if caller is null then
    raise exception 'Authentication required' using errcode='42501';
  end if;

  if char_length(trim(coalesce(org_name,''))) < 2 or char_length(trim(org_name)) > 120 then
    raise exception 'Organization name must be between 2 and 120 characters' using errcode='22023';
  end if;

  if clean_slug !~ '^[a-z0-9][a-z0-9-]{1,58}[a-z0-9]$' then
    raise exception 'Invalid organization slug' using errcode='22023';
  end if;

  insert into public.organizations(name,slug,created_by)
  values(trim(org_name),clean_slug,caller)
  returning id into new_id;

  insert into public.memberships(organization_id,user_id,role)
  values(new_id,caller,'owner');

  insert into public.pipelines(organization_id,name,is_default)
  values(new_id,'Default pipeline',true)
  returning id into new_pipeline_id;

  insert into public.pipeline_stages(organization_id,pipeline_id,name,position,probability)
  values
    (new_id,new_pipeline_id,'New',0,10),
    (new_id,new_pipeline_id,'Contacted',1,20),
    (new_id,new_pipeline_id,'Qualified',2,40),
    (new_id,new_pipeline_id,'Proposal',3,70),
    (new_id,new_pipeline_id,'Won',4,100);

  return new_id;
end;
$$;

revoke all on function public.create_organization(text,text) from public, anon;
grant execute on function public.create_organization(text,text) to authenticated;
