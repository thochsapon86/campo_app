# Campo

Campo คือแอปเครือข่ายสังคมสำหรับนักศึกษา อาจารย์ และบุคลากรของ RMUTT พัฒนาด้วย Flutter และใช้ Supabase เป็นระบบหลังบ้าน

## ความสามารถปัจจุบัน

- สมัครสมาชิก เข้าสู่ระบบ ออกจากระบบ ลืมรหัสผ่าน และตั้งรหัสผ่านใหม่
- เปลี่ยนอีเมลโดยยืนยันผ่านอีเมล และแก้ไขข้อมูลโปรไฟล์
- ค้นหาผู้ใช้ด้วยชื่อหรือ username และดูโปรไฟล์
- ติดตาม/เลิกติดตาม และส่ง รับ ปฏิเสธ หรือยกเลิกคำขอเป็นเพื่อน รวมถึงลบเพื่อน
- ฟีดโพสต์พร้อมแสดงสถานะความสัมพันธ์ และจำกัดการมองเห็นโพสต์เป็นสาธารณะ เพื่อน หรือส่วนตัว
- สร้าง แก้ไข และลบโพสต์ข้อความ รูปภาพ (สูงสุด 4 รูป) หรือวิดีโอ (1 ไฟล์)
- รีแอคชันโพสต์ 7 แบบ: like, love, haha, wow, sad, angry และ dislike
- คอมเมนต์พร้อมแนบรูป วิดีโอ หรือ GIF จาก GIPHY
- ค้นหาผู้ใช้และแฮชแท็กจากช่องเดียว แตะแฮชแท็กในโพสต์เพื่อเปิดผลค้นหา
- แชตส่วนตัวแบบ 1 ต่อ 1 ส่งข้อความ รูปภาพ วิดีโอ และ GIF พร้อมสถานะอ่านแล้วและตั้งชื่อเล่นให้อีกฝ่าย
- สร้าง แก้ไข ค้นหา เข้าร่วม ออกจาก และลบกลุ่ม พร้อมโพสต์ในกลุ่ม
- รายงานโพสต์ และดูการแจ้งเตือนในแอปสำหรับการติดตาม รีแอคชัน คอมเมนต์ และคำขอเป็นเพื่อน
- ซิงก์ข้อความแชตด้วย Supabase Realtime และซิงก์การแจ้งเตือนด้วย Realtime พร้อมรอบตรวจสำรองทุก 20 วินาที
- รองรับธีมสว่างและมืดตามการตั้งค่าระบบ

แฮชแท็กปัจจุบันเป็นข้อความใน `posts.content` เช่น `#กิจกรรม` แอปค้นหาจากข้อความโพสต์โดยตรง ไม่ได้อ่านหรือเขียน `posts.tags` และไม่จำเป็นต้องเพิ่มคอลัมน์ `tags` ใน `posts` เพื่อใช้การค้นหาแบบนี้ ตาราง `tags`/`post_tags` ในฐานข้อมูลที่มีอยู่ไม่ถูกเรียกใช้โดย Flutter client ปัจจุบัน

## เทคโนโลยี

- Flutter และ Dart (`pubspec.yaml` กำหนด Dart SDK `^3.13.1`)
- Riverpod สำหรับจัดการ state
- Supabase Auth, PostgreSQL, Realtime และ Storage
- `image_picker` สำหรับเลือกรูปและวิดีโอ, `video_player` สำหรับเล่นวิดีโอ
- GIPHY API สำหรับค้นหาและส่ง GIF
- `cached_network_image`, Google Fonts และ `crop_your_image` สำหรับส่วนติดต่อผู้ใช้และรูปภาพ

## เริ่มต้นใช้งาน

1. ติดตั้ง Flutter SDK และตรวจสภาพแวดล้อมด้วย:

       flutter doctor

2. Clone โปรเจกต์และติดตั้ง dependencies:

       git clone <repository-url>
       cd campo_app
       flutter pub get

3. สร้างไฟล์ `.env` ที่ root ของโปรเจกต์:

       SUPABASE_URL=https://your-project.supabase.co
       SUPABASE_ANON_KEY=your-publishable-or-anon-key
       GIPHY_API_KEY=your-giphy-api-key

   แอปโหลด `.env` ตอนเริ่มทำงาน จึงต้อง restart แอปหลังแก้ไฟล์ ใช้ Supabase publishable/anon key ใน client เท่านั้น ห้ามใส่ `service_role` หรือ secret key และห้าม commit `.env`

4. เตรียม Supabase project ตาม schema ที่แอปใช้งาน โดยต้องมีตารางหลัก `profiles`, `posts`, `comments`, `reactions`, `follows`, `friend_requests`, `groups`, `group_members`, `notifications`, `reports`, `conversations`, `conversation_participants` และ `messages` พร้อม foreign keys, enum values, triggers และ Row Level Security policies ที่ตรงกับการใช้งาน

   แอปเรียก PostgreSQL functions ต่อไปนี้สำหรับแชต จึงต้องสร้าง function เหล่านี้ใน Supabase ด้วย:

   - `get_or_create_conversation(other_user_id)` เปิดหรือสร้างห้องคุยส่วนตัว
   - `get_my_conversations()` โหลดรายการห้องของผู้ใช้และข้อมูลข้อความล่าสุด
   - `get_peer_last_read_at(p_conversation_id)` อ่านเวลาอ่านล่าสุดของอีกฝ่าย

   เปิด Supabase Realtime ให้ตาราง `messages` และ `notifications` ด้วย นโยบาย Storage ต้องอนุญาตให้อัปโหลด/อ่านไฟล์ตาม bucket ที่แอปใช้ (`avatars` และ `post-media`) และตรวจสิทธิ์จาก user ID

   Repository นี้ไม่มีไฟล์ migration SQL สำหรับสร้าง schema ให้รันอัตโนมัติ ให้จัดการ schema, functions, triggers, RLS และ Storage policies ใน Supabase project เอง ตรวจให้ enum `post_visibility` มีค่า `public`, `friends`, `private`; enum สำหรับโพสต์ต้องรองรับ `text`, `image`, `video`; และ reaction ต้องรองรับ `like`, `love`, `haha`, `wow`, `sad`, `angry`, `dislike`

