insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'project-screenshots',
  'project-screenshots',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = true,
    file_size_limit = 5242880,
    allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "Admins can upload project screenshots" on storage.objects;
create policy "Admins can upload project screenshots"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'project-screenshots'
  and public.is_admin()
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "Admins can update project screenshots" on storage.objects;
create policy "Admins can update project screenshots"
on storage.objects for update
to authenticated
using (
  bucket_id = 'project-screenshots'
  and public.is_admin()
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'project-screenshots'
  and public.is_admin()
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "Admins can delete project screenshots" on storage.objects;
create policy "Admins can delete project screenshots"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'project-screenshots'
  and public.is_admin()
  and (storage.foldername(name))[1] = auth.uid()::text
);
