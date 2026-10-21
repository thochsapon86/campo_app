# Campo

Campo เป็นแอปโซเชียลสำหรับอาจารย์และนักศึกษามหาวิทยาลัยเทคโนโลยีราชมงคลธัญบุรี (RMUTT) พัฒนาด้วย Flutter และ Supabase ผู้ใช้สามารถสร้างโพสต์ แสดงความคิดเห็น ติดต่อกันแบบแชตส่วนตัว และเข้าร่วมกลุ่มวิชาได้ในแอปเดียว

## ฟีเจอร์ที่มีในปัจจุบัน

- สมัครสมาชิก เข้าสู่ระบบ และออกจากระบบด้วยอีเมลและรหัสผ่าน
- ฟีดโพสต์เรียงตามเวลา
- สร้าง แก้ไข และลบโพสต์ของตัวเอง
- แนบรูปภาพในโพสต์ได้สูงสุด 4 รูป หรือเลือกวิดีโอสั้น 1 ไฟล์ต่อโพสต์
- กดรีแอคชันและดูว่าใครรีแอคชันโพสต์
- แสดงความคิดเห็น พร้อมแนบรูปภาพ GIF หรือวิดีโอ
- ค้นหาผู้ใช้ ดูโปรไฟล์ ติดตาม/เลิกติดตาม และดูรายชื่อผู้ติดตาม
- ค้นหาโพสต์ด้วยแฮชแท็ก เช่น `#กิจกรรม` และแตะแฮชแท็กในโพสต์เพื่อเปิดหน้ารวมโพสต์ของแท็กนั้น
- แก้ไขโปรไฟล์และครอปรูปโปรไฟล์
- แชตส่วนตัวแบบ 1-1 ผ่าน Supabase Realtime
- ส่งข้อความ รูปภาพ GIF และวิดีโอในแชต
- สถานะอ่านแล้ว ป้ายข้อความที่ยังไม่อ่าน และตั้งชื่อเล่นในแชต
- แจ้งเตือนภายในแอปสำหรับรีแอคชัน คอมเมนต์ และการติดตาม
- สร้าง ค้นหา เข้าร่วม แก้ไข และออกจากกลุ่มวิชา
- ดูสมาชิกและโพสต์ภายในกลุ่ม
- รายงานโพสต์พร้อมเหตุผล
- เปลี่ยนธีม Light/Dark หรือใช้ธีมตามระบบ

## เทคโนโลยี

- Flutter / Dart
- Supabase: PostgreSQL, Authentication, Realtime และ Storage
- Riverpod สำหรับ state management
- GIPHY API สำหรับค้นหาและส่ง GIF
- `video_player` สำหรับเล่นวิดีโอที่แนบมา
- `image_picker` และ `crop_your_image` สำหรับเลือกและครอปรูปภาพ

## ข้อกำหนดก่อนติดตั้ง

- Flutter SDK ที่รองรับ Dart `3.13.1` ขึ้นไป
- Android Studio หรือ Xcode ตามแพลตฟอร์มที่ต้องการรัน
- บัญชี Supabase และโปรเจกต์ Supabase ที่มี schema หลักของ Campo อยู่แล้ว
- GIPHY API key หากต้องการใช้ฟีเจอร์ค้นหา GIF

ตรวจสอบการติดตั้ง Flutter ได้ด้วย:

```bash
flutter doctor
```

## ติดตั้งโปรเจกต์

1. Clone repository และเข้าโฟลเดอร์โปรเจกต์

   ```bash
   git clone <repository-url>
   cd campo
   ```

2. ติดตั้ง dependencies

   ```bash
   flutter pub get
   ```

3. สร้างไฟล์ `.env` ที่ root ของโปรเจกต์ โดยใช้ค่าของ Supabase project ของคุณ

   ```env
   SUPABASE_URL=https://your-project.supabase.co
   SUPABASE_ANON_KEY=your-publishable-or-anon-key
   GIPHY_API_KEY=your-giphy-api-key
   ```

   ใช้เฉพาะ publishable/anon key เท่านั้น ห้ามใส่ `service_role` หรือ secret key ในแอปและห้าม commit ไฟล์ `.env` ขึ้น repository

4. ตั้งค่า Supabase

   โปรเจกต์นี้เรียกใช้ตารางและฟังก์ชันหลัก เช่น `profiles`, `posts`, `comments`, `reactions`, `follows`, `notifications`, `groups`, `group_members`, `conversations`, `conversation_participants`, `messages` และ `reports` ดังนั้นต้องมี schema หลักและ RLS ของ Campo ใน Supabase ก่อนเริ่มใช้งาน

   repository นี้ไม่มีไฟล์ schema เริ่มต้นแบบรวมไฟล์เดียว หากเป็นการติดตั้งฐานข้อมูลใหม่ ให้ขอ schema หลักจากผู้ดูแลโปรเจกต์ก่อน แล้วรัน migration ที่มีอยู่ใน repository ตามลำดับ:

   - `supabase/migrations/20261020_chat_comment_media.sql` — เปิดการรองรับรูปภาพ GIF และวิดีโอใน bucket `post-media`
   - `supabase/migrations/20261020_peer_read_receipts.sql` — เพิ่มฟังก์ชันอ่านสถานะอ่านข้อความของคู่สนทนาอย่างปลอดภัย
   - `supabase/migrations/20261021_post_video_type.sql` — เพิ่มชนิดโพสต์ `video`

   สามารถรัน migration ผ่าน Supabase SQL Editor หรือ Supabase CLI ได้ โดยต้องตรวจสอบว่า bucket `post-media` และ policy ของ Storage ถูกสร้างไว้แล้ว

