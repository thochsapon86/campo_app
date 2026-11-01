# คู่มืออ่านโค้ด Campo

เอกสารนี้อธิบายโครงสร้างโปรเจกต์ หน้าที่ของแต่ละส่วน และลำดับการทำงานหลัก เพื่อให้สมาชิกใหม่อ่านโค้ดและแก้ไขฟีเจอร์ได้โดยไม่ต้องไล่เปิดทุกไฟล์ก่อน

## ภาพรวมสถาปัตยกรรม

โปรเจกต์แบ่งการทำงานเป็น 4 ชั้นหลัก:

1. `presentation` รับผิดชอบหน้าจอ ฟอร์ม ปุ่ม และการแสดงสถานะให้ผู้ใช้
2. `application` รับผิดชอบ state และเชื่อมหน้าจอกับ repository ผ่าน Riverpod
3. `data` รับผิดชอบ model และคำสั่งอ่าน/เขียนข้อมูลกับ Supabase
4. `core` และ `shared_widgets` เก็บ theme, utility และ widget ที่ใช้ซ้ำหลายหน้า

ลำดับข้อมูลโดยทั่วไปคือ:

```text
หน้าจอ (presentation)
        ↓ เรียก provider/controller
application (state)
        ↓ เรียก repository
data (Supabase/Auth/Storage)
        ↓
model แปลง JSON เป็น object ให้หน้าจอใช้งาน
```

## จุดเริ่มต้นของแอป

- `lib/main.dart` เป็น entry point ของแอป
  - เตรียม Flutter binding
  - โหลดค่า `.env`
  - เริ่มต้น Supabase client
  - ครอบแอปด้วย `ProviderScope`
  - ตั้งค่า light/dark theme
  - แสดง `AuthGate` เป็นหน้าหลัก
- `lib/features/auth/presentation/auth_gate.dart` ฟัง `AuthState` จาก Supabase
  - ถ้ามี event `passwordRecovery` แสดงหน้าเปลี่ยนรหัสผ่าน
  - ถ้ามี session แสดง `MainShell`
  - ถ้าไม่มี session แสดง `LoginScreen`

## หน้าที่ของโฟลเดอร์หลัก

### `lib/core`

โค้ดพื้นฐานที่ไม่ผูกกับฟีเจอร์ใดฟีเจอร์หนึ่ง เช่น

- `theme/` สีและรูปแบบ light/dark theme รวมถึง state ของ theme
- `utils/error_message.dart` แปลง exception จาก Auth, Storage และ Postgres เป็นข้อความที่ผู้ใช้อ่านเข้าใจ
- `utils/media_message_content.dart` เข้ารหัสและถอดรหัสข้อความที่มีรูปภาพ วิดีโอ หรือ GIF แนบอยู่
- `utils/gif_content.dart` ตรวจสอบว่า content เป็น URL GIF จาก GIPHY ที่อนุญาตหรือไม่

### `lib/features/auth`

ระบบสมาชิกและการยืนยันตัวตน

- `data/auth_repository.dart` เป็นจุดเดียวที่เรียก Supabase Auth เช่น สมัครสมาชิก เข้าสู่ระบบ ออกจากระบบ รีเซ็ตรหัสผ่าน เปลี่ยนอีเมล และเปลี่ยนรหัสผ่าน
- `application/auth_controller.dart` จัดการ state ของฟอร์ม login/register และจัดเตรียม `authRepositoryProvider`
- `presentation/` มีหน้า Login, Register, Forgot Password, Update Password และ Change Email

การเปลี่ยนอีเมลทำงานดังนี้:

1. ผู้ใช้เปิดเมนู `ตั้งค่า > เปลี่ยนอีเมล`
2. `ChangeEmailScreen` ตรวจสอบรูปแบบอีเมลและป้องกันการใช้เมลเดิม
3. เรียก `AuthRepository.updateEmail`
4. repository เรียก `SupabaseClient.auth.updateUser`
5. หาก Supabase เปิดการยืนยันอีเมล ระบบจะส่งลิงก์ไปยังอีเมลใหม่ และต้องกดยืนยันก่อนใช้งาน

### `lib/features/post`

ระบบโพสต์ ฟีด reaction และความคิดเห็น

- `data/post_model.dart` แปลงแถวจาก `posts` เป็น `Post`
- `data/comment_model.dart` แปลงแถวจาก `comments` เป็น `Comment`
- `data/reaction_model.dart` แปลงข้อมูล reaction ที่ join กับ profile
- `data/post_repository.dart` อ่าน/เขียนโพสต์ คอมเมนต์ และ reaction รวมถึงกรอง visibility
- `application/post_providers.dart` จัดการ feed, post detail และ reaction state
- `presentation/` แสดง feed, สร้างโพสต์, รายละเอียดโพสต์, comment sheet และ reaction sheet

