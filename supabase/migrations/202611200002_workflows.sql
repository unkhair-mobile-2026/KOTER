-- KOTER transactional workflows. Apply AFTER 202611200001_initial_schema.sql.
-- Caller identity comes from auth.uid(); never accept owner/buyer ID from the client.

-- Prevent accidentally exposing private helper routines through the API.
create schema if not exists private;

create or replace function public.update_my_profile(p_name text,p_phone text default null)
returns void language plpgsql security definer set search_path = '' as $$
begin
 if auth.uid() is null then raise exception 'Login diperlukan'; end if;
 if char_length(trim(p_name)) < 2 or char_length(p_name)>100 then raise exception 'Nama tidak valid'; end if;
 update public.profiles set full_name=trim(p_name),phone=nullif(trim(p_phone),'') ,updated_at=now()
 where id=auth.uid() and is_active;
 if not found then raise exception 'Akun tidak aktif'; end if;
end $$;

create or replace function public.apply_as_organizer(p_name text,p_email text default null,p_description text default '')
returns uuid language plpgsql security definer set search_path = '' as $$
declare result uuid;
begin
 if public.current_role() <> 'customer' then raise exception 'Role tidak memenuhi syarat'; end if;
 if length(trim(p_name))<3 then raise exception 'Nama penyelenggara terlalu singkat'; end if;
 insert into public.organizers(owner_id,legal_name,contact_email,description)
 values(auth.uid(),trim(p_name),nullif(trim(p_email),''),coalesce(p_description,''))
 on conflict (owner_id) do update set legal_name=excluded.legal_name,
 contact_email=excluded.contact_email,description=excluded.description
 where public.organizers.status in ('pending','rejected')
 returning id into result;
 if result is null then raise exception 'Pengajuan sudah diproses'; end if;
 return result;
end $$;

