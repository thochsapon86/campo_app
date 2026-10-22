// วางไฟล์นี้ที่: lib/features/auth/application/auth_controller.dart
import 'dart:async';

// Riverpod 3.x แยกของออกเป็น 2 ไฟล์:
// - flutter_riverpod.dart  มี Provider, ConsumerWidget ฯลฯ (ของหลัก)
// - legacy.dart            มี StateNotifier, StateNotifierProvider (ของเก่า)
// ต้อง import ทั้งคู่พร้อมกัน ถ้า import แค่ไฟล์เดียวจะขาดอีกฝั่งไปทันที
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';

/// Provider ให้ทุกหน้าจอเรียกใช้ AuthRepository ตัวเดียวกัน (instance เดียว)
/// ไม่ต้องสร้าง AuthRepository() ซ้ำในแต่ละหน้าจอ
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

/// จำนวนครั้งที่ผิดได้ก่อนจะถูกล็อก — อ้างอิงจาก mockup_login_locked.png
const int kMaxFailedAttempts = 3;

/// ระยะเวลาล็อกเมื่อผิดครบตามจำนวนที่กำหนด — ตาม mockup "รอ 3:00 นาที"
const Duration kLockoutDuration = Duration(minutes: 3);

/// เก็บสถานะทั้งหมดของหน้า Login/Register ไว้ที่เดียว ได้แก่:
/// - isLoading: กำลังรอ Supabase ตอบกลับอยู่ไหม (ใช้โชว์ปุ่มเป็น spinner)
/// - errorMessage: ข้อความ error ล่าสุดที่จะโชว์ใต้ฟอร์ม
/// - failedAttempts: จำนวนครั้งที่ login ผิดติดกัน (รีเซ็ตเป็น 0 เมื่อสำเร็จ)
/// - lockedUntil: เวลาที่จะปลดล็อก (null = ไม่ได้ถูกล็อกอยู่)
class AuthFormState {
  final bool isLoading;
  final String? errorMessage;
  final int failedAttempts;
  final DateTime? lockedUntil;

