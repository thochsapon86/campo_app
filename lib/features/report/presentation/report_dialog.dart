// วางไฟล์นี้ที่: lib/features/report/presentation/report_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../data/report_repository.dart';

/// เหตุผลให้เลือก (ข้อสุดท้าย "อื่นๆ" บังคับให้อธิบายเพิ่ม)
const List<String> kReportReasons = [
  'สแปมหรือโฆษณา',
  'เนื้อหาไม่เหมาะสม / คำหยาบ',
  'ข้อมูลเท็จ',
  'ก่อกวนหรือคุกคามผู้อื่น',
  'อื่นๆ',
];

/// เปิด dialog รายงานโพสต์ -> ส่งเข้า DB -> แจ้งผลด้วย SnackBar
/// เรียกจากเมนู ⋮ ของโพสต์ที่ไม่ใช่ของตัวเอง
Future<void> reportPost(
  BuildContext context,
  WidgetRef ref,
  String postId,
) async {
  final result = await showDialog<({String reason, String? detail})>(
    context: context,
    builder: (_) => const _ReportDialog(),
  );
  if (result == null) return; // กดยกเลิก

  String message;
  try {
    await ref
        .read(reportRepositoryProvider)
        .reportPost(
          postId: postId,
          reason: result.reason,
          detail: result.detail,
        );
    message = 'ส่งรายงานแล้ว ขอบคุณที่ช่วยดูแลชุมชน';
  } catch (e) {
    message = 'รายงานไม่สำเร็จ: ${friendlyError(e)}';
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog();

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _detail = TextEditingController();
  String? _reason;
  String? _error;

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  void _submit() {
    if (_reason == null) {
      setState(() => _error = 'กรุณาเลือกเหตุผล');
      return;
    }
    // "อื่นๆ" ต้องอธิบายเพิ่ม ไม่งั้นผู้ดูแลไม่รู้ว่าผิดอะไร
    if (_reason == 'อื่นๆ' && _detail.text.trim().isEmpty) {
      setState(() => _error = 'กรุณาอธิบายเหตุผลเพิ่มเติม');
      return;
    }
    Navigator.of(context).pop((reason: _reason!, detail: _detail.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('รายงานโพสต์'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // RadioListTile แบบกลุ่มเดียว: เลือกได้ทีละข้อ
            for (final r in kReportReasons)
              RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(r),
                value: r,
                groupValue: _reason,
                onChanged: (v) => setState(() {
                  _reason = v;
                  _error = null;
                }),
              ),
            TextField(
              controller: _detail,
              maxLength: 300,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'รายละเอียดเพิ่มเติม (ไม่บังคับ)',
              ),
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(onPressed: _submit, child: const Text('ส่งรายงาน')),
      ],
    );
  }
}
