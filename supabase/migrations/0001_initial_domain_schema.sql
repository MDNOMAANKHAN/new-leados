-- New LeadOS complete initial domain schema.
-- Apply only to a dedicated New LeadOS Supabase project.
create extension if not exists pgcrypto;
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create type public.member_role as enum ('owner','admin','manager','agent');
create type public.lead_status as enum ('new','contacted','qualified','proposal','won','lost');
create type public.activity_type as enum ('call','email','meeting','note','task','whatsapp');
create type public.subscription_status as enum ('trialing','active','past_due','cancelled','incomplete','expired');
create type public.payment_status as enum ('created','authorized','captured','failed','refunded');
create type public.conversation_status as enum ('open','resolved','closed');
create type public.seo_audit_status as enum ('queued','running','completed','failed');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  avatar_url text,
  timezone text not null default 'Asia/Kolkata',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 2 and 120),
  slug text not null unique check (slug ~ '^[a-z0-9][a-z0-9-]{1,58}[a-z0-9]$'),
  website_url text,
  industry text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.memberships (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.member_role not null default 'agent',
  created_at timestamptz not null default now(),
  unique (organization_id,user_id)
);
create index memberships_user_idx on public.memberships(user_id);
create index memberships_org_idx on public.memberships(organization_id);

create table public.contacts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  first_name text not null,
  last_name text,
  email text,
  phone text,
  company text,
  job_title text,
  website_url text,
  notes text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,email)
);

create table public.leads (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  contact_id uuid references public.contacts(id) on delete set null,
  title text not null,
  source text not null default 'manual',
  status public.lead_status not null default 'new',
  value_amount numeric(12,2) check (value_amount is null or value_amount >= 0),
  currency char(3) not null default 'INR',
  assigned_to uuid references auth.users(id) on delete set null,
  description text,
  tags text[] not null default '{}',
  next_follow_up_at timestamptz,
  won_at timestamptz,
  lost_reason text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index leads_org_status_idx on public.leads(organization_id,status);
create index leads_org_created_idx on public.leads(organization_id,created_at desc);
create index leads_assigned_idx on public.leads(assigned_to);

create table public.pipelines (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null,
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.pipeline_stages (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  pipeline_id uuid not null references public.pipelines(id) on delete cascade,
  name text not null,
  position integer not null default 0,
  probability numeric(5,2) not null default 0 check (probability between 0 and 100),
  created_at timestamptz not null default now(),
  unique(pipeline_id,position)
);

create table public.activities (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  lead_id uuid references public.leads(id) on delete cascade,
  contact_id uuid references public.contacts(id) on delete set null,
  type public.activity_type not null,
  title text not null,
  description text,
  due_at timestamptz,
  completed_at timestamptz,
  assigned_to uuid references auth.users(id) on delete set null,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create index activities_org_due_idx on public.activities(organization_id,due_at);

create table public.widget_configs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  public_key text not null unique default encode(gen_random_bytes(24),'hex'),
  name text not null default 'Website assistant',
  allowed_origins text[] not null default '{}',
  welcome_message text not null default 'Hi! How can we help you today?',
  primary_color text not null default '#0891b2',
  enabled boolean not null default true,
  settings jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  widget_id uuid references public.widget_configs(id) on delete set null,
  lead_id uuid references public.leads(id) on delete set null,
  visitor_id text,
  visitor_name text,
  visitor_email text,
  visitor_phone text,
  status public.conversation_status not null default 'open',
  channel text not null default 'website',
  assigned_to uuid references auth.users(id) on delete set null,
  summary text,
  started_at timestamptz not null default now(),
  last_message_at timestamptz not null default now()
);
create index conversations_org_recent_idx on public.conversations(organization_id,last_message_at desc);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_type text not null check (sender_type in ('visitor','assistant','agent','system')),
  content text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index messages_conversation_idx on public.messages(conversation_id,created_at);

create table public.plans (
  id text primary key,
  name text not null,
  price_monthly_paise bigint not null default 0 check (price_monthly_paise >= 0),
  lead_limit integer not null,
  ai_message_limit integer not null,
  team_member_limit integer not null,
  features jsonb not null default '{}'::jsonb,
  active boolean not null default true
);
insert into public.plans(id,name,price_monthly_paise,lead_limit,ai_message_limit,team_member_limit,features)
values
 ('starter','Starter',49900,100,100,1,'{"crm":true,"analytics":"basic"}'),
 ('growth','Growth',149900,1000,1500,5,'{"crm":true,"ai":true,"widget":true,"analytics":"advanced"}'),
 ('business','Business',299900,10000,10000,20,'{"crm":true,"ai":true,"widget":true,"seo_audit":true,"analytics":"advanced"}')
on conflict (id) do nothing;

create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null unique references public.organizations(id) on delete cascade,
  plan_id text not null references public.plans(id),
  status public.subscription_status not null default 'incomplete',
  provider text not null default 'razorpay',
  provider_customer_id text,
  provider_subscription_id text unique,
  current_period_start timestamptz,
  current_period_end timestamptz,
  trial_ends_at timestamptz,
  cancel_at_period_end boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  subscription_id uuid references public.subscriptions(id) on delete set null,
  provider text not null default 'razorpay',
  provider_order_id text unique,
  provider_payment_id text unique,
  amount_paise bigint not null check (amount_paise >= 0),
  currency char(3) not null default 'INR',
  status public.payment_status not null default 'created',
  failure_code text,
  paid_at timestamptz,
  raw_event jsonb,
  created_at timestamptz not null default now()
);

create table public.usage_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  event_type text not null,
  quantity integer not null default 1 check (quantity > 0),
  model text,
  estimated_cost_microusd bigint,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index usage_org_type_date_idx on public.usage_events(organization_id,event_type,created_at desc);

create table public.analytics_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  event_name text not null,
  source text,
  lead_id uuid references public.leads(id) on delete set null,
  session_id text,
  properties jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now()
);
create index analytics_org_date_idx on public.analytics_events(organization_id,occurred_at desc);

