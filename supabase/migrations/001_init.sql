-- =============================================================
-- KosFinder v1 — Initial migration
-- Tabel `kos` + Row Level Security policies
-- =============================================================

-- 1. Buat tabel kos
create table public.kos (
  id           uuid primary key default gen_random_uuid(),
  owner_id     uuid not null references auth.users(id) on delete cascade,
  nama         text not null,
  area         text not null,
  harga        integer not null check (harga >= 0),
  jumlah_kamar integer not null check (jumlah_kamar >= 0),
  fasilitas    text[] not null default '{}',
  deskripsi    text not null default '',
  no_whatsapp  text not null,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- 2. Index untuk pencarian area (case-insensitive) dan filter harga
create index idx_kos_area  on public.kos using btree (lower(area));
create index idx_kos_harga on public.kos using btree (harga);

-- 3. Aktifkan RLS
alter table public.kos enable row level security;

-- 4. Policy: SELECT — semua orang boleh melihat (anon + authenticated)
create policy "Semua orang boleh melihat kos"
  on public.kos
  for select
  using (true);

-- 5. Policy: INSERT — hanya user yang login, owner_id harus sama dengan user
create policy "Pemilik boleh menambah kos miliknya"
  on public.kos
  for insert
  with check (auth.uid() = owner_id);

-- 6. Policy: UPDATE — hanya pemilik listing tersebut
create policy "Pemilik boleh mengubah kos miliknya"
  on public.kos
  for update
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

-- 7. Policy: DELETE — hanya pemilik listing tersebut
create policy "Pemilik boleh menghapus kos miliknya"
  on public.kos
  for delete
  using (auth.uid() = owner_id);

-- 8. Trigger: otomatis update kolom updated_at saat row diubah
create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger trg_kos_updated_at
  before update on public.kos
  for each row
  execute function public.set_updated_at();
