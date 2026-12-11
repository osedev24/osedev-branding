create table if not exists public.portfolio_projects (
  slug text primary key check (slug ~ '^[a-z0-9-]+$'),
  name text not null,
  kind text not null default '',
  services text not null default '',
  image text not null default '',
  descriptor text not null default '',
  challenge text not null default '',
  approach text not null default '',
  solution text not null default '',
  result text not null default '',
  tags text[] not null default '{}',
  live_url text not null default '',
  demo_url text not null default '',
  published boolean not null default false,
  featured boolean not null default false,
  sort_order integer not null default 0,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id)
);

alter table public.portfolio_projects enable row level security;
grant select on public.portfolio_projects to anon, authenticated;
grant insert, update, delete on public.portfolio_projects to authenticated;

drop policy if exists "Public can read published projects" on public.portfolio_projects;
create policy "Public can read published projects"
on public.portfolio_projects for select
to anon
using (published);

drop policy if exists "Admins can read all projects" on public.portfolio_projects;
create policy "Admins can read all projects"
on public.portfolio_projects for select
to authenticated
using (published or public.is_admin());

drop policy if exists "Admins can create projects" on public.portfolio_projects;
create policy "Admins can create projects"
on public.portfolio_projects for insert
to authenticated
with check (public.is_admin() and updated_by = auth.uid());

drop policy if exists "Admins can update projects" on public.portfolio_projects;
create policy "Admins can update projects"
on public.portfolio_projects for update
to authenticated
using (public.is_admin())
with check (public.is_admin() and updated_by = auth.uid());

drop policy if exists "Admins can delete projects" on public.portfolio_projects;
create policy "Admins can delete projects"
on public.portfolio_projects for delete
to authenticated
using (public.is_admin());

-- Move existing projects out of the shared website document without replacing
-- any project that has already been created in the new table.
insert into public.portfolio_projects (
  slug, name, kind, services, image, descriptor, challenge, approach,
  solution, result, tags, live_url, demo_url, published, featured, sort_order
)
select
  project->>'slug',
  coalesce(project->>'name', ''),
  coalesce(project->>'kind', ''),
  coalesce(project->>'services', ''),
  coalesce(project->>'image', ''),
  coalesce(project->>'descriptor', ''),
  coalesce(project->>'challenge', ''),
  coalesce(project->>'approach', ''),
  coalesce(project->>'solution', ''),
  coalesce(project->>'result', ''),
  array(select jsonb_array_elements_text(coalesce(project->'tags', '[]'::jsonb))),
  coalesce(project->>'liveUrl', ''),
  coalesce(project->>'demoUrl', ''),
  coalesce((project->>'published')::boolean, false),
  coalesce((project->>'featured')::boolean, false),
  ordinality::integer - 1
from public.site_content content
cross join lateral jsonb_array_elements(coalesce(content.payload->'projects', '[]'::jsonb)) with ordinality as items(project, ordinality)
where content.id = 'default'
  and nullif(project->>'slug', '') is not null
on conflict (slug) do nothing;

-- Keep the website document focused on copy and section settings.
update public.site_content
set payload = payload - 'projects'
where payload ? 'projects';

create or replace function public.get_public_content()
returns jsonb
language sql
security definer
set search_path = public
stable
as $$
  select payload - 'projects'
  from public.site_content
  where id = 'default';
$$;

revoke all on function public.get_public_content() from public;
grant execute on function public.get_public_content() to anon, authenticated;
