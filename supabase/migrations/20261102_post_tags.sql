-- Store normalized hashtags extracted by the client from post content.
alter table public.posts
  add column if not exists tags text[] not null default '{}';

-- Backfill existing posts so tag search includes content created before this migration.
update public.posts
set tags = coalesce(
  (select array_agg(distinct lower(parts[1]))
   from regexp_matches(coalesce(content, ''), '#([^[:space:]#]+)', 'g') as matches(parts),
  '{}'
)
where cardinality(tags) = 0 and content like '%#%';

create index if not exists posts_tags_gin_idx on public.posts using gin (tags);