5. เปิดใช้งาน Realtime สำหรับตารางที่เกี่ยวข้องกับแชตและการแจ้งเตือนใน Supabase ตาม schema ของโปรเจกต์

6. รันแอป

   ```bash
   flutter run
   ```

## การใช้งานเบื้องต้น

1. เปิดแอปและสมัครสมาชิกด้วยอีเมลกับรหัสผ่าน
2. เข้าสู่ระบบเพื่อดูฟีดหลัก
3. สร้างโพสต์โดยกดปุ่มสร้างโพสต์ แล้วเลือกแนบรูปได้สูงสุด 4 รูป หรือเลือกวิดีโอสั้น 1 ไฟล์
4. แตะโพสต์เพื่อดูรายละเอียด รีแอคชัน แสดงความคิดเห็น หรือรายงานโพสต์
5. เปิดหน้าโปรไฟล์เพื่อแก้ไขข้อมูล ติดตามผู้ใช้ หรือเปิดหน้าตั้งค่า
6. เปิดหน้าแชตเพื่อเลือกผู้ใช้และเริ่มการสนทนา สามารถส่งข้อความ GIF รูปภาพ หรือวิดีโอได้
7. เปิดหน้ากลุ่มเพื่อค้นหา สร้าง หรือเข้าร่วมกลุ่มวิชา
8. เปิดหน้าแจ้งเตือนเพื่อดูและลบการแจ้งเตือนภายในแอป

## การจัดเก็บไฟล์และข้อจำกัด

- รูปภาพและไฟล์สื่อถูกจัดเก็บใน Supabase Storage bucket `post-media`
- รูปภาพจำกัดขนาดประมาณ 5 MB ต่อไฟล์
- วิดีโอจำกัดขนาดประมาณ 50 MB ต่อไฟล์
- โพสต์หนึ่งรายการเลือกได้อย่างใดอย่างหนึ่งระหว่างรูปภาพหลายรูปหรือวิดีโอหนึ่งไฟล์
- รองรับรูปภาพ JPEG, PNG, WebP, GIF และวิดีโอ MP4, MOV, M4V, WebM ตาม policy ของ Storage
- GIF จาก GIPHY จะถูกบันทึกเป็น URL ในข้อความ ไม่ได้อัปโหลดไฟล์ GIF เข้า Storage
- ไฟล์ใน Storage ที่ไม่ใช้งานแล้วอาจยังไม่ถูกลบโดยอัตโนมัติ
- โปรไฟล์ private ยังไม่ได้บังคับใช้เป็นระบบความเป็นส่วนตัวเต็มรูปแบบ
- การแจ้งเตือนในปัจจุบันเป็น in-app notification ยังไม่ใช่ push notification
- รายงานโพสต์ถูกบันทึกในตาราง `reports` ผู้ดูแลสามารถตรวจสอบได้จาก Supabase Dashboard

## โครงสร้างโปรเจกต์

```text
lib/
├── core/                 theme และ utility กลาง
├── data/                 repository กลาง เช่น Storage และ GIPHY
├── features/
│   ├── auth/             สมัครสมาชิกและเข้าสู่ระบบ
│   ├── feed/             ฟีดหลักและโพสต์
│   ├── post/             โพสต์ คอมเมนต์ และรีแอคชัน
│   ├── profile/          โปรไฟล์ การติดตาม และรายชื่อผู้ใช้
│   ├── search/           ค้นหาผู้ใช้
│   ├── chat/             แชตส่วนตัวและการตั้งค่าแชต
│   ├── notifications/    การแจ้งเตือน
│   ├── group_page/       กลุ่มวิชา
│   ├── report/           การรายงานโพสต์
│   ├── settings/         การตั้งค่าแอป
│   └── shell/            โครงหน้าหลักและ navigation
└── shared_widgets/       widget ที่ใช้ร่วมกัน เช่น รูปภาพ สื่อ และ GIF

supabase/
└── migrations/           migration สำหรับฟีเจอร์สื่อและ read receipts
```

แต่ละ feature แบ่งเป็นชั้น `data`, `application` และ `presentation` ตามความเหมาะสม โดยใช้ Riverpod เชื่อม state กับ repository ที่ติดต่อ Supabase

## คำสั่งที่ใช้บ่อย

```bash
# ติดตั้ง package
flutter pub get

# ตรวจโค้ด
flutter analyze

# รันการทดสอบ
flutter test

# สร้าง APK สำหรับ Android
flutter build apk --release
```

ไฟล์ APK จะอยู่ที่ `build/app/outputs/flutter-apk/app-release.apk`

## ความปลอดภัย

- เปิดใช้ Row Level Security (RLS) กับตาราง Supabase ทุกตาราง
- ใช้ policy ควบคุมสิทธิ์การอ่านและแก้ไขข้อมูลที่ฝั่งฐานข้อมูล ไม่พึ่งการซ่อนปุ่มใน UI เพียงอย่างเดียว
- ห้ามใช้ `service_role` key ในแอปมือถือ
- ตรวจสอบ policy ของ Storage ให้จำกัดสิทธิ์การอัปโหลดและอ่านไฟล์ตามผู้ใช้จริง
- ฟังก์ชันที่คืนข้อมูลแชตหรือ read receipt ควรใช้ `security definer` และจำกัดสิทธิ์ตามสมาชิกของห้องสนทนา

## สถานะการทดสอบ

โปรเจกต์มีการตรวจด้วย `flutter analyze` เป็นหลัก ปัจจุบันยังไม่มีชุด automated test ครบถ้วนสำหรับทุกฟีเจอร์ จึงควรทดสอบการสมัครสมาชิก การอัปโหลดสื่อ แชต Realtime การแจ้งเตือน และ RLS บน Supabase ก่อน deploy จริง