create table public.seo_audits (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  website_url text not null,
  status public.seo_audit_status not null default 'queued',
  overall_score numeric(5,2),
  technical_score numeric(5,2),
  content_score numeric(5,2),
  structured_data_score numeric(5,2),
  aeo_score numeric(5,2),
  geo_score numeric(5,2),
  summary jsonb not null default '{}'::jsonb,
  started_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz not null default now()
);
create table public.seo_issues (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  audit_id uuid not null references public.seo_audits(id) on delete cascade,
  category text not null,
  severity text not null check (severity in ('critical','high','medium','low','info')),
  title text not null,
  description text,
  page_url text,
  recommendation text,
  resolved_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid references auth.users(id) on delete cascade,
  title text not null,
  body text,
  kind text not null default 'info',
  read_at timestamptz,
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index notifications_user_unread_idx on public.notifications(user_id,created_at desc) where read_at is null;

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index audit_org_date_idx on public.audit_logs(organization_id,created_at desc);

create table public.platform_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

-- Internal authorization helpers. SECURITY DEFINER is used only for
-- membership lookups; functions are isolated in the non-exposed private schema.
create or replace function private.is_org_member(target_org uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
 select exists(select 1 from public.memberships m
   where m.organization_id=target_org and m.user_id=(select auth.uid()));
$$;

create or replace function private.has_org_role(target_org uuid, allowed public.member_role[])
returns boolean language sql stable security definer set search_path = ''
as $$
 select exists(select 1 from public.memberships m
   where m.organization_id=target_org and m.user_id=(select auth.uid())
   and m.role = any(allowed));
$$;

create or replace function private.is_platform_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
 select exists(select 1 from public.platform_admins p
   where p.user_id=(select auth.uid()));
$$;

revoke all on function private.is_org_member(uuid) from public;
revoke all on function private.has_org_role(uuid,public.member_role[]) from public;
revoke all on function private.is_platform_admin() from public;
grant execute on function private.is_org_member(uuid) to authenticated;
grant execute on function private.has_org_role(uuid,public.member_role[]) to authenticated;
grant execute on function private.is_platform_admin() to authenticated;

-- Create profile on signup.
create or replace function private.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
 insert into public.profiles(id,full_name)
 values(new.id,nullif(trim(coalesce(new.raw_user_meta_data->>'full_name','')),''))
 on conflict(id) do nothing;
 return new;
end;
$$;
revoke all on function private.handle_new_user() from public;
create trigger on_auth_user_created after insert on auth.users
for each row execute function private.handle_new_user();

-- Create an organization and owner membership atomically.
create or replace function public.create_organization(org_name text, org_slug text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare new_id uuid; caller uuid; clean_slug text;
begin
 caller := (select auth.uid());
 clean_slug := lower(trim(coalesce(org_slug,'')));
 if caller is null then raise exception 'Authentication required' using errcode='42501'; end if;
 if char_length(trim(coalesce(org_name,''))) < 2 or char_length(trim(org_name)) > 120 then
   raise exception 'Organization name must be between 2 and 120 characters' using errcode='22023';
 end if;
 if clean_slug !~ '^[a-z0-9][a-z0-9-]{1,58}[a-z0-9]$' then
   raise exception 'Invalid organization slug' using errcode='22023';
 end if;
 insert into public.organizations(name,slug,created_by)
 values(trim(org_name),clean_slug,caller) returning id into new_id;
 insert into public.memberships(organization_id,user_id,role)
 values(new_id,caller,'owner');
 insert into public.pipelines(organization_id,name,is_default)
 values(new_id,'Default pipeline',true);
 return new_id;
end;
$$;
revoke all on function public.create_organization(text,text) from public, anon;
grant execute on function public.create_organization(text,text) to authenticated;

-- RLS for user and tenant data.
alter table public.profiles enable row level security;
alter table public.organizations enable row level security;
alter table public.memberships enable row level security;
alter table public.contacts enable row level security;
alter table public.leads enable row level security;
alter table public.pipelines enable row level security;
alter table public.pipeline_stages enable row level security;
alter table public.activities enable row level security;
alter table public.widget_configs enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.plans enable row level security;
alter table public.subscriptions enable row level security;
alter table public.payments enable row level security;
alter table public.usage_events enable row level security;
alter table public.analytics_events enable row level security;
alter table public.seo_audits enable row level security;
alter table public.seo_issues enable row level security;
alter table public.notifications enable row level security;
alter table public.audit_logs enable row level security;
alter table public.platform_admins enable row level security;

create policy profiles_select_self on public.profiles for select to authenticated using(id=(select auth.uid()));
create policy profiles_insert_self on public.profiles for insert to authenticated with check(id=(select auth.uid()));
create policy profiles_update_self on public.profiles for update to authenticated using(id=(select auth.uid())) with check(id=(select auth.uid()));

create policy organizations_select_member on public.organizations for select to authenticated using((select private.is_org_member(id)));
create policy organizations_update_admin on public.organizations for update to authenticated using((select private.has_org_role(id,array['owner','admin']::public.member_role[]))) with check((select private.has_org_role(id,array['owner','admin']::public.member_role[])));

create policy memberships_select_self_admin on public.memberships for select to authenticated using(user_id=(select auth.uid()) or (select private.has_org_role(organization_id,array['owner','admin']::public.member_role[])));

-- Tenant tables: read by members; write by owner/admin/manager; delete by owner/admin.
do $$
declare t text;
begin
 foreach t in array array['contacts','leads','pipelines','pipeline_stages','activities','widget_configs','conversations','messages','usage_events','analytics_events','seo_audits','seo_issues','notifications'] loop
   execute format('create policy %I on public.%I for select to authenticated using ((select private.is_org_member(organization_id)))', t||'_select_member',t);
   execute format('create policy %I on public.%I for insert to authenticated with check ((select private.has_org_role(organization_id,array[''owner'',''admin'',''manager'']::public.member_role[])))', t||'_insert_manager',t);
   execute format('create policy %I on public.%I for update to authenticated using ((select private.has_org_role(organization_id,array[''owner'',''admin'',''manager'']::public.member_role[]))) with check ((select private.has_org_role(organization_id,array[''owner'',''admin'',''manager'']::public.member_role[])))', t||'_update_manager',t);
   execute format('create policy %I on public.%I for delete to authenticated using ((select private.has_org_role(organization_id,array[''owner'',''admin'']::public.member_role[])))', t||'_delete_admin',t);
 end loop;
end $$;

-- Financial data is visible only to workspace owners/admins.
create policy subscriptions_select_admin on public.subscriptions for select to authenticated using((select private.has_org_role(organization_id,array['owner','admin']::public.member_role[])));
create policy payments_select_admin on public.payments for select to authenticated using((select private.has_org_role(organization_id,array['owner','admin']::public.member_role[])));
create policy audit_logs_select_admin on public.audit_logs for select to authenticated using((select private.has_org_role(organization_id,array['owner','admin']::public.member_role[])));
create policy audit_logs_insert_member on public.audit_logs for insert to authenticated with check((select private.is_org_member(organization_id)));

create policy plans_select_active on public.plans for select to authenticated using(active=true);
create policy platform_admins_select_self on public.platform_admins for select to authenticated using(user_id=(select auth.uid()));

-- API grants: RLS remains the row-level security boundary.
grant select,insert,update on public.profiles to authenticated;
grant select,update on public.organizations to authenticated;
grant select on public.memberships to authenticated;
grant select,insert,update,delete on public.contacts,public.leads,public.pipelines,public.pipeline_stages,public.activities,public.widget_configs,public.conversations,public.messages,public.usage_events,public.analytics_events,public.seo_audits,public.seo_issues,public.notifications to authenticated;
grant select on public.plans,public.subscriptions,public.payments,public.audit_logs,public.platform_admins to authenticated;

-- Public website widget may only read its own public config through a future
-- narrowly-scoped Edge Function. Do not grant anon access to tenant tables.
