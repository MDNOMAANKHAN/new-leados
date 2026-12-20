-- Enforce that assigned users and notification recipients belong to the same tenant.
alter table public.leads
  add constraint leads_assignee_membership_fk
  foreign key (organization_id,assigned_to)
  references public.memberships(organization_id,user_id)
  on delete set null (assigned_to);

alter table public.activities
  add constraint activities_assignee_membership_fk
  foreign key (organization_id,assigned_to)
  references public.memberships(organization_id,user_id)
  on delete set null (assigned_to);

alter table public.notifications
  add constraint notifications_recipient_membership_fk
  foreign key (organization_id,user_id)
  references public.memberships(organization_id,user_id)
  on delete cascade;

-- A logged-in manager cannot attribute a new lead to a different user.
create or replace function private.enforce_lead_actor()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if (select auth.uid()) is not null then
    if new.created_by is null then
      new.created_by := (select auth.uid());
    elsif new.created_by <> (select auth.uid()) then
      raise exception 'created_by must match the authenticated user'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;
revoke all on function private.enforce_lead_actor() from public;
create trigger leads_enforce_actor
before insert on public.leads
for each row execute function private.enforce_lead_actor();

create or replace function private.enforce_contact_actor()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if (select auth.uid()) is not null then
    if new.created_by is null then
      new.created_by := (select auth.uid());
    elsif new.created_by <> (select auth.uid()) then
      raise exception 'created_by must match the authenticated user'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;
revoke all on function private.enforce_contact_actor() from public;
create trigger contacts_enforce_actor
before insert on public.contacts
for each row execute function private.enforce_contact_actor();
