<!-- วางไฟล์นี้ที่ root ของโปรเจกต์ (ข้างๆ pubspec.yaml) -->
# Campo

โซเชียลเน็ตเวิร์กสำหรับอาจารย์และนักศึกษา มทร.ธัญบุรี (RMUTT) — โพสต์ รีแอค คอมเมนต์ แชท 1-1 และกลุ่มวิชา ในแอปเดียว

**Tech stack:** Flutter + Dart · Supabase (PostgreSQL, Auth, Realtime, Storage) · Riverpod

## ฟีเจอร์ (MVP)

| หมวด | สิ่งที่ทำได้ |
|---|---|
| บัญชี | สมัคร / เข้าสู่ระบบ / ออกจากระบบ (Email + Password) |
| โพสต์ | ข้อความ + รูปสูงสุด 4 รูป, แก้ไข/ลบโพสต์ของตัวเอง, ฟีดเรียงตามเวลา |
| ปฏิสัมพันธ์ | รีแอคชั่น 7 แบบ (ดูได้ว่าใครรีแอคอะไร), คอมเมนต์พร้อมอิโมจิจากคีย์บอร์ดเครื่องและ GIF จาก GIPHY |
| ผู้ใช้ | โปรไฟล์ (รูปครอบตัดได้), ติดตาม/เลิกติดตาม, รายชื่อผู้ติดตาม, ค้นหาผู้ใช้ |
| แชท | แชท 1-1 Realtime พร้อมอิโมจิจากคีย์บอร์ดเครื่อง, GIF จาก GIPHY, สถานะอ่านแล้ว, ป้ายยังไม่อ่าน, ป้ายวันที่, ตั้งชื่อเล่น |
| แจ้งเตือน | in-app (รีแอค/คอมเมนต์/ติดตาม) Realtime, แตะแล้วไปหน้าที่เกี่ยวข้อง, ลบได้ |
| กลุ่มวิชา | สร้าง/ค้นหา/เข้าร่วม/ออกจากกลุ่ม, ฟีดและโพสต์ในกลุ่ม, ดูสมาชิก, เจ้าของเตะสมาชิก/ลบกลุ่ม |
| รายงาน | รายงานโพสต์พร้อมเหตุผล (ผู้ดูแลดูที่ตาราง `reports` ใน Supabase) |

### ตัดออกจาก MVP (ออกแบบไว้แล้ว ทำใน Phase 2)
push notification, แชทส่งรูป/ไฟล์, ค้นหาด้วยแท็ก/hashtag, วิดีโอ, กลุ่มส่วนตัว/ขออนุมัติเข้าร่วม, role แอดมินย่อยในกลุ่ม, หน้าจัดการรายงานในแอป

## วิธีรันโปรเจกต์

