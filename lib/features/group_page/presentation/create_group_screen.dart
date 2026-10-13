// วางไฟล์นี้ที่: lib/features/group_page/presentation/create_group_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../application/group_providers.dart';

/// ฟอร์มสร้างกลุ่มใหม่ (ชื่อ + คำอธิบาย)
/// สำเร็จ -> pop คืนค่า Group ให้หน้าก่อนหน้าเปิดหน้ากลุ่มต่อ
class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // validator ของทุกช่องผ่านก่อนถึงจะส่งขึ้น DB
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final group = await ref
          .read(groupRepositoryProvider)
          .createGroup(name: _name.text, description: _desc.text);
      if (mounted) Navigator.of(context).pop(group);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'สร้างกลุ่มไม่สำเร็จ: ${friendlyError(e)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('สร้างกลุ่ม'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('สร้าง'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              maxLength: 60,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'ชื่อกลุ่ม',
                hintText: 'เช่น วิชาโครงงานคอมพิวเตอร์ ปี 3',
              ),
              // ตรงกับ constraint groups_name_len ใน DB (3-60 ตัวอักษร)
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.length < 3) return 'ชื่อกลุ่มต้องมีอย่างน้อย 3 ตัวอักษร';
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _desc,
              maxLength: 300,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'คำอธิบาย (ไม่บังคับ)',
                alignLabelWithHint: true,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'กลุ่มเป็นสาธารณะ ใครก็ค้นหาและเข้าร่วมได้ และคุณจะเป็นเจ้าของกลุ่ม',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