  const AuthFormState({
    this.isLoading = false,
    this.errorMessage,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  /// คำนวณสดทุกครั้งที่เรียกว่า "เหลือเวลาล็อกอีกกี่วินาที"
  /// คืนค่า 0 ถ้าไม่ได้ถูกล็อก หรือเวลาล็อกหมดไปแล้ว
  int get remainingLockSeconds {
    if (lockedUntil == null) return 0;
    final diff = lockedUntil!.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  /// true ตราบใดที่ยังนับถอยหลังไม่ครบ
  bool get isLocked => remainingLockSeconds > 0;

  /// สร้าง AuthFormState ใหม่จากของเดิม เปลี่ยนเฉพาะ field ที่ส่งเข้ามา
  /// ต้องมี flag clearError/clearLock แยกต่างหาก เพราะถ้าใช้ errorMessage: null
  /// เฉยๆ Dart จะตีความว่า "ไม่ได้ส่งค่ามา" เลยยังคงค่าเก่าไว้แทนที่จะล้าง
  AuthFormState copyWith({
    bool? isLoading,
    String? errorMessage,
    int? failedAttempts,
    DateTime? lockedUntil,
    bool clearError = false,
    bool clearLock = false,
  }) {
    return AuthFormState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: clearLock ? null : (lockedUntil ?? this.lockedUntil),
    );
  }
}

class AuthController extends StateNotifier<AuthFormState> {
  AuthController(this._repository) : super(const AuthFormState());

  final AuthRepository _repository;
  Timer? _tickTimer;

  @override
  void dispose() {
    // ต้องยกเลิก Timer เองเสมอตอน controller ถูกทำลาย ไม่งั้น Timer จะยัง
    // ทำงานค้างอยู่เบื้องหลังแม้ว่าหน้าจอจะถูกปิดไปแล้ว (memory leak)
    _tickTimer?.cancel();
    super.dispose();
  }

  /// เริ่มนับถอยหลังให้ UI รีเฟรชทุกวินาทีตอนถูกล็อกอยู่ เพื่อให้ตัวเลข
  /// นาที:วินาทีบนหน้าจอขยับจริง ไม่ใช่ค้างนิ่งที่ 3:00 ตลอดเวลา
  void _startCountdownTicker() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!state.isLocked) {
        // เวลาล็อกหมดแล้ว หยุด Timer และล้างสถานะล็อกออก
        timer.cancel();
        state = state.copyWith(
          clearLock: true,
          failedAttempts: 0,
          clearError: true,
        );
        return;
      }
      // สร้าง state ใหม่จาก field เดิมทั้งหมด เพื่อ trigger ให้ widget
      // ที่ watch อยู่ rebuild และอ่านค่า remainingLockSeconds ใหม่
      state = state.copyWith();
    });
  }

  Future<void> login({required String email, required String password}) async {
    // กันไม่ให้กดล็อกอินซ้ำตอนยังถูกล็อกอยู่ (ปุ่มควรถูก disable อยู่แล้ว
    // แต่เช็คซ้ำตรงนี้ไว้กันกรณี event หลุดมาได้)
    if (state.isLocked) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.signIn(email: email, password: password);
      // login สำเร็จ: รีเซ็ตทุกอย่างกลับเป็นค่าเริ่มต้น
      state = const AuthFormState();
    } on AuthException {
      final attempts = state.failedAttempts + 1;
      if (attempts >= kMaxFailedAttempts) {
        // ผิดครบตามจำนวนที่กำหนด -> ล็อกตามระยะเวลาที่ตั้งไว้
        state = state.copyWith(
          isLoading: false,
          failedAttempts: attempts,
          lockedUntil: DateTime.now().add(kLockoutDuration),
          errorMessage: 'ผิดครบ $kMaxFailedAttempts ครั้ง กรุณารอ 3:00 นาที',
        );
        _startCountdownTicker();
      } else {
        state = state.copyWith(
          isLoading: false,
          failedAttempts: attempts,
          errorMessage: 'อีเมลหรือรหัสผ่านไม่ถูกต้อง',
        );
      }
    } catch (e) {
      // error ประเภทอื่นที่ไม่ใช่ AuthException เช่น network หลุด
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'เกิดข้อผิดพลาด กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่',
      );
    }
  }

  /// คืนค่า true ถ้าสมัครสำเร็จ (ให้หน้าจอรู้ว่าควร navigate ต่อ)
  Future<bool> register({
    required String email,
    required String password,
    required String confirmPassword,
    required String displayName,
    required String studentCode,
    required String faculty,
    required String department,
  }) async {
    // ตรวจฟอร์มฝั่ง client ก่อนยิง request จริง เพื่อลด round-trip
    // ที่ไม่จำเป็นไปที่ Supabase (เช็คเรื่องง่ายๆ แบบนี้ไม่ต้องรอ server)
    if (password != confirmPassword) {
      state = state.copyWith(errorMessage: 'รหัสผ่านไม่ตรงกัน');
      return false;
    }
    if (password.length < 6) {
      state = state.copyWith(
        errorMessage: 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      if (!await _repository.isUsernameAvailable(studentCode)) {
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'รหัสนักศึกษาหรือ username นี้ถูกใช้แล้ว กรุณาใช้ค่าอื่น',
        );
        return false;
      }
      await _repository.signUp(
        email: email,
        password: password,
        displayName: displayName,
        studentCode: studentCode,
        faculty: faculty,
        department: department,
      );
      state = const AuthFormState();
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } on PostgrestException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.code == '23505'
            ? 'รหัสนักศึกษาหรือ username นี้ถูกใช้แล้ว กรุณาใช้ค่าอื่น'
            : 'สร้างโปรไฟล์ไม่สำเร็จ กรุณาตรวจสอบการตั้งค่าฐานข้อมูล',
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'สมัครสมาชิกไม่สำเร็จ กรุณาลองใหม่',
      );
      return false;
    }
  }

  /// ใช้ล้างข้อความ error ตอนสลับหน้า Login <-> Register เพื่อไม่ให้
  /// error เก่าจากฟอร์มนึงค้างไปโผล่อีกฟอร์มนึง
  void clearError() => state = state.copyWith(clearError: true);
}

/// Provider หลักที่หน้าจอต่างๆ จะ ref.watch()/ref.read() เพื่อใช้งาน
/// AuthController และ AuthFormState ร่วมกัน
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthFormState>((ref) {
      return AuthController(ref.watch(authRepositoryProvider));
    });