5. ตั้งค่า Authentication > URL Configuration ใน Supabase สำหรับ reset password:

   - Site URL ใช้ URL หลักของเว็บแอป
   - เพิ่ม redirect URL ของเว็บ เช่น `http://localhost:xxxxx/reset-password` สำหรับทดสอบ หรือ URL เว็บจริง
   - เพิ่ม deep link `campo://reset-password` สำหรับ Android/iOS

   อย่าตั้ง `campo://reset-password` เป็น Site URL เพราะ browser ไม่มีหน้าเว็บรองรับ URL นี้

6. เริ่มแอป:

       flutter run

## การทดสอบ

มี unit tests สำหรับ model และ helper บางส่วนใน `test/` ครอบคลุมแชต คอมเมนต์/สื่อ โพสต์ โปรไฟล์/กลุ่ม และรีแอคชัน ยังไม่มี widget tests หรือ integration tests ที่ทดสอบการเชื่อมกับ Supabase จริง

รันชุดทดสอบและตรวจ static analysis ด้วย:

    flutter test
    flutter analyze

ทดสอบ flow ที่ต้องใช้ Supabase ด้วยบัญชีทดสอบอย่างน้อย 2 บัญชี:

1. ส่งคำขอเป็นเพื่อนจากบัญชี A ไป B แล้วรับ ปฏิเสธ และทดสอบลบเพื่อน
2. สร้างโพสต์ที่ตั้ง visibility แต่ละแบบ แล้วตรวจว่าผู้ใช้ที่ไม่มีสิทธิ์ไม่เห็นโพสต์
3. สร้างโพสต์ที่มี `#แท็ก` แล้วค้นหาจากช่องค้นหารวม และแตะแฮชแท็กบนโพสต์
4. สร้างกลุ่ม ทดสอบเข้าร่วม/ออกจากกลุ่ม และโพสต์ภายในกลุ่ม
5. ส่งข้อความและสื่อในแชต ตรวจสถานะยังไม่อ่าน/อ่านแล้วและการอัปเดต Realtime
6. กดรีแอคชัน คอมเมนต์ แนบสื่อ และตรวจรายการแจ้งเตือน

## ข้อจำกัดสื่อ

- โพสต์แนบรูปได้สูงสุด 4 รูป หรือวิดีโอ 1 ไฟล์
- รูปและไฟล์ภาพแนบสูงสุด 5 MB ต่อไฟล์; วิดีโอสูงสุด 50 MB ต่อไฟล์
- รูปแบบภาพที่ Storage รองรับ: JPEG, PNG, WebP และ GIF
- รูปแบบวิดีโอที่ Storage รองรับ: MP4, MOV, M4V และ WebM (การเลือก/เล่นขึ้นกับความสามารถของแพลตฟอร์ม)
- GIF จาก GIPHY จัดเก็บเป็น URL; ไม่อัปโหลดเข้า Supabase Storage

## โครงสร้างโปรเจกต์

    lib/
    ├── core/                  ธีมและ utility กลาง
    ├── data/                  Storage และ GIPHY repositories
    ├── features/              auth, feed, post, profile, search, chat,
    │                           group_page, notifications, report, settings, shell
    └── shared_widgets/        widget ที่ใช้ซ้ำ เช่น avatar, สื่อ และ hashtag
    test/                       unit tests ของ model/helper
    supabase/migrations/        ตำแหน่ง migration (ปัจจุบันไม่มีไฟล์ SQL)

## สิ่งที่ยังไม่มีหรือควรพัฒนาต่อ

- Push notifications เมื่อปิดแอป (ปัจจุบันเป็น in-app notifications)
- หน้า admin สำหรับตรวจสอบและจัดการรายงาน
- แจ้งผู้ส่งเมื่อคำขอเป็นเพื่อนของตนได้รับการยอมรับ
- Widget/integration tests สำหรับ Auth, ฟีด, เพื่อน, กลุ่ม และแชต
- Pagination สำหรับฟีด คอมเมนต์ แชต และการแจ้งเตือน
- ระบบบล็อกผู้ใช้และตัวเลือกความเป็นส่วนตัวเพิ่มเติม

## ความปลอดภัย

- เปิด Row Level Security สำหรับตารางที่ client เข้าถึง และกำหนด policy ให้ตรวจสิทธิ์ที่ฐานข้อมูล
- อย่าพึ่งการซ่อนปุ่มใน UI เป็นมาตรการควบคุมสิทธิ์
- ห้ามใส่ Supabase `service_role`/secret key ในแอปหรือ repository
- ตรวจ Storage policies สำหรับ bucket `avatars` และ `post-media`
- GIPHY key เป็น public API key ที่ฝังใน client ได้ตามข้อกำหนดของ GIPHY; ห้ามใช้ secret key
