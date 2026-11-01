# Campo

> คู่มืออธิบายโครงสร้างโค้ด หน้าที่ของแต่ละโฟลเดอร์ และ library ที่ใช้ อ่านได้ที่ [docs/code-guide.md](docs/code-guide.md)

Campo คือแอป Social Network สำหรับนักศึกษา อาจารย์ และบุคลากรของ RMUTT พัฒนาด้วย Flutter และใช้ Supabase เป็นระบบหลังบ้าน

## ฟีเจอร์ปัจจุบัน

- สมัครสมาชิก เข้าสู่ระบบ แก้ไขโปรไฟล์ และเปลี่ยนรูปโปรไฟล์
- ลืมรหัสผ่าน ส่งลิงก์รีเซ็ตทางอีเมล และตั้งรหัสผ่านใหม่ในแอป
- โปรไฟล์สาธารณะและการค้นหาผู้ใช้จากชื่อหรือ username
- ติดตามและเลิกติดตามผู้ใช้
- แอดเพื่อน รับคำขอ ปฏิเสธคำขอ ยกเลิกคำขอ และลบเพื่อน
- หน้าคำขอเป็นเพื่อน พร้อมปุ่มรับหรือปฏิเสธ และแจ้งเตือนคำขอใหม่
- ฟีดเรียงโพสต์จากใหม่ไปเก่า พร้อมแสดงสถานะความสัมพันธ์กับเจ้าของโพสต์
- สร้าง แก้ไข และลบโพสต์ข้อความ รูปภาพ และวิดีโอสั้น
- กำหนดการมองเห็นโพสต์เป็นสาธารณะ เพื่อน หรือส่วนตัว รวมถึงแก้ไขโพสต์เก่าได้
- กดถูกใจ ไม่ถูกใจ และรีแอคชัน emoji พร้อมตัวเลขสรุปรีแอคชัน
- แสดงความคิดเห็นพร้อม emoji, GIF จาก GIPHY, รูปภาพ และวิดีโอสั้น
- ค้นหาและกด hashtag เพื่อดูโพสต์ทั้งหมดที่ใช้ hashtag นั้น
- แชตแบบ 1 ต่อ 1 ส่งข้อความ รูปภาพ GIF และวิดีโอ
- สร้าง แก้ไข เข้าร่วม ออกจาก และลบกลุ่ม พร้อมฟีดภายในกลุ่ม
- รายงานโพสต์ที่ไม่เหมาะสม
- แจ้งเตือนการติดตาม รีแอคชัน คอมเมนต์ และคำขอเป็นเพื่อนแบบ in-app
- รองรับธีมสว่างและมืด

## เทคโนโลยี

- Flutter / Dart
- Riverpod สำหรับจัดการ state
- Supabase Auth, PostgreSQL, Realtime และ Storage
- video_player สำหรับเล่นวิดีโอสั้น
- image_picker สำหรับเลือกรูปภาพและวิดีโอ
- GIPHY API สำหรับค้นหา GIF

## การติดตั้ง

1. ติดตั้ง Flutter SDK และ Dart 3.13.1 ขึ้นไป แล้วตรวจสอบด้วย flutter doctor
2. Clone โปรเจคและติดตั้งแพ็กเกจ:

       git clone <repository-url>
       cd campo
       flutter pub get

3. สร้างไฟล์ .env ที่ root:

       SUPABASE_URL=https://your-project.supabase.co
       SUPABASE_ANON_KEY=your-publishable-or-anon-key
       GIPHY_API_KEY=your-giphy-api-key

   ห้ามใช้ service_role key ในแอปมือถือ และห้าม commit ไฟล์ .env

   สำหรับระบบลืมรหัสผ่าน ให้ตั้ง Site URL เป็น URL ปกติของเว็บ/โปรเจคเดิม และเพิ่ม redirect URL ให้ตรงกับแพลตฟอร์มที่ใช้:

   - Flutter Web: `https://โดเมนของคุณ/reset-password` (ถ้าทดสอบในเครื่องให้ใช้ URL เช่น `http://localhost:xxxxx/reset-password`)
   - Android/iOS: `campo://reset-password`

   เพิ่ม URL เหล่านี้ใน Authentication > URL Configuration > Redirect URLs ของ Supabase โดยระบบจะเลือก URL ของเว็บอัตโนมัติเมื่อรันบน browser และเลือก deep link เมื่อรันบนมือถือ ห้ามใช้ `campo://reset-password` เป็น Site URL เพราะ browser จะไม่มีหน้าเว็บรองรับ URL นี้

4. ตั้งค่า Supabase ให้มีตารางและ policy ที่แอปใช้ เช่น profiles, posts, comments, reactions, follows, friend_requests, notifications, groups, group_members, conversations, conversation_participants, messages และ reports

   ตาราง friend_requests ต้องให้ผู้ใช้เห็นคำขอที่ตนส่งหรือได้รับ และผู้รับเปลี่ยนสถานะเป็น accepted ได้ ต้องมี trigger สร้าง notification ที่มี type = 'friend_request' เมื่อมีคำขอใหม่ หาก notifications.type เป็น text/varchar ไม่ต้องสร้าง enum public.notification_type

   หากใช้ enum post_visibility ต้องมีค่า friends:

       ALTER TYPE public.post_visibility
       ADD VALUE IF NOT EXISTS 'friends';

   โปรเจคนี้ไม่มีโฟลเดอร์ migration ของ Supabase แล้ว ให้จัดการ schema และ policy ผ่าน Supabase project เอง

