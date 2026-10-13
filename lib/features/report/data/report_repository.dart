// วางไฟล์นี้ที่: lib/features/report/data/report_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ส่งรายงานโพสต์เข้าตาราง reports (ผู้ดูแลดูได้ใน Supabase Dashboard)
class ReportRepository {
  final SupabaseClient _client = Supabase.instance.client;

  /// รายงานโพสต์ — reason คือเหตุผลที่เลือก, detail คือข้อความเพิ่มเติม (ไม่บังคับ)
  Future<void> reportPost({
    required String postId,
    required String reason,
    String? detail,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('ยังไม่ได้เข้าสู่ระบบ กรุณาเข้าสู่ระบบใหม่');
    }
    try {
      await _client.from('reports').insert({
        'reporter_id': userId,
        'target_type': 'post',
        'target_id': postId,
        'reason': reason,
        'detail': (detail == null || detail.trim().isEmpty)
            ? null
            : detail.trim(),
      });
    } on PostgrestException catch (e) {
      // 23505 = ชน unique index (เคยรายงานโพสต์นี้ไปแล้ว) แปลงเป็นข้อความไทยตรงๆ
      // friendlyError ปล่อยผ่าน Exception ที่เป็นข้อความไทยอยู่แล้ว
      if (e.code == '23505') {
        throw Exception('คุณรายงานโพสต์นี้ไปแล้ว');
      }
      rethrow;
    }
  }
}

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(),
);
