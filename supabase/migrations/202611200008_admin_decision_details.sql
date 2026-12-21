-- KOTER migrasi 008: keputusan admin yang lebih detail dan tercatat.
--
-- Perubahan:
-- 1. Kolom alasan/catatan keputusan pada events, organizers, reports, refund_requests.
-- 2. RPC review menerima parameter catatan (p_note). Menolak event/organizer/refund
--    dan menyelesaikan/mengabaikan laporan WAJIB disertai alasan minimal 10 karakter.
--    Aturan ini ditegakkan di database, bukan hanya di layar aplikasi.
-- 3. audit_logs.details kini berisi ringkasan data saat keputusan diambil
--    (judul event, nama organizer, nominal, alasan), jadi log tetap terbaca
--    walaupun datanya berubah atau dihapus di kemudian hari.
-- 4. Laporan yang sudah diputuskan (resolved/dismissed) tidak bisa diubah lagi.
--
-- Prasyarat: migrasi 001-007 sudah dijalankan.
-- Aman dijalankan ulang. Tidak mengubah atau menghapus data yang ada.
--
-- PENTING: jalankan migrasi ini BERSAMAAN dengan memasang kode Flutter terbaru
-- (admin_review_screens.dart). Fungsi lama bertanda tangan 2 argumen dihapus.
-- Panggilan lama tanpa catatan tetap bekerja untuk persetujuan, tetapi
-- penolakan tanpa alasan akan ditolak database.

-- ---------------------------------------------------------------------------
-- 1. Kolom catatan keputusan
-- ---------------------------------------------------------------------------

-- events.rejection_reason hanya diisi saat ditolak (dikosongkan saat disetujui).
-- Event terbit bisa dibaca publik, jadi catatan persetujuan sengaja TIDAK
-- disimpan di tabel ini; catatan persetujuan hanya masuk ke audit_logs.
alter table public.events
  add column if not exists rejection_reason text;

alter table public.organizers
  add column if not exists review_note text,
  add column if not exists reviewed_at timestamptz;

alter table public.reports
  add column if not exists review_note text,
  add column if not exists reviewed_at timestamptz;

alter table public.refund_requests
  add column if not exists review_note text,
  add column if not exists reviewed_at timestamptz;

-- ---------------------------------------------------------------------------
-- 2. RPC review dengan catatan. Signature lama dihapus agar tidak ambigu.
-- ---------------------------------------------------------------------------

drop function if exists public.admin_review_event(uuid, boolean);
drop function if exists public.admin_review_organizer(uuid, boolean);
drop function if exists public.admin_review_refund(uuid, boolean);
drop function if exists public.admin_review_report(uuid, text);