5. รันแอปด้วย flutter run

## ฟีเจอร์และวิธีใช้งาน

- ฟีด: ดูโพสต์เรียงใหม่ไปเก่า สร้าง/แก้ไข/ลบโพสต์ข้อความ รูปภาพ หรือวิดีโอสั้น และเลือกการมองเห็นเป็นสาธารณะ เพื่อน หรือส่วนตัว
- โซเชียล: ติดตาม/เลิกติดตาม แอดเพื่อน รับ/ปฏิเสธ/ยกเลิกคำขอ และลบเพื่อน โดยสถานะจะแสดงในฟีด
- การโต้ตอบ: กดถูกใจ ไม่ถูกใจ รีแอคชัน emoji แสดงความคิดเห็น แนบ emoji, GIF, รูปภาพ และวิดีโอสั้น
- การค้นหา: ค้นหาผู้ใช้และ hashtag ในช่องเดียว และแตะ hashtag เพื่อดูโพสต์ที่เกี่ยวข้อง
- แชต: สนทนาแบบ 1 ต่อ 1 พร้อมส่งข้อความ รูปภาพ GIF และวิดีโอ
- กลุ่ม: สร้าง แก้ไข เข้าร่วม ออกจาก และลบกลุ่ม พร้อมฟีดภายในกลุ่ม
- การแจ้งเตือน: ติดตาม รีแอคชัน คอมเมนต์ และคำขอเป็นเพื่อนแบบ in-app

## ระบบที่ยังขาดหรือควรพัฒนาต่อ

- Push Notification สำหรับแจ้งเตือนแม้ไม่ได้เปิดแอป
- หน้าผู้ดูแลระบบสำหรับตรวจสอบและจัดการรายงานโพสต์
- แจ้งเตือนผู้ส่งเมื่อคำขอเป็นเพื่อนถูกยอมรับ
- Automated tests และ integration tests สำหรับ Auth, ฟีด, เพื่อน และแชต
- Pagination และการโหลดข้อมูลแบบต่อเนื่องสำหรับฟีด คอมเมนต์ แชต และแจ้งเตือน
- ระบบบล็อกผู้ใช้และตัวเลือกความเป็นส่วนตัวเพิ่มเติม
- การตรวจสอบ/ลด warning และ deprecated API จาก flutter analyze

## ข้อจำกัดสื่อ

- รูปภาพสูงสุด 4 รูปต่อโพสต์ และวิดีโอสั้น 1 ไฟล์ต่อโพสต์
- รูปภาพประมาณไม่เกิน 5 MB และวิดีโอประมาณไม่เกิน 50 MB ต่อไฟล์
- รองรับ JPEG, PNG, WebP, GIF, MP4, MOV, M4V และ WebM ตาม Storage policy
- GIF จาก GIPHY เก็บเป็น URL ไม่ได้อัปโหลดเข้า Storage

## คำสั่งที่ใช้บ่อย

    flutter pub get
    flutter analyze
    flutter test
    flutter build apk --release

## แนวทางทดสอบฟีเจอร์เพื่อน

ใช้บัญชีทดสอบ 2 บัญชี:

1. บัญชี A เปิดโปรไฟล์ B แล้วกด แอดเพื่อน
2. ตรวจสอบว่าบัญชี B เห็นแจ้งเตือนและคำขอในหน้าคำขอเป็นเพื่อน
3. ทดสอบ รับคำขอ และตรวจสอบว่าทั้งสองบัญชีแสดงสถานะ เพื่อน
4. ทดสอบ ปฏิเสธคำขอ และตรวจสอบว่าคำขอหายไป
5. ทดสอบ ยกเลิกคำขอจากบัญชีผู้ส่ง ระบบต้องถามยืนยันก่อน และหลังยืนยันสถานะในฟีดต้องเปลี่ยนทันที

## โครงสร้างโปรเจค

    lib/
    ├── core/                  theme และ utility กลาง
    ├── data/                  repository และ service ที่ใช้ร่วมกัน
    ├── features/              auth, feed, post, profile, search, chat, groups และ reports
    └── shared_widgets/        widget ที่ใช้ซ้ำ เช่น avatar และตัวเลือกสื่อ

## ความปลอดภัย

- เปิด Row Level Security ให้ทุกตารางใน Supabase
- บังคับสิทธิ์การอ่านโพสต์และสิทธิ์แก้ไขที่ database policy ไม่ใช่เฉพาะ UI
- ห้ามใส่ service_role key ในแอป
- ตรวจสอบ Storage policy สำหรับการอัปโหลดและอ่านไฟล์
- การแจ้งเตือนปัจจุบันเป็น in-app notification ไม่ใช่ push notification
