-- Apply after migrations 001–004. Disable client-side simulated settlement.
begin;
insert into public.platform_settings(key,value) values ('simulation_payment','{"enabled":false}'::jsonb) on conflict (key) do update set value=excluded.value;
revoke execute on function public.simulate_ticket_payment(uuid) from public, anon, authenticated;
revoke execute on function public.admin_set_simulation(boolean) from public, anon, authenticated;
alter table public.payments alter column provider set default 'unconfigured';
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
 insert into public.payments(order_id,provider,status,amount_idr) values(oid,'unconfigured','pending',t.price_idr*p_quantity);
 update public.ticket_types set reserved=reserved+p_quantity where id=t.id;
 return oid;
end $$;


commit;