create or replace function public.admin_review_event(
  p_event_id uuid, p_approve boolean, p_note text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  ev public.events%rowtype;
  org_name text;
  note text := nullif(trim(coalesce(p_note, '')), '');
begin
  if not public.is_admin() then raise exception 'Akses ditolak'; end if;
  if not p_approve and (note is null or length(note) < 10) then
    raise exception 'Alasan penolakan wajib diisi (minimal 10 karakter)';
  end if;

  select * into ev from public.events
   where id = p_event_id and status = 'pending' for update;
  if not found then raise exception 'Event tidak menunggu persetujuan'; end if;

  select legal_name into org_name from public.organizers where id = ev.organizer_id;

  update public.events
     set status = case when p_approve then 'published'::public.event_status
                       else 'rejected'::public.event_status end,
         rejection_reason = case when p_approve then null else note end,
         updated_at = now()
   where id = p_event_id;

  insert into public.audit_logs(actor_id, operation, entity_type, entity_id, details)
  values (auth.uid(),
          case when p_approve then 'publish_event' else 'reject_event' end,
          'events', p_event_id::text,
          jsonb_build_object('title', ev.title, 'organizer', org_name,
                             'starts_at', ev.starts_at, 'note', note));
end $$;

create or replace function public.admin_review_organizer(
  p_id uuid, p_approve boolean, p_note text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  org public.organizers%rowtype;
  note text := nullif(trim(coalesce(p_note, '')), '');
begin
  if not public.is_admin() then raise exception 'Akses ditolak'; end if;
  if not p_approve and (note is null or length(note) < 10) then
    raise exception 'Alasan penolakan wajib diisi (minimal 10 karakter)';
  end if;

  select * into org from public.organizers
   where id = p_id and status = 'pending' for update;
  if not found then raise exception 'Pengajuan tidak ditemukan'; end if;

  update public.organizers
     set status = case when p_approve then 'verified'::public.organizer_status
                       else 'rejected'::public.organizer_status end,
         review_note = note,
         reviewed_at = now()
   where id = p_id;

  if p_approve then
    update public.profiles set role = 'organizer' where id = org.owner_id;
  end if;

  insert into public.audit_logs(actor_id, operation, entity_type, entity_id, details)
  values (auth.uid(),
          case when p_approve then 'verify_organizer' else 'reject_organizer' end,
          'organizers', p_id::text,
          jsonb_build_object('legal_name', org.legal_name,
                             'contact_email', org.contact_email, 'note', note));
end $$;

create or replace function public.admin_review_refund(
  p_refund_id uuid, p_approve boolean, p_note text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  rr public.refund_requests%rowtype;
  amount bigint;
  note text := nullif(trim(coalesce(p_note, '')), '');
begin
  if not public.is_admin() then raise exception 'Akses ditolak'; end if;
  if not p_approve and (note is null or length(note) < 10) then
    raise exception 'Alasan penolakan wajib diisi (minimal 10 karakter)';
  end if;

  select * into rr from public.refund_requests
   where id = p_refund_id and status = 'pending' for update;
  if not found then raise exception 'Pengajuan tidak ditemukan'; end if;

  select total_idr into amount from public.orders where id = rr.order_id;

  update public.refund_requests
     set status = case when p_approve then 'approved' else 'rejected' end,
         review_note = note,
         reviewed_at = now()
   where id = p_refund_id;

  insert into public.audit_logs(actor_id, operation, entity_type, entity_id, details)
  values (auth.uid(),
          case when p_approve then 'approve_refund_request' else 'reject_refund_request' end,
          'refund_requests', p_refund_id::text,
          jsonb_build_object('order_id', rr.order_id, 'amount_idr', amount,
                             'reason', rr.reason, 'note', note));
  -- Persetujuan = hasil peninjauan administratif SAJA. Pengembalian dana dan
  -- pembatalan tiket belum diproses otomatis (sama seperti migrasi 003).
end $$;

create or replace function public.admin_review_report(
  p_report_id uuid, p_status text, p_note text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  rp public.reports%rowtype;
  event_title text;
  note text := nullif(trim(coalesce(p_note, '')), '');
begin
  if not public.is_admin() then raise exception 'Akses ditolak'; end if;
  if p_status not in ('reviewing', 'resolved', 'dismissed') then
    raise exception 'Status tidak valid';
  end if;
  if p_status in ('resolved', 'dismissed') and (note is null or length(note) < 10) then
    raise exception 'Catatan keputusan wajib diisi (minimal 10 karakter)';
  end if;

  select * into rp from public.reports where id = p_report_id for update;
  if not found then raise exception 'Laporan tidak ditemukan'; end if;
  if rp.status in ('resolved', 'dismissed') then
    raise exception 'Laporan ini sudah diputuskan dan tidak dapat diubah';
  end if;

  select title into event_title from public.events where id = rp.event_id;

  update public.reports
     set status = p_status,
         review_note = coalesce(note, review_note),
         reviewed_at = now()
   where id = p_report_id;

  insert into public.audit_logs(actor_id, operation, entity_type, entity_id, details)
  values (auth.uid(), 'review_report', 'reports', p_report_id::text,
          jsonb_build_object('status', p_status, 'event_title', event_title,
                             'reason', rp.reason, 'note', note));
end $$;

-- ---------------------------------------------------------------------------
-- 3. Hak eksekusi: hanya user login (pemeriksaan admin ada di dalam fungsi).
-- ---------------------------------------------------------------------------

revoke all on function
  public.admin_review_event(uuid, boolean, text),
  public.admin_review_organizer(uuid, boolean, text),
  public.admin_review_refund(uuid, boolean, text),
  public.admin_review_report(uuid, text, text)
from public, anon;

grant execute on function
  public.admin_review_event(uuid, boolean, text),
  public.admin_review_organizer(uuid, boolean, text),
  public.admin_review_refund(uuid, boolean, text),
  public.admin_review_report(uuid, text, text)
to authenticated;
