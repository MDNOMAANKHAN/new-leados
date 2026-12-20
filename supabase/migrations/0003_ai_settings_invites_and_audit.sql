-- Operational features and integrity hooks.
alter table public.leads add column stage_id uuid;

alter table public.pipeline_stages
  add constraint pipeline_stages_org_id_id_uq unique (organization_id,id);

alter table public.leads
  add constraint leads_stage_same_org_fk
  foreign key (organization_id,stage_id)
  references public.pipeline_stages(organization_id,id)
  on delete set null (stage_id);

create or replace function private.set_default_lead_stage()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.stage_id is null then
    select ps.id into new.stage_id
    from public.pipeline_stages ps
    join public.pipelines p on p.id=ps.pipeline_id
      and p.organization_id=ps.organization_id
    where ps.organization_id=new.organization_id
      and p.is_default=true
    order by ps.position
    limit 1;
  end if;
  return new;
end;
$$;
revoke all on function private.set_default_lead_stage() from public;
create trigger leads_default_stage
before insert on public.leads
for each row execute function private.set_default_lead_stage();

-- Organization-level AI settings. Provider secrets are deliberately not stored here.
create table public.ai_settings (
  organization_id uuid primary key references public.organizations(id) on delete cascade,
  enabled boolean not null default true,
  provider text not null default 'google',
  model text not null default 'gemini-2.5-flash',
  system_prompt text,
  temperature numeric(3,2) not null default 0.40 check (temperature between 0 and 1),
  monthly_message_limit integer not null default 100,
  updated_at timestamptz not null default now()
);
alter table public.ai_settings enable row level security;
create policy ai_settings_select_admin on public.ai_settings
for select to authenticated
using ((select private.has_org_role(organization_id,array['owner','admin']::public.member_role[])));
grant select on public.ai_settings to authenticated;

-- Invitations store only a hash of the one-time invitation token.
create table public.invitations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  email text not null,
  role public.member_role not null default 'agent' check (role <> 'owner'),
  token_hash text not null unique,
  invited_by uuid not null references auth.users(id),
  expires_at timestamptz not null,
  accepted_at timestamptz,
  created_at timestamptz not null default now()
);
create index invitations_org_email_idx on public.invitations(organization_id,email);
alter table public.invitations enable row level security;
create policy invitations_select_admin on public.invitations
for select to authenticated
using ((select private.has_org_role(organization_id,array['owner','admin']::public.member_role[])));
grant select on public.invitations to authenticated;

-- Webhook event IDs provide idempotency for payment-provider callbacks.
create table public.billing_webhook_events (
  id uuid primary key default gen_random_uuid(),
  provider text not null,
  provider_event_id text not null,
  event_type text not null,
  processed_at timestamptz,
  processing_error text,
  received_at timestamptz not null default now(),
  unique(provider,provider_event_id)
);
alter table public.billing_webhook_events enable row level security;
-- No anon/authenticated grants or policies: only trusted server-side processing.

-- Automatically maintain updated_at on mutable records.
create or replace function private.touch_updated_at()
returns trigger language plpgsql set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;
revoke all on function private.touch_updated_at() from public;

do $$
declare t text;
begin
  foreach t in array array['profiles','organizations','contacts','leads','widget_configs','subscriptions','ai_settings'] loop
    execute format('create trigger %I before update on public.%I for each row execute function private.touch_updated_at()',t||'_touch_updated_at',t);
  end loop;
end $$;

-- Database-generated audit trail for lead creation and status changes.
create or replace function private.log_lead_change()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare action_name text;
begin
  if tg_op = 'INSERT' then
    action_name := 'lead.created';
  elsif old.status is distinct from new.status then
    action_name := 'lead.status_changed';
  else
    action_name := 'lead.updated';
  end if;

  insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id,metadata)
  values(
    new.organization_id,
    (select auth.uid()),
    action_name,
    'lead',
    new.id,
    jsonb_build_object('status',new.status)
  );
  return new;
end;
$$;
revoke all on function private.log_lead_change() from public;
create trigger leads_audit_trail
after insert or update on public.leads
for each row execute function private.log_lead_change();