create or replace function public.admin_review_organizer(p_id uuid,p_approve boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare account uuid;
begin
 if not public.is_admin() then raise exception 'Akses ditolak'; end if;
 select owner_id into account from public.organizers where id=p_id and status='pending' for update;
 if account is null then raise exception 'Pengajuan tidak ditemukan'; end if;
 update public.organizers set status=(case when p_approve then 'verified'::public.organizer_status else 'rejected'::public.organizer_status end) where id=p_id;
 if p_approve then update public.profiles set role='organizer' where id=account; end if;
 insert into public.audit_logs(actor_id,operation,entity_type,entity_id)
 values(auth.uid(),case when p_approve then 'verify_organizer' else 'reject_organizer' end,'organizers',p_id::text);
end $$;

create or replace function public.organizer_create_event(
 p_title text,p_description text,p_venue text,p_address text,
 p_starts_at timestamptz,p_ends_at timestamptz,p_category_id uuid default null,p_poster_path text default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare oid uuid; eid uuid;
begin
 select id into oid from public.organizers where owner_id=auth.uid() and status='verified';
 if oid is null or public.current_role()<>'organizer' then raise exception 'Penyelenggara belum diverifikasi'; end if;
 if length(trim(p_title))<3 or length(trim(p_venue))<3 or p_ends_at<=p_starts_at then raise exception 'Data event tidak valid'; end if;
 insert into public.events(organizer_id,category_id,title,description,venue,address,starts_at,ends_at,poster_path)
 values(oid,p_category_id,trim(p_title),coalesce(p_description,''),trim(p_venue),p_address,p_starts_at,p_ends_at,p_poster_path)
 returning id into eid;
 return eid;
end $$;

create or replace function public.organizer_update_event(p_event_id uuid,p_title text,p_description text,p_venue text,p_address text,p_starts_at timestamptz,p_ends_at timestamptz)
returns void language plpgsql security definer set search_path = '' as $$
begin
 if not public.owns_event(p_event_id) then raise exception 'Bukan event Anda'; end if;
 if length(trim(p_title))<3 or length(trim(p_venue))<3 or p_ends_at<=p_starts_at then raise exception 'Data tidak valid'; end if;
 update public.events set title=trim(p_title),description=coalesce(p_description,''),venue=trim(p_venue),address=p_address,
 starts_at=p_starts_at,ends_at=p_ends_at,status='draft',updated_at=now()
 where id=p_event_id and status in ('draft','rejected');
 if not found then raise exception 'Hanya event draft atau ditolak yang dapat diubah'; end if;
end $$;

create or replace function public.organizer_add_ticket_type(p_event_id uuid,p_name text,p_price_idr bigint,p_capacity int)
returns uuid language plpgsql security definer set search_path = '' as $$
declare tid uuid;
begin
 if not public.owns_event(p_event_id) then raise exception 'Bukan event Anda'; end if;
 if not exists(select 1 from public.events where id=p_event_id and status in ('draft','rejected')) then raise exception 'Event tidak dapat diedit'; end if;
 if length(trim(p_name))<2 or p_price_idr<0 or p_capacity<1 then raise exception 'Kategori tiket tidak valid'; end if;
 insert into public.ticket_types(event_id,name,price_idr,capacity)
 values(p_event_id,trim(p_name),p_price_idr,p_capacity) returning id into tid;
 return tid;
end $$;

create or replace function public.organizer_submit_event(p_event_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
 if not public.owns_event(p_event_id) then raise exception 'Bukan event Anda'; end if;
 if not exists(select 1 from public.ticket_types where event_id=p_event_id) then raise exception 'Tambahkan kategori tiket dahulu'; end if;
 update public.events set status='pending',updated_at=now() where id=p_event_id and status in ('draft','rejected');
 if not found then raise exception 'Status event tidak valid'; end if;
end $$;

create or replace function public.admin_review_event(p_event_id uuid,p_approve boolean)
returns void language plpgsql security definer set search_path = '' as $$
begin
 if not public.is_admin() then raise exception 'Akses ditolak'; end if;
 update public.events set status=case when p_approve then 'published'::public.event_status else 'rejected'::public.event_status end,updated_at=now()
 where id=p_event_id and status='pending';
 if not found then raise exception 'Event tidak menunggu persetujuan'; end if;
 insert into public.audit_logs(actor_id,operation,entity_type,entity_id) values(auth.uid(),case when p_approve then 'publish_event' else 'reject_event' end,'events',p_event_id::text);
end $$;

-- Safe reservation uses row locks on ticket_types, with reservation expiration.
create or replace function public.create_ticket_order(p_ticket_type_id uuid,p_quantity integer)
returns uuid language plpgsql security definer set search_path = '' as $$
declare t public.ticket_types%rowtype; e public.events%rowtype; oid uuid; exp timestamptz;
begin
 if public.current_role()<>'customer' then raise exception 'Hanya customer dapat membeli tiket'; end if;
 if p_quantity<1 or p_quantity>10 then raise exception 'Jumlah tiket harus 1-10'; end if;
 select * into t from public.ticket_types where id=p_ticket_type_id for update;
 if not found then raise exception 'Kategori tidak tersedia'; end if;
 select * into e from public.events where id=t.event_id;
 if e.status<>'published' or e.starts_at<=now() then raise exception 'Penjualan telah ditutup'; end if;
 if e.sale_starts_at is not null and now()<e.sale_starts_at then raise exception 'Penjualan belum dimulai'; end if;
 if e.sale_ends_at is not null and now()>e.sale_ends_at then raise exception 'Penjualan sudah berakhir'; end if;
 -- Expire stale reservations for THIS type while lock is held.
 with expired as (
   update public.orders o set status='expired'
   where o.status='pending' and o.expires_at<now()
     and exists(select 1 from public.order_items i where i.order_id=o.id and i.ticket_type_id=t.id)
   returning id
 )
 update public.ticket_types set reserved=reserved-coalesce((select sum(i.quantity) from public.order_items i where i.ticket_type_id=t.id and i.order_id in (select id from expired)),0)
 where id=t.id;
 select * into t from public.ticket_types where id=p_ticket_type_id;
 if t.capacity-t.sold-t.reserved<p_quantity then raise exception 'Kuota tiket tidak mencukupi'; end if;
 exp:=now()+interval '15 minutes';
 insert into public.orders(buyer_id,status,total_idr,expires_at) values(auth.uid(),'pending',t.price_idr*p_quantity,exp) returning id into oid;
 insert into public.order_items(order_id,ticket_type_id,quantity,unit_price_idr) values(oid,t.id,p_quantity,t.price_idr);
 insert into public.payments(order_id,provider,status,amount_idr) values(oid,'simulation','pending',t.price_idr*p_quantity);
 update public.ticket_types set reserved=reserved+p_quantity where id=t.id;
 return oid;
end $$;

-- DEMO-ONLY settlement. Remove EXECUTE permission before real payment launches.
create or replace function public.simulate_ticket_payment(p_order_id uuid)
returns integer language plpgsql security definer set search_path = 'pg_catalog, extensions' as $$
declare o public.orders%rowtype; i public.order_items%rowtype; t public.ticket_types%rowtype; n int:=0; token text; new_ticket uuid;
begin
 if public.current_role()<>'customer' then raise exception 'Akses ditolak'; end if;
 if coalesce((select (value->>'enabled')::boolean from public.platform_settings where key='simulation_payment'),'false') <> 'true' then
   raise exception 'Pembayaran simulasi dinonaktifkan';
 end if;
 -- Lock the order first; serialized with repeated settlement calls.
 select * into o from public.orders where id=p_order_id and buyer_id=auth.uid() for update;
 if not found or o.status<>'pending' then raise exception 'Pesanan tidak dapat dibayar'; end if;
 if o.expires_at<now() then raise exception 'Pesanan kedaluwarsa'; end if;
 select * into i from public.order_items where order_id=o.id;
 select * into t from public.ticket_types where id=i.ticket_type_id for update;
 update public.ticket_types set reserved=reserved-i.quantity,sold=sold+i.quantity where id=t.id;
 update public.orders set status='paid' where id=o.id;
 update public.payments set status='succeeded',settled_at=now(),provider_reference='SIM-'||o.id::text where order_id=o.id;
 for n in 1..i.quantity loop
   token:=encode(gen_random_bytes(32),'hex');
   insert into public.tickets(order_item_id,buyer_id,public_number,qr_token_hash)
   values(i.id,auth.uid(),'KTR-'||upper(substr(gen_random_uuid()::text,1,8)),encode(digest(token,'sha256'),'hex')) returning id into new_ticket;
   -- Secure raw token is held in private data, only readable through buyer RPC.
   insert into private.ticket_secrets(ticket_id,raw_token)
   values(new_ticket,token);
 end loop;
 return i.quantity;
end $$;

create table if not exists private.ticket_secrets (
 ticket_id uuid primary key references public.tickets(id) on delete cascade,
 raw_token text not null unique
);
revoke all on schema private from public,anon,authenticated;
revoke all on all tables in schema private from public,anon,authenticated;

create or replace function public.my_tickets()
returns table(id uuid,public_number text,status public.ticket_status,qr_token text,event_title text,starts_at timestamptz,venue text,ticket_type text)
language sql stable security definer set search_path = '' as $$
 select t.id,t.public_number,t.status,s.raw_token,e.title,e.starts_at,e.venue,tt.name
 from public.tickets t
 join private.ticket_secrets s on s.ticket_id=t.id
 join public.order_items i on i.id=t.order_item_id
 join public.ticket_types tt on tt.id=i.ticket_type_id
 join public.events e on e.id=tt.event_id
 where t.buyer_id=auth.uid() order by e.starts_at desc
$$;

create or replace function public.organizer_check_in(p_qr_token text)
returns text language plpgsql security definer set search_path = 'pg_catalog, extensions' as $$
declare t_id uuid; e_id uuid; t_status public.ticket_status;
begin
 if public.current_role()<>'organizer' then raise exception 'Role organizer diperlukan'; end if;
 select t.id,t.status,tt.event_id into t_id,t_status,e_id
 from public.tickets t
 join public.order_items oi on oi.id=t.order_item_id
 join public.ticket_types tt on tt.id=oi.ticket_type_id
 where t.qr_token_hash=encode(digest(p_qr_token,'sha256'),'hex') for update of t;
 if t_id is null then raise exception 'QR tidak dikenal'; end if;
 if not public.owns_event(e_id) then raise exception 'Tiket untuk penyelenggara lain'; end if;
 if t_status='used' then raise exception 'Tiket sudah digunakan'; end if;
 if t_status<>'active' then raise exception 'Tiket tidak aktif'; end if;
 update public.tickets set status='used',checked_in_at=now() where id=t_id;
 return 'Check-in berhasil';
end $$;

create or replace function public.organizer_stats()
returns jsonb language sql stable security definer set search_path = '' as $$
 select jsonb_build_object('events',count(distinct e.id),'tickets_sold',coalesce(sum(tt.sold),0),'revenue_idr',coalesce(sum(tt.sold*tt.price_idr),0))
 from public.events e left join public.ticket_types tt on tt.event_id=e.id
 where public.owns_organizer(e.organizer_id)
$$;

create or replace function public.admin_stats()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
 if not public.is_admin() then raise exception 'Akses ditolak'; end if;
 return jsonb_build_object('users',(select count(*) from public.profiles),'organizers',(select count(*) from public.organizers),
 'events',(select count(*) from public.events),'tickets_sold',(select count(*) from public.tickets),
 'transactions',(select count(*) from public.orders),'revenue_idr',(select coalesce(sum(total_idr),0) from public.orders where status='paid'));
end $$;

-- Only admin-controlled RPCs may toggle simulation mode.
create or replace function public.admin_set_simulation(p_enabled boolean)
returns void language plpgsql security definer set search_path = '' as $$
begin
 if not public.is_admin() then raise exception 'Akses ditolak'; end if;
 insert into public.platform_settings(key,value) values('simulation_payment',jsonb_build_object('enabled',p_enabled))
 on conflict(key) do update set value=excluded.value,updated_at=now();
 insert into public.audit_logs(actor_id,operation,entity_type,entity_id) values(auth.uid(),'set_simulation','platform_settings','simulation_payment');
end $$;

insert into public.platform_settings(key,value) values('simulation_payment','{"enabled":true}'::jsonb)
on conflict (key) do nothing;
insert into public.event_categories(name,slug) values('Konser','konser'),('Festival Musik','festival-musik'),('Budaya','budaya'),('Pertunjukan','pertunjukan')
on conflict do nothing;

-- Narrow callable surface. Definer RPCs execute with trusted DB owner permissions.
do $$ declare f text; begin
 foreach f in array array[
 'update_my_profile(text,text)','apply_as_organizer(text,text,text)',
 'admin_review_organizer(uuid,boolean)','organizer_create_event(text,text,text,text,timestamptz,timestamptz,uuid,text)',
 'organizer_update_event(uuid,text,text,text,text,timestamptz,timestamptz)',
 'organizer_add_ticket_type(uuid,text,bigint,integer)','organizer_submit_event(uuid)',
 'admin_review_event(uuid,boolean)','create_ticket_order(uuid,integer)',
 'simulate_ticket_payment(uuid)','my_tickets()','organizer_check_in(text)',
 'organizer_stats()','admin_stats()','admin_set_simulation(boolean)'] loop
 execute format('revoke all on function public.%s from public, anon',f);
 execute format('grant execute on function public.%s to authenticated',f);
 end loop;
end $$;
