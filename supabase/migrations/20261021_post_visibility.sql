-- เพิ่มค่า friends ให้ enum เดิมของระบบการมองเห็นโพสต์
-- โพสต์เดิมยังคงใช้ค่า public/private ตาม schema เดิม
alter type public.post_visibility add value if not exists 'friends';
