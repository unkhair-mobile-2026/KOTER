-- KOTER migrasi 007: perbaiki error "function digest(text, unknown) does not exist"
-- pada organizer_check_in (validasi tiket QR).
--
-- Penyebab:
-- Migrasi 002 memakai `set search_path = 'pg_catalog, extensions'`. Dengan tanda
-- kutip tunggal di sekeliling kedua nama, Postgres membaca seluruh string itu
-- sebagai SATU nama schema ("pg_catalog, extensions"), bukan dua schema. Schema
-- `extensions` (tempat pgcrypto dan fungsi digest() berada) jadi tidak ikut dicari.
--
-- Perbaikan:
-- search_path dikosongkan seperti fungsi SECURITY DEFINER lain di proyek ini,
-- dan digest() dipanggil dengan nama schema lengkap: extensions.digest(...).
-- Signature fungsi tidak berubah, jadi kode Flutter tidak perlu diubah.
--
-- Aman dijalankan ulang. Tidak mengubah data.

do $$
begin
  if not exists (
    select 1 from pg_extension e
    join pg_namespace n on n.oid = e.extnamespace
    where e.extname = 'pgcrypto' and n.nspname = 'extensions'
  ) then
    raise exception 'pgcrypto tidak terpasang di schema "extensions". Periksa dulu dengan: select extname, extnamespace::regnamespace from pg_extension where extname = ''pgcrypto'';';
  end if;
end $$;

create or replace function public.organizer_check_in(p_qr_token text)
returns text language plpgsql security definer set search_path = '' as $$
declare t_id uuid; e_id uuid; t_status public.ticket_status;
begin
 if public.current_role()<>'organizer' then raise exception 'Role organizer diperlukan'; end if;
 select t.id,t.status,tt.event_id into t_id,t_status,e_id
 from public.tickets t
 join public.order_items oi on oi.id=t.order_item_id
 join public.ticket_types tt on tt.id=oi.ticket_type_id
 where t.qr_token_hash=encode(extensions.digest(trim(p_qr_token),'sha256'),'hex') for update of t;
 if t_id is null then raise exception 'QR tidak dikenal'; end if;
 if not public.owns_event(e_id) then raise exception 'Tiket untuk penyelenggara lain'; end if;
 if t_status='used' then raise exception 'Tiket sudah digunakan'; end if;
 if t_status<>'active' then raise exception 'Tiket tidak aktif'; end if;
 update public.tickets set status='used',checked_in_at=now() where id=t_id;
 return 'Check-in berhasil';
end $$;

-- Pastikan hanya user login yang bisa memanggil (sama seperti migrasi 002).
revoke all on function public.organizer_check_in(text) from public, anon;
grant execute on function public.organizer_check_in(text) to authenticated;