โพสต์ที่มองเห็นได้มี `public`, `friends` และ `private` โดยการตรวจสอบโพสต์แบบเพื่อนต้องอาศัยรายการ `friend_requests` ที่มีสถานะ `accepted`

### `lib/features/profile`

ระบบโปรไฟล์ การติดตาม และการจัดการคำขอเป็นเพื่อน

- `profile_model.dart` เก็บข้อมูลชื่อ username role และจำนวนผู้ติดตาม
- `profile_repository.dart` อ่าน/แก้ไขโปรไฟล์ ติดตาม และ friend request
- `profile_screen.dart` แสดงโปรไฟล์และปุ่มติดตาม/แอดเพื่อน
- `friend_requests_screen.dart` รับหรือปฏิเสธคำขอเป็นเพื่อน

### `lib/features/chat`

ระบบสนทนาแบบ 1-1

- `chat_models.dart` มี conversation, message และ user model
- `chat_repository.dart` อ่านห้องแชท ส่งข้อความ และจัดการข้อมูลที่อ่านแล้ว
- `presentation/` แสดงรายการห้อง แชท และหน้าสร้างแชทใหม่
- ไฟล์แนบในข้อความใช้ `MessageContent` เดียวกับคอมเมนต์ เพื่อรองรับ text, image, video และ GIF

### `lib/features/group_page`

ระบบกลุ่มและ feed ภายในกลุ่ม ประกอบด้วยการสร้าง ค้นหา เข้าร่วม ออกจาก แก้ไข และจัดการสมาชิก

### `lib/features/notifications`

ระบบแจ้งเตือนภายในแอป เช่น reaction, comment, follow และ friend request โดยการกดแจ้งเตือนจะพาไปยังหน้าที่เกี่ยวข้อง

### `lib/features/search`

ระบบค้นหาผู้ใช้และ hashtag ในช่องค้นหาเดียวกัน รวมถึงหน้าแสดงโพสต์ทั้งหมดของ hashtag

### `lib/features/report`

หน้ารายงานโพสต์ไม่เหมาะสมและ repository สำหรับบันทึก report ไปยัง Supabase

### `lib/shared_widgets`

widget ที่ใช้ซ้ำหลาย feature เช่น avatar, media viewer, รูปภาพโพสต์, วิดีโอ และ hashtag text

## Library ที่ใช้

| Library | หน้าที่ |
| --- | --- |
| `flutter` | framework หลักสำหรับสร้าง UI และ lifecycle ของแอป |
| `supabase_flutter` | เชื่อม Supabase Auth, PostgreSQL, Storage และ Realtime |
| `flutter_riverpod` | จัดการ state และ dependency ระหว่างหน้าจอกับ repository |
| `flutter_dotenv` | โหลดค่า `SUPABASE_URL`, key และ API key จาก `.env` |
| `cached_network_image` | แสดงรูปจาก URL พร้อม cache เพื่อลดการโหลดซ้ำ |
| `image_picker` | เลือกรูปภาพหรือวิดีโอจากอุปกรณ์ |
| `video_player` | เล่นวิดีโอสั้นในโพสต์และแชท |
| `http` | เรียก HTTP API เช่น GIPHY |
| `google_fonts` | โหลดและกำหนดฟอนต์ของ UI |
| `crop_your_image` | ครอปรูปโปรไฟล์ก่อนอัปโหลด |
| `flutter_test` | เขียนและรัน unit test |
| `flutter_lints` | ตรวจรูปแบบและปัญหาที่อาจเกิดใน Dart/Flutter |

## การจัดการ error

repository จะปล่อย exception ออกมาให้ชั้นหน้าจอจัดการ โดยหน้าจอใช้ `friendlyError()` เพื่อแปลง error code ที่สำคัญ เช่น

- `42501` ไม่มีสิทธิ์ตาม RLS
- `23505` ข้อมูลซ้ำ เช่น username หรืออีเมล
- `23503` ไม่พบข้อมูลที่ถูกอ้างอิง
- `AuthException` การยืนยันตัวตนมีปัญหา
- network error การเชื่อมต่ออินเทอร์เน็ตล้มเหลว

รายละเอียด exception จริงจะถูกส่งเข้า debug console เพื่อช่วยพัฒนา แต่ผู้ใช้จะเห็นข้อความภาษาไทยที่เข้าใจง่าย

## การทดสอบ

ไฟล์ทดสอบอยู่ใน `test/` และแยกตามระบบ:

- `post_model_test.dart`
- `comment_media_test.dart`
- `profile_group_test.dart`
- `reaction_model_test.dart`
- `chat_model_test.dart`

รันทั้งหมดด้วย:

```bash
flutter test test
```

ชุดนี้เป็น unit test ที่ไม่เรียกฐานข้อมูลจริง จึงเหมาะสำหรับตรวจ logic ของ model และ utility ได้รวดเร็ว
