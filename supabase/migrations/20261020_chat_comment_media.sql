-- Allow chat and comment attachments in the existing public media bucket.
-- Existing post uploads remain limited to 5 MB by StorageRepository.
update storage.buckets
set file_size_limit = 52428800,
    allowed_mime_types = array[
      'image/jpeg',
      'image/png',
      'image/webp',
      'image/gif',
      'video/mp4',
      'video/quicktime',
      'video/x-m4v',
      'video/webm'
    ]::text[]
where id = 'post-media';
