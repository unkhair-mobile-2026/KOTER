-- KOTER: skrip DEV untuk membuat 1 tiket uji agar fitur check-in bisa dites.
-- BUKAN migrasi. Jangan simpan di folder supabase/migrations.
-- Jalankan di Supabase SQL Editor (role postgres), bukan dari aplikasi.
--
-- Cara pakai:
-- 1. Ganti v_organizer_email di bawah dengan email akun organizer yang kamu
--    pakai untuk login di aplikasi (akun itu harus sudah punya organizer dan
--    minimal satu event dengan tipe tiket).
-- 2. Pembeli diambil dari akun customer pertama; jika belum ada, memakai akun
--    organizer itu sendiri.
-- 3. Jalankan seluruh skrip. Hasil akhirnya satu baris berisi raw_token.
-- 4. Tempel raw_token (64 karakter) ke kolom "Token QR tiket" di aplikasi.
--
-- Tiket uji ditandai payments.provider = 'manual-test' supaya mudah dibersihkan
-- (lihat bagian pembersihan di paling bawah).

do $$
declare
  v_organizer_email text := 'muhjasminunkhair@gmail.com';

  v_owner   uuid;
  v_tt      public.ticket_types%rowtype;
  v_buyer   uuid;
  v_order   uuid;
  v_item    uuid;
  v_ticket  uuid;
  v_token   text := encode(extensions.gen_random_bytes(32), 'hex');
begin
  select id into v_owner from auth.users where lower(email) = lower(v_organizer_email);
  if v_owner is null then
    raise exception 'Email organizer "%" tidak ditemukan di auth.users', v_organizer_email;
  end if;

  select tt.* into v_tt
  from public.ticket_types tt
  join public.events e on e.id = tt.event_id
  join public.organizers o on o.id = e.organizer_id
  where o.owner_id = v_owner
  order by e.created_at desc
  limit 1;
  if v_tt.id is null then
    raise exception 'Organizer ini belum punya event dengan tipe tiket';
  end if;

  select id into v_buyer from public.profiles where role = 'customer' limit 1;
  if v_buyer is null then
    -- Belum ada customer: pakai akun organizer sendiri sebagai pembeli uji.
    -- Check-in tidak memeriksa pembeli, jadi ini cukup untuk pengujian.
    v_buyer := v_owner;
  end if;

  insert into public.orders(buyer_id, status, total_idr, expires_at)
  values (v_buyer, 'paid', v_tt.price_idr, now())
  returning id into v_order;

  insert into public.order_items(order_id, ticket_type_id, quantity, unit_price_idr)
  values (v_order, v_tt.id, 1, v_tt.price_idr)
  returning id into v_item;

  insert into public.payments(order_id, provider, status, amount_idr, settled_at)
  values (v_order, 'manual-test', 'succeeded', v_tt.price_idr, now());

  update public.ticket_types set sold = sold + 1 where id = v_tt.id;

  insert into public.tickets(order_item_id, buyer_id, public_number, qr_token_hash)
  values (v_item, v_buyer,
          'KTR-' || upper(substr(gen_random_uuid()::text, 1, 8)),
          encode(extensions.digest(v_token, 'sha256'), 'hex'))
  returning id into v_ticket;

  insert into private.ticket_secrets(ticket_id, raw_token) values (v_ticket, v_token);
end $$;

-- Hasil: token tiket uji terbaru (ini yang dipakai di kolom check-in).
select t.public_number, t.status, s.raw_token
from public.tickets t
join private.ticket_secrets s on s.ticket_id = t.id
order by t.created_at desc
limit 1;


-- =====================================================================
-- PEMBERSIHAN: jalankan terpisah setelah selesai menguji.
-- Menghapus semua tiket/order yang dibuat skrip ini dan mengembalikan stok.
-- =====================================================================
-- do $$
-- declare r record;
-- begin
--   for r in
--     select p.order_id, i.id as item_id, i.ticket_type_id, i.quantity
--     from public.payments p
--     join public.order_items i on i.order_id = p.order_id
--     where p.provider = 'manual-test'
--   loop
--     delete from public.tickets where order_item_id = r.item_id;
--     update public.ticket_types set sold = sold - r.quantity where id = r.ticket_type_id;
--     delete from public.payments where order_id = r.order_id;
--     delete from public.orders where id = r.order_id;
--   end loop;
-- end $$;
