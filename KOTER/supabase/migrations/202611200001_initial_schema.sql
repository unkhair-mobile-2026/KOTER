-- KOTER / Stage 4: schema and restrictive row-level security
-- Apply to a NEW Supabase project via SQL editor or Supabase CLI.
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

create type public.app_role as enum ('customer','organizer','admin');
create type public.organizer_status as enum ('pending','verified','rejected','suspended');
create type public.event_status as enum ('draft','pending','published','rejected','completed','cancelled');
create type public.order_status as enum ('pending','paid','expired','cancelled','refunded');
create type public.payment_status as enum ('pending','succeeded','failed','refunded');
create type public.ticket_status as enum ('active','used','cancelled');

create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '',
 phone text,
 role public.app_role not null default 'customer',
 is_active boolean not null default true,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table public.organizers (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null unique references public.profiles(id),
 legal_name text not null,
 description text,
 contact_email text,
 status public.organizer_status not null default 'pending',
 created_at timestamptz not null default now()
);
create table public.event_categories (
 id uuid primary key default gen_random_uuid(),
 name text not null unique,
 slug text not null unique
);
create table public.events (
 id uuid primary key default gen_random_uuid(),
 organizer_id uuid not null references public.organizers(id),
 category_id uuid references public.event_categories(id),
 title text not null check (length(trim(title)) between 3 and 160),
 description text not null default '',
 venue text not null,
 address text,
 starts_at timestamptz not null,
 ends_at timestamptz not null,
 sale_starts_at timestamptz,
 sale_ends_at timestamptz,
 poster_path text,
 status public.event_status not null default 'draft',
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 check (ends_at > starts_at),
 check (sale_starts_at is null or sale_ends_at is null or sale_ends_at > sale_starts_at)
);
create table public.ticket_types (
 id uuid primary key default gen_random_uuid(),
 event_id uuid not null references public.events(id) on delete cascade,
 name text not null,
 price_idr bigint not null check (price_idr >= 0),
 capacity integer not null check (capacity >= 0),
 reserved integer not null default 0 check (reserved >= 0),
 sold integer not null default 0 check (sold >= 0),
 unique (event_id,name),
 check (reserved + sold <= capacity)
);
create table public.orders (
 id uuid primary key default gen_random_uuid(),
 buyer_id uuid not null references public.profiles(id),
 status public.order_status not null default 'pending',
 total_idr bigint not null check (total_idr >= 0),
 expires_at timestamptz not null,
 created_at timestamptz not null default now()
);
create table public.order_items (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null references public.orders(id) on delete cascade,
 ticket_type_id uuid not null references public.ticket_types(id),
 quantity integer not null check (quantity between 1 and 10),
 unit_price_idr bigint not null check (unit_price_idr >= 0)
);
create table public.payments (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null unique references public.orders(id),
 provider text not null default 'simulation',
 provider_reference text unique,
 status public.payment_status not null default 'pending',
 amount_idr bigint not null check (amount_idr >= 0),
 settled_at timestamptz,
 created_at timestamptz not null default now()
);
create table public.tickets (
 id uuid primary key default gen_random_uuid(),
 order_item_id uuid not null references public.order_items(id),
 buyer_id uuid not null references public.profiles(id),
 public_number text not null unique,
 qr_token_hash text not null unique,
 status public.ticket_status not null default 'active',
 checked_in_at timestamptz,
 created_at timestamptz not null default now()
);
create table public.favorites (
 user_id uuid not null references public.profiles(id) on delete cascade,
 event_id uuid not null references public.events(id) on delete cascade,
 primary key(user_id,event_id)
);
create table public.notifications (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 title text not null,
 body text not null,
 is_read boolean not null default false,
 created_at timestamptz not null default now()
);
create table public.reviews (
 id uuid primary key default gen_random_uuid(),
 event_id uuid not null references public.events(id),
 user_id uuid not null references public.profiles(id),
 rating integer not null check (rating between 1 and 5),
 comment text,
 created_at timestamptz not null default now(),
 unique(event_id,user_id)
);
create table public.reports (
 id uuid primary key default gen_random_uuid(),
 reporter_id uuid not null references public.profiles(id),
 event_id uuid references public.events(id),
 reason text not null,
 status text not null default 'open' check (status in ('open','reviewing','resolved','dismissed')),
 created_at timestamptz not null default now()
);
create table public.platform_settings (
 key text primary key,
 value jsonb not null,
 updated_at timestamptz not null default now()
);
create table public.audit_logs (
 id bigint generated always as identity primary key,
 actor_id uuid references public.profiles(id),
 operation text not null,
 entity_type text not null,
 entity_id text,
 details jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now()
);

create index events_status_date_idx on public.events(status,starts_at);
create index events_organizer_idx on public.events(organizer_id);
create index orders_buyer_created_idx on public.orders(buyer_id,created_at desc);
create index ticket_types_event_idx on public.ticket_types(event_id);
create index notifications_user_created_idx on public.notifications(user_id,created_at desc);
create index tickets_buyer_idx on public.tickets(buyer_id);
create index order_items_order_idx on public.order_items(order_id);

-- Identity bootstrap is internal: role is NEVER read from signup metadata.
create or replace function public.bootstrap_profile()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
 insert into public.profiles(id,full_name,role)
 values (new.id,coalesce(new.raw_user_meta_data ->> 'full_name',''),'customer');
 return new;
