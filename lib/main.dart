import 'package:campo/features/auth/presentation/auth_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';

// ฟังก์ชัน main() เป็นจุดเริ่มต้นของแอป Flutter ทุกตัว
// ประกาศเป็น async เพราะต้อง "รอ" โหลด .env และเชื่อม Supabase ให้เสร็จ
// ก่อนที่จะสั่ง runApp() แสดงหน้าจอแรก ไม่งั้นแอปจะเปิดมาโดยยังไม่มี
// ข้อมูลเชื่อมต่อพร้อมใช้งาน
Future<void> main() async {
  // จำเป็นต้องเรียกบรรทัดนี้ "ก่อน" ใช้ await ใดๆ ใน main()
  // เพราะ Flutter engine ต้องถูกเตรียมพร้อมก่อน ถึงจะเรียก native code
  // (เช่น การอ่านไฟล์ .env หรือเรียก plugin ต่างๆ) ได้
  WidgetsFlutterBinding.ensureInitialized();

  // อ่านไฟล์ .env ที่ root โปรเจกต์ (ต้องประกาศไว้ใน pubspec.yaml > assets ด้วย)
  // ไฟล์นี้เก็บค่า SUPABASE_URL และ SUPABASE_ANON_KEY ไว้ โดยไม่ hardcode
  // ลงโค้ดตรงๆ เพื่อไม่ให้ key หลุดขึ้น GitHub (.env อยู่ใน .gitignore แล้ว)
  await dotenv.load(fileName: ".env");

  // เชื่อมต่อ Supabase ครั้งเดียวตอนแอปเริ่มทำงาน
  // url/anonKey ดึงมาจาก .env ที่เพิ่งโหลดไว้ด้านบน
  // เครื่องหมาย ! คือบอกว่า "มั่นใจว่าค่านี้ไม่ null แน่นอน"
  // ถ้า key ไหนหาไม่เจอใน .env จะ throw error ทันทีตรงนี้ (ตั้งใจให้ error ไว
  // จะได้รู้ปัญหาตั้งแต่เปิดแอป ไม่ใช่ไปพังตอนกดใช้งานฟีเจอร์อื่น)
  // หมายเหตุ: supabase_flutter เวอร์ชันใหม่เปลี่ยนชื่อพารามิเตอร์จาก
  // anonKey เป็น publishableKey (anonKey ถูก deprecate แล้ว) แต่ค่าที่ใช้
  // ยังเป็น key ตัวเดิม คือ anon/public key จาก Project Settings > API
  // ใน Supabase Dashboard — ไม่ใช่ secret key เด็ดขาด เพราะ key นี้จะถูก
  // bundle ไปกับตัวแอปที่ส่งให้ผู้ใช้ทุกคน ความปลอดภัยจริงต้องพึ่ง RLS
  // policy ที่ตั้งไว้ในฝั่งฐานข้อมูลแทน
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  // เมื่อเชื่อม Supabase สำเร็จแล้วเท่านั้น ถึงจะเริ่มแสดงแอปจริง
  runApp(const ProviderScope(child: CampoApp()));
}

// Widget รากของแอปทั้งหมด กำหนดธีม สี และหน้าแรกที่จะแสดง
class CampoApp extends ConsumerWidget {
  const CampoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Campo',
      // ปิดแถบ "DEBUG" มุมขวาบนตอนรันแบบ debug mode
      debugShowCheckedModeBanner: false,
      // ธีมสว่าง/มืด มาจากไฟล์ app_theme.dart ที่เตรียมไว้
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // ThemeMode.system = ใช้ธีมตามที่เครื่องผู้ใช้ตั้งไว้ (สว่าง/มืด) อัตโนมัติ
      themeMode: ref.watch(themeModeProvider),
      // หน้าแรกที่เปิดมาเจอ — ตอนนี้ใช้หน้าทดสอบ connection ไปก่อน
      // พอมีหน้า Login จริงแล้วค่อยเปลี่ยน home: เป็นหน้า Login
      home: const AuthGate(),
    );
  }
}

// หน้าทดสอบเชื่อมต่อ Supabase เบื้องต้น — ลบทิ้งได้เมื่อมีหน้า Login จริงแล้ว
//
// ใช้ FutureBuilder ยิง query เบาๆ ไปจริง เพื่อทดสอบว่าต่อ Supabase ได้
// (เช็คแค่ Supabase.instance.client != null ไม่มีประโยชน์ เพราะ client
// เป็น non-nullable เสมอ — ถ้า initialize ไม่สำเร็จ โค้ดจะ throw error
// ตั้งแต่ตอน await Supabase.initialize() ใน main() แล้ว ไม่มีทางมาถึงหน้านี้
// ได้เลยถ้าเชื่อมต่อไม่สำเร็จจริงๆ จึงต้องทดสอบด้วยการยิง query จริงแทน)
// ignore: unused_element
class _ConnectionCheckScreen extends StatelessWidget {
  const _ConnectionCheckScreen();

  // ฟังก์ชันทดสอบการเชื่อมต่อจริง โดยยิง query ไปที่ตาราง profiles
  // คืนค่า true ถ้า query สำเร็จ (แปลว่าต่อ Supabase + อ่านข้อมูลได้จริง)
  // คืนค่า false ถ้ามี error ใดๆ เกิดขึ้น (network, URL/key ผิด, RLS บล็อก ฯลฯ)
  Future<bool> _testConnection() async {
    try {
      // .select() ดึงทุกคอลัมน์, .limit(1) จำกัดแค่ 1 แถว
      // เพราะจุดประสงค์คือ "ทดสอบว่าต่อได้" ไม่ใช่โหลดข้อมูลจริงมาใช้
      await Supabase.instance.client.from('profiles').select().limit(1);
      return true;
    } catch (_) {
      // ไม่สนใจว่า error คืออะไร แค่รู้ว่า "ต่อไม่สำเร็จ" ก็พอสำหรับหน้าทดสอบนี้
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        // FutureBuilder คือ widget ที่คอย "ฟัง" ผลลัพธ์ของ Future แล้ว
        // รีบิลด์หน้าจอใหม่อัตโนมัติเมื่อ Future ทำงานเสร็จ
        child: FutureBuilder<bool>(
          future: _testConnection(),
          builder: (context, snapshot) {
            // ระหว่างที่ query ยังทำงานไม่เสร็จ (เช่น กำลังรอ network)
            // ให้แสดงวงกลมหมุนๆ (loading) ไปก่อน
            if (snapshot.connectionState != ConnectionState.done) {
              return const CircularProgressIndicator();
            }
            // เมื่อ query เสร็จแล้ว เช็คผลลัพธ์ที่ได้จาก _testConnection()
            // ?? false คือถ้า snapshot.data เป็น null (ไม่ควรเกิดขึ้น แต่กันไว้)
            // ให้ถือว่าเชื่อมต่อไม่สำเร็จ
            final connected = snapshot.data ?? false;
            return Text(
              connected
                  ? '✅ เชื่อมต่อ Supabase สำเร็จ'
                  : '❌ เชื่อมต่อไม่สำเร็จ',
            );
          },
        ),
      ),
    );
  }
}

// ---- ตัวอย่างการเรียกใช้ Supabase client จากหน้าจออื่นในแอป ----
// ทุกที่ในแอปสามารถเรียก Supabase.instance.client ได้เลยโดยไม่ต้องส่งต่อ
// ผ่าน constructor เพราะ Supabase เก็บ instance ไว้เป็น singleton ให้แล้ว
//
// final supabase = Supabase.instance.client;
// final response = await supabase.from('profiles').select();
