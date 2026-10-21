-- Allow short video posts to use the existing posts.type column.
-- The application stores the uploaded video URL in posts.media_urls.
do $$
begin
  if exists (
    select 1
    from pg_type
    where typname = 'post_type'
  ) then
    alter type public.post_type add value if not exists 'video';
  end if;
end
$$;
