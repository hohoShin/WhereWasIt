-- WhereWasIt v1.2 Phase A: 동기화 스키마
-- Supabase SQL Editor에 붙여넣거나 `supabase db push`로 적용

create extension if not exists moddatetime schema extensions;

-- ---------------------------------------------------------------
-- 테이블
-- ---------------------------------------------------------------

create table public.locations (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.containers (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  location_id uuid references public.locations(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.items (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  location_id uuid references public.locations(id) on delete cascade,
  container_id uuid references public.containers(id) on delete set null,
  name text not null,
  item_description text,
  photo_path text,
  category text,
  tags text[] not null default '{}',
  purchased_at timestamptz,
  price numeric,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- 동기화 커서(updated_at > :cursor) 조회용 인덱스
create index locations_user_updated_idx on public.locations (user_id, updated_at);
create index containers_user_updated_idx on public.containers (user_id, updated_at);
create index items_user_updated_idx on public.items (user_id, updated_at);

-- updated_at 자동 갱신 (UPDATE 시 서버 시각으로 세팅 → 다른 기기의 pull 커서가 감지)
create trigger locations_set_updated_at before update on public.locations
  for each row execute procedure extensions.moddatetime(updated_at);
create trigger containers_set_updated_at before update on public.containers
  for each row execute procedure extensions.moddatetime(updated_at);
create trigger items_set_updated_at before update on public.items
  for each row execute procedure extensions.moddatetime(updated_at);

-- ---------------------------------------------------------------
-- RLS: 본인 데이터만 접근 가능
-- ---------------------------------------------------------------

alter table public.locations enable row level security;
alter table public.containers enable row level security;
alter table public.items enable row level security;

create policy "locations_select_own" on public.locations
  for select to authenticated using ( (select auth.uid()) = user_id );
create policy "locations_insert_own" on public.locations
  for insert to authenticated with check ( (select auth.uid()) = user_id );
create policy "locations_update_own" on public.locations
  for update to authenticated using ( (select auth.uid()) = user_id );
create policy "locations_delete_own" on public.locations
  for delete to authenticated using ( (select auth.uid()) = user_id );

create policy "containers_select_own" on public.containers
  for select to authenticated using ( (select auth.uid()) = user_id );
create policy "containers_insert_own" on public.containers
  for insert to authenticated with check ( (select auth.uid()) = user_id );
create policy "containers_update_own" on public.containers
  for update to authenticated using ( (select auth.uid()) = user_id );
create policy "containers_delete_own" on public.containers
  for delete to authenticated using ( (select auth.uid()) = user_id );

create policy "items_select_own" on public.items
  for select to authenticated using ( (select auth.uid()) = user_id );
create policy "items_insert_own" on public.items
  for insert to authenticated with check ( (select auth.uid()) = user_id );
create policy "items_update_own" on public.items
  for update to authenticated using ( (select auth.uid()) = user_id );
create policy "items_delete_own" on public.items
  for delete to authenticated using ( (select auth.uid()) = user_id );

-- ---------------------------------------------------------------
-- Storage: 물건 사진 (사용자별 폴더 격리: <user_id>/<파일명>.jpg)
-- ---------------------------------------------------------------

insert into storage.buckets (id, name, public)
values ('item-photos', 'item-photos', false);

create policy "photos_user_folder_select" on storage.objects
  for select to authenticated
  using ( bucket_id = 'item-photos'
          and (storage.foldername(name))[1] = (select auth.jwt()->>'sub') );

create policy "photos_user_folder_insert" on storage.objects
  for insert to authenticated
  with check ( bucket_id = 'item-photos'
          and (storage.foldername(name))[1] = (select auth.jwt()->>'sub') );

create policy "photos_user_folder_update" on storage.objects
  for update to authenticated
  using ( bucket_id = 'item-photos'
          and (storage.foldername(name))[1] = (select auth.jwt()->>'sub') );

create policy "photos_user_folder_delete" on storage.objects
  for delete to authenticated
  using ( bucket_id = 'item-photos'
          and (storage.foldername(name))[1] = (select auth.jwt()->>'sub') );
