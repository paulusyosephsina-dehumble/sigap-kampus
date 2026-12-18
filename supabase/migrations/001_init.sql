-- SIGAP Kampus (V1) - Initial Schema, Trigger, RLS Policies, & Storage
-- Migration: 001_init.sql

-- 1. Tabel profiles
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role text not null default 'pelapor' check (role in ('pelapor', 'petugas'))
);

-- 2. Tabel reports
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  description text not null,
  category text not null,
  location_text text not null,
  latitude double precision,
  longitude double precision,
  photo_url text not null,
  status text not null default 'Menunggu' check (status in ('Menunggu', 'Diproses', 'Selesai')),
  admin_note text,
  created_at timestamptz not null default now()
);

create index if not exists idx_reports_user_id on public.reports(user_id);
create index if not exists idx_reports_status on public.reports(status);
create index if not exists idx_reports_created_at on public.reports(created_at desc);

-- 3. Trigger otomatis membuat baris profiles saat user mendaftar di auth.users
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, role)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), split_part(new.email, '@', 1)),
    'pelapor'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Helper untuk membaca role user aktif tanpa memicu rekursi RLS
create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select role from public.profiles where id = auth.uid();
$$;

-- Menjaga agar petugas hanya mengubah status & admin_note
create or replace function public.guard_petugas_report_update()
returns trigger
language plpgsql
as $$
begin
  if public.current_user_role() = 'petugas' then
    if new.id is distinct from old.id
      or new.user_id is distinct from old.user_id
      or new.title is distinct from old.title
      or new.description is distinct from old.description
      or new.category is distinct from old.category
      or new.location_text is distinct from old.location_text
      or new.latitude is distinct from old.latitude
      or new.longitude is distinct from old.longitude
      or new.photo_url is distinct from old.photo_url
      or new.created_at is distinct from old.created_at
    then
      raise exception 'Petugas hanya boleh mengubah status dan admin_note';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_guard_petugas_report_update on public.reports;
create trigger trg_guard_petugas_report_update
  before update on public.reports
  for each row execute function public.guard_petugas_report_update();

-- 4. Row Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.reports enable row level security;

-- Policy profiles: user terautentikasi bisa membaca profil; hanya boleh ubah nama sendiri (bukan role)
create policy "profiles_select_authenticated"
  on public.profiles
  for select
  to authenticated
  using (true);

create policy "profiles_update_own_name"
  on public.profiles
  for update
  to authenticated
  using (auth.uid() = id)
  with check (
    auth.uid() = id
    and role = public.current_user_role()
  );

-- Policy reports:
-- a. Semua user terautentikasi dapat melihat seluruh laporan
create policy "reports_select_authenticated"
  on public.reports
  for select
  to authenticated
  using (true);

-- b. Hanya 'pelapor' yang dapat membuat laporan miliknya sendiri
create policy "reports_insert_pelapor_own"
  on public.reports
  for insert
  to authenticated
  with check (
    public.current_user_role() = 'pelapor'
    and auth.uid() = user_id
    and status = 'Menunggu'
    and admin_note is null
  );

-- c. 'pelapor' hanya dapat mengubah laporannya sendiri jika status masih 'Menunggu'
create policy "reports_update_pelapor_waiting"
  on public.reports
  for update
  to authenticated
  using (
    public.current_user_role() = 'pelapor'
    and auth.uid() = user_id
    and status = 'Menunggu'
  )
  with check (
    public.current_user_role() = 'pelapor'
    and auth.uid() = user_id
    and status = 'Menunggu'
    and admin_note is null
  );

-- d. 'pelapor' hanya dapat menghapus laporannya sendiri jika status masih 'Menunggu'
create policy "reports_delete_pelapor_waiting"
  on public.reports
  for delete
  to authenticated
  using (
    public.current_user_role() = 'pelapor'
    and auth.uid() = user_id
    and status = 'Menunggu'
  );

-- e. Hanya 'petugas' yang dapat mengubah laporan (update status & admin_note wajib isi)
create policy "reports_update_petugas"
  on public.reports
  for update
  to authenticated
  using (public.current_user_role() = 'petugas')
  with check (
    public.current_user_role() = 'petugas'
    and status in ('Menunggu', 'Diproses', 'Selesai')
    and nullif(trim(coalesce(admin_note, '')), '') is not null
  );

-- 5. Supabase Storage bucket & RLS untuk foto laporan
insert into storage.buckets (id, name, public)
values ('report-photos', 'report-photos', true)
on conflict (id) do nothing;

create policy "report_photos_select_authenticated"
  on storage.objects
  for select
  to authenticated
  using (bucket_id = 'report-photos');

create policy "report_photos_insert_pelapor_own_folder"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'report-photos'
    and public.current_user_role() = 'pelapor'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "report_photos_delete_pelapor_own_folder"
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'report-photos'
    and public.current_user_role() = 'pelapor'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
