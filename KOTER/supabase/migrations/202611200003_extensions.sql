-- Extra customer/admin workflows and secure poster uploads.
create table public.refund_requests (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null unique references public.orders(id),
 buyer_id uuid not null references public.profiles(id),
 reason text not null check(length(trim(reason))>=10),
 status text not null default 'pending' check(status in ('pending','reviewing','approved','rejected')),
 created_at timestamptz not null default now()
);
alter table public.refund_requests enable row level security;
create policy refund_owner_read on public.refund_requests for select to authenticated using(buyer_id=auth.uid() or public.is_admin());
revoke insert,update,delete on public.refund_requests from anon,authenticated;

create or replace function public.cancel_pending_order(p_order_id uuid)
returns void language plpgsql security definer set search_path='' as $$
declare o public.orders%rowtype; i public.order_items%rowtype;
begin
 select * into o from public.orders where id=p_order_id and buyer_id=auth.uid() for update;
 if not found or o.status<>'pending' then raise exception 'Hanya pesanan menunggu pembayaran yang dapat dibatalkan'; end if;
 select * into i from public.order_items where order_id=p_order_id;
 perform 1 from public.ticket_types where id=i.ticket_type_id for update;
 update public.orders set status='cancelled' where id=p_order_id;
 update public.ticket_types set reserved=reserved-i.quantity where id=i.ticket_type_id;
 update public.payments set status='failed' where order_id=p_order_id;
end $$;

create or replace function public.request_refund(p_order_id uuid,p_reason text)
returns uuid language plpgsql security definer set search_path='' as $$
declare req uuid;
begin
 if length(trim(p_reason))<10 then raise exception 'Berikan alasan minimal 10 karakter'; end if;
 if not exists(select 1 from public.orders where id=p_order_id and buyer_id=auth.uid() and status='paid') then raise exception 'Hanya pesanan yang dibayar dapat meminta refund'; end if;
 insert into public.refund_requests(order_id,buyer_id,reason) values(p_order_id,auth.uid(),p_reason) returning id into req;
 return req;
end $$;

create or replace function public.admin_review_refund(p_refund_id uuid,p_approve boolean)
returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.is_admin() then raise exception 'Akses ditolak'; end if;
 update public.refund_requests set status=case when p_approve then 'approved' else 'rejected' end
 where id=p_refund_id and status='pending';
 if not found then raise exception 'Pengajuan tidak ditemukan'; end if;
 insert into public.audit_logs(actor_id,operation,entity_type,entity_id)
 values(auth.uid(),case when p_approve then 'approve_refund_request' else 'reject_refund_request' end,'refund_requests',p_refund_id::text);
 -- Approval is administrative review ONLY. No actual payment refund or ticket cancellation is performed.
end $$;

create or replace function public.organizer_sales_report()
returns table(event_title text,ticket_type text,sold int,revenue_idr bigint)
language sql stable security definer set search_path='' as $$
 select e.title,tt.name,tt.sold,(tt.sold::bigint * tt.price_idr)
 from public.events e join public.ticket_types tt on tt.event_id=e.id
 where public.owns_organizer(e.organizer_id) order by e.starts_at desc,tt.name
$$;

-- Storage object path: "<authenticated_user_id>/<filename>". Publicly visible posters.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 values('event-posters','event-posters',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;
create policy koter_event_posters_public_read on storage.objects for select to anon,authenticated
 using(bucket_id='event-posters');
create policy koter_organizer_upload on storage.objects for insert to authenticated
 with check (bucket_id='event-posters' and (storage.foldername(name))[1]=auth.uid()::text
 and public.current_role()='organizer'
 and exists(select 1 from public.organizers where owner_id=auth.uid() and status='verified'));

revoke all on function public.cancel_pending_order(uuid),public.request_refund(uuid,text),public.admin_review_refund(uuid,boolean),public.organizer_sales_report() from public,anon;
grant execute on function public.cancel_pending_order(uuid),public.request_refund(uuid,text),public.admin_review_refund(uuid,boolean),public.organizer_sales_report() to authenticated;