end $$;
create trigger create_profile_on_signup after insert on auth.users
for each row execute function public.bootstrap_profile();

-- The role helper is security-definer to avoid recursive profile RLS lookups.
create or replace function public.current_role()
returns public.app_role language sql stable security definer set search_path = '' as $$
 select p.role from public.profiles p where p.id = (select auth.uid()) and p.is_active = true
$$;
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = '' as $$
 select coalesce(public.current_role() = 'admin',false)
$$;
create or replace function public.owns_organizer(oid uuid)
returns boolean language sql stable security definer set search_path = '' as $$
 select exists(select 1 from public.organizers o join public.profiles p on p.id=o.owner_id
 where o.id=oid and o.owner_id=(select auth.uid()) and p.role='organizer' and p.is_active=true)
$$;
create or replace function public.owns_event(eid uuid)
returns boolean language sql stable security definer set search_path = '' as $$
 select exists(select 1 from public.events e where e.id=eid and public.owns_organizer(e.organizer_id))
$$;

-- Default deny for any table without explicit policies.
do $$ declare t text; begin
 foreach t in array array['profiles','organizers','event_categories','events','ticket_types','orders','order_items','payments','tickets','favorites','notifications','reviews','reports','platform_settings','audit_logs'] loop
 execute format('alter table public.%I enable row level security', t);
 end loop;
end $$;

create policy profiles_self_read on public.profiles for select to authenticated
 using (id=(select auth.uid()) or public.is_admin());
-- No direct profile write privileges for clients, preventing role escalation.
create policy organizers_own_read on public.organizers for select to authenticated
 using (owner_id=(select auth.uid()) or public.is_admin());
create policy categories_public_read on public.event_categories for select to anon,authenticated using (true);
create policy events_public_read on public.events for select to anon,authenticated
 using (status='published');
create policy events_private_owner_read on public.events for select to authenticated
 using (public.owns_organizer(organizer_id) or public.is_admin());
create policy ticket_types_public_read on public.ticket_types for select to anon,authenticated
 using (exists(select 1 from public.events e where e.id=event_id and e.status='published'));
create policy ticket_types_private_owner_read on public.ticket_types for select to authenticated
 using (public.owns_event(event_id) or public.is_admin());
create policy orders_owner_read on public.orders for select to authenticated
 using (buyer_id=(select auth.uid()) or public.is_admin());
create policy order_items_owner_read on public.order_items for select to authenticated
 using (exists(select 1 from public.orders o where o.id=order_id and (o.buyer_id=(select auth.uid()) or public.is_admin())));
create policy payments_owner_read on public.payments for select to authenticated
 using (exists(select 1 from public.orders o where o.id=order_id and (o.buyer_id=(select auth.uid()) or public.is_admin())));
create policy tickets_owner_read on public.tickets for select to authenticated
 using (buyer_id=(select auth.uid()) or public.is_admin());
create policy favorites_owner_read on public.favorites for select to authenticated using (user_id=(select auth.uid()));
create policy favorites_owner_insert on public.favorites for insert to authenticated
 with check (user_id=(select auth.uid()) and public.current_role()='customer');
create policy favorites_owner_delete on public.favorites for delete to authenticated using (user_id=(select auth.uid()));
create policy notifications_owner_read on public.notifications for select to authenticated
 using (user_id=(select auth.uid()) or public.is_admin());
create policy notifications_owner_mark_read on public.notifications for update to authenticated
 using (user_id=(select auth.uid())) with check (user_id=(select auth.uid()));
create policy reviews_public_read on public.reviews for select to anon,authenticated using (true);
create policy reviews_owner_insert on public.reviews for insert to authenticated with check (user_id=(select auth.uid()));
create policy reports_owner_read on public.reports for select to authenticated using (reporter_id=(select auth.uid()) or public.is_admin());
create policy reports_owner_insert on public.reports for insert to authenticated with check (reporter_id=(select auth.uid()));
create policy platform_settings_admin_read on public.platform_settings for select to authenticated using (public.is_admin());
create policy audit_logs_admin_read on public.audit_logs for select to authenticated using (public.is_admin());

-- Restrict all sensitive mutations to trusted backend/service role.
revoke insert,update,delete on public.profiles, public.organizers, public.events,
 public.event_categories, public.ticket_types, public.orders, public.order_items,
 public.payments, public.tickets, public.platform_settings, public.audit_logs
 from anon,authenticated;
-- Notification text cannot be edited by a client: only mark-as-read via a future RPC.
revoke update on public.notifications from anon, authenticated;
revoke all on function public.bootstrap_profile() from public;
revoke all on function public.current_role() from public;
revoke all on function public.is_admin() from public;
revoke all on function public.owns_organizer(uuid) from public;
revoke all on function public.owns_event(uuid) from public;
grant execute on function public.current_role(), public.is_admin(), public.owns_organizer(uuid), public.owns_event(uuid) to authenticated;

-- When a customer signs up, only the role/customer profile is created.
-- Organizer onboarding, admin grants, moderation, order reservations,
-- simulated payment settlement, QR issuing, and scanning require trusted
-- server functions in later stages; NEVER implement them as client writes.
