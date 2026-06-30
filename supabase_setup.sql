-- ============================================================
-- FileVault Database Setup
-- Run this entire file in Supabase SQL Editor (Project > SQL Editor > New Query)
-- ============================================================

-- 1. Table to store file metadata
create table if not exists public.files (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  file_name text not null,
  storage_path text not null,
  file_size bigint not null,
  mime_type text,
  created_at timestamptz not null default now()
);

alter table public.files enable row level security;

-- Users can only see/manage their own files
create policy "Users can view their own files"
  on public.files for select
  using (auth.uid() = user_id);

create policy "Users can insert their own files"
  on public.files for insert
  with check (auth.uid() = user_id);

create policy "Users can delete their own files"
  on public.files for delete
  using (auth.uid() = user_id);

-- 2. Table for shareable links
create table if not exists public.shares (
  id uuid primary key default gen_random_uuid(),
  file_id uuid not null references public.files(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  token text not null unique default encode(gen_random_bytes(16), 'hex'),
  expires_at timestamptz, -- null = never expires
  created_at timestamptz not null default now()
);

alter table public.shares enable row level security;

create policy "Users can view their own shares"
  on public.shares for select
  using (auth.uid() = user_id);

create policy "Users can create their own shares"
  on public.shares for insert
  with check (auth.uid() = user_id);

create policy "Users can delete their own shares"
  on public.shares for delete
  using (auth.uid() = user_id);

-- 3. Storage bucket for actual file bytes (private; accessed via signed URLs)
insert into storage.buckets (id, name, public)
values ('user-files', 'user-files', false)
on conflict (id) do nothing;

-- Storage policies: users can only access files inside their own folder (user_id/...)
create policy "Users can upload to their own folder"
  on storage.objects for insert
  with check (
    bucket_id = 'user-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "Users can view their own files in storage"
  on storage.objects for select
  using (
    bucket_id = 'user-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "Users can delete their own files in storage"
  on storage.objects for delete
  using (
    bucket_id = 'user-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- 4. Public RPC so anonymous visitors can resolve a share token
-- (RLS on `files`/`shares` blocks direct anon reads, so this function
-- runs with elevated privileges to look up just the one shared file.)
create or replace function public.get_shared_file(share_token text)
returns table (
  file_name text,
  storage_path text,
  file_size bigint,
  mime_type text
)
language plpgsql
security definer
set search_path = public
as $$
begin
  return query
    select f.file_name, f.storage_path, f.file_size, f.mime_type
    from shares s
    join files f on f.id = s.file_id
    where s.token = share_token
      and (s.expires_at is null or s.expires_at > now());
end;
$$;

grant execute on function public.get_shared_file(text) to anon, authenticated;

-- 5. Allow anon role to read objects in the storage bucket via signed URLs.
-- Signed URLs (createSignedUrl) bypass row-level storage policies by design,
-- so no extra storage.objects policy is required for anonymous downloads —
-- the signed URL itself is the authorization token.

-- Done. After running this, go to Authentication > Providers and make sure
-- Email provider is enabled (it is by default).
