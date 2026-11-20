-- Complementary admin operations, all authenticated using current_role checks.
create or replace function public.admin_set_account_active(p_user_id uuid,p_active boolean)
returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.is_admin() then raise exception 'Akses ditolak'; end if;
 if p_user_id=auth.uid() and not p_active then raise exception 'Admin tidak boleh menonaktifkan dirinya sendiri'; end if;
 update public.profiles set is_active=p_active,updated_at=now() where id=p_user_id;
 if not found then raise exception 'Akun tidak ditemukan'; end if;
 insert into public.audit_logs(actor_id,operation,entity_type,entity_id) values(auth.uid(),case when p_active then 'enable_account' else 'disable_account' end,'profiles',p_user_id::text);
end $$;
create or replace function public.admin_add_category(p_name text,p_slug text)
returns uuid language plpgsql security definer set search_path='' as $$
declare category_id uuid;
begin
 if not public.is_admin() then raise exception 'Akses ditolak'; end if;
 if length(trim(p_name))<2 or length(trim(p_slug))<2 or p_slug !~ '^[a-z0-9-]+$' then raise exception 'Nama atau slug kategori tidak valid'; end if;
 insert into public.event_categories(name,slug) values(trim(p_name),trim(p_slug)) returning id into category_id;
 insert into public.audit_logs(actor_id,operation,entity_type,entity_id) values(auth.uid(),'create_category','event_categories',category_id::text);
 return category_id;
end $$;
create or replace function public.admin_set_service_fee(p_fee_idr bigint)
returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.is_admin() then raise exception 'Akses ditolak'; end if;
 if p_fee_idr<0 or p_fee_idr>1000000 then raise exception 'Biaya layanan tidak valid'; end if;
 insert into public.platform_settings(key,value) values('service_fee_idr',jsonb_build_object('amount',p_fee_idr))
 on conflict(key) do update set value=excluded.value,updated_at=now();
 insert into public.audit_logs(actor_id,operation,entity_type,entity_id,details) values(auth.uid(),'set_service_fee','platform_settings','service_fee_idr',jsonb_build_object('amount',p_fee_idr));
end $$;
create or replace function public.admin_review_report(p_report_id uuid,p_status text)
returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.is_admin() then raise exception 'Akses ditolak'; end if;
 if p_status not in ('reviewing','resolved','dismissed') then raise exception 'Status tidak valid'; end if;
 update public.reports set status=p_status where id=p_report_id;
 if not found then raise exception 'Laporan tidak ditemukan'; end if;
 insert into public.audit_logs(actor_id,operation,entity_type,entity_id) values(auth.uid(),'review_report','reports',p_report_id::text);
end $$;
revoke all on function public.admin_set_account_active(uuid,boolean),public.admin_add_category(text,text),public.admin_set_service_fee(bigint),public.admin_review_report(uuid,text) from public,anon;
grant execute on function public.admin_set_account_active(uuid,boolean),public.admin_add_category(text,text),public.admin_set_service_fee(bigint),public.admin_review_report(uuid,text) to authenticated;