**ต้องมี:** Flutter SDK (Dart 3+), บัญชี [Supabase](https://supabase.com)

1. **Clone และติดตั้ง package**
   ```bash
   git clone <ลิงก์ repo นี้>
   cd campo
   flutter pub get
   ```
2. **สร้างโปรเจกต์ Supabase** แล้วเปิด SQL Editor รันไฟล์ [`campo_supabase_schema.sql`](campo_supabase_schema.sql) ทั้งไฟล์ **หนึ่งครั้ง** บนโปรเจกต์ที่ว่างเปล่า
   (ไฟล์เดียวสร้างครบ: ตาราง, RLS, trigger, ฟังก์ชันแชท, Realtime, Storage bucket `avatars` / `post-media`)
   > ห้ามรันซ้ำบนฐานข้อมูลที่มีอยู่แล้ว จะ error เพราะมีตาราง/policy อยู่แล้ว
3. **ตั้งค่า `.env`** ที่ root โปรเจกต์ (คัดลอกจาก `.env.example`)
   ```env
   SUPABASE_URL=https://xxxxxxxx.supabase.co
   SUPABASE_ANON_KEY=sb_publishable_xxxxxxxx
   GIPHY_API_KEY=xxxxxxxxxxxxxxxx
   ```
   ใช้เฉพาะ **publishable (anon) key** จาก Project Settings → API เท่านั้น
   **ห้ามใส่ secret / service_role key** ในแอปหรือ commit ขึ้น GitHub (`.env` อยู่ใน `.gitignore` แล้ว)
   สร้าง GIPHY API key ได้ที่ [GIPHY Developer Dashboard](https://developers.giphy.com/dashboard/)
   key นี้เป็น public client key สำหรับเรียก API จากแอปโดยตรง; ก่อนเผยแพร่จริงให้ขอ Production key ตามเงื่อนไข GIPHY
   หากไม่มี `GIPHY_API_KEY` ช่องเลือก GIF จะแจ้งวิธีตั้งค่า
4. **เปิดใช้สถานะอ่านแล้วในแชท:** นำ SQL ใน [`supabase/migrations/20261020_peer_read_receipts.sql`](supabase/migrations/20261020_peer_read_receipts.sql) ไปรันใน Supabase SQL Editor หนึ่งครั้ง เพื่อสร้าง RPC ที่คืนเวลาอ่านของคู่สนทนาเฉพาะสมาชิกในห้อง
5. **ปิดการยืนยันอีเมลตอนทดสอบ (ถ้าต้องการ):** Supabase → Authentication → Providers → Email → ปิด "Confirm email"
6. **รัน**
   ```bash
   flutter run
   ```
   บน iOS Simulator ยังพิมพ์ด้วยคีย์บอร์ด Mac ได้; เปิด `Connect Hardware Keyboard` ในเมนู Keyboard
   หากต้องการเห็นคีย์บอร์ดบนหน้าจอ ให้เลือก `Toggle Software Keyboard` ในเมนูเดียวกัน
7. **Build APK**
   ```bash
   flutter build apk --release
   # ไฟล์อยู่ที่ build/app/outputs/flutter-apk/app-release.apk
   ```

## โครงสร้างโปรเจกต์

```
lib/
 ├─ core/            theme, utils (friendlyError แปล error เป็นข้อความไทย)
 ├─ data/            storage_repository (อัปโหลดรูป)
 ├─ features/
 │   ├─ auth/            สมัคร/เข้าสู่ระบบ
 │   ├─ feed/            ฟีดหลัก + PostCard
 │   ├─ post/            โพสต์, คอมเมนต์, รีแอคชั่น
 │   ├─ profile/         โปรไฟล์, ติดตาม, แก้ไขโปรไฟล์
 │   ├─ search/          ค้นหาผู้ใช้
 │   ├─ chat/            แชท 1-1, ตั้งค่าแชท
 │   ├─ notifications/   แจ้งเตือน
 │   ├─ group_page/      กลุ่มวิชา
 │   ├─ report/          รายงานโพสต์
 │   └─ shell/           แถบนำทางหลัก
 └─ shared_widgets/  UserAvatar, PostImages
```
แต่ละ feature แบ่ง `data/` (model + repository ที่คุยกับ Supabase) · `application/` (Riverpod providers) · `presentation/` (หน้าจอ)

## ความปลอดภัย

- เปิด Row Level Security ทุกตาราง สิทธิ์ถูกบังคับที่ฐานข้อมูล ไม่ใช่แค่ซ่อนปุ่มใน UI
  (เช่น โพสต์ในกลุ่มได้เฉพาะสมาชิก, แก้/ลบได้เฉพาะเจ้าของ, แชทเห็นเฉพาะคู่สนทนา)
- ห้องแชทและแจ้งเตือนสร้างผ่าน RPC/trigger (SECURITY DEFINER) เท่านั้น client สร้างเองไม่ได้
- Storage จำกัด 5 MB ต่อไฟล์ (jpeg/png/webp/gif) และเขียนได้เฉพาะโฟลเดอร์ของตัวเอง

## ข้อจำกัดที่ทราบ

- โปรไฟล์ส่วนตัว (`is_private`) ยังไม่ถูกบังคับใช้
- กลุ่มเป็นแบบสาธารณะอย่างเดียว และแก้ชื่อ/คำอธิบายกลุ่มหลังสร้างยังไม่ได้
- ชื่อเล่นในแชทเห็นเฉพาะคนที่ตั้ง
- ไฟล์รูปเก่าใน Storage ไม่ถูกลบเมื่อเปลี่ยนรูป/ลบโพสต์
- แก้ไขรูปในโพสต์ที่โพสต์แล้วไม่ได้ (แก้ได้เฉพาะข้อความ)

## ทดสอบ

(เพิ่มในสัปดาห์ที่ 5: ตาราง test case ≥ 10 เคส และ bug log)

## เอกสารอื่น

- [`campo_project_summary.md`](campo_project_summary.md) — สรุประบบและแผนงานรายสัปดาห์
