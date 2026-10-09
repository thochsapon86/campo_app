// วางไฟล์นี้ที่: lib/features/chat/presentation/chat_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../application/chat_providers.dart';
import '../data/chat_models.dart';

/// หน้าห้องแชท 1-1: แสดงข้อความแบบ realtime + ช่องพิมพ์ส่งข้อความ
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.title,
  });

  final String conversationId;
  final String title; // ชื่ออีกฝ่าย แสดงบน AppBar

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    // เปิดห้องมาก็ถือว่าอ่านแล้ว
    ref.read(chatRepositoryProvider).markAsRead(widget.conversationId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return; // ไม่ส่งข้อความว่าง/กดรัว
    setState(() => _sending = true);
    try {
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(conversationId: widget.conversationId, content: text);
      _controller.clear(); // ล้างช่องพิมพ์เฉพาะเมื่อส่งสำเร็จ
    } catch (e) {
      if (!mounted) return;
      // TODO(cleanup): ก่อนส่งงานเปลี่ยนเป็นข้อความทั่วไป
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('ส่งไม่สำเร็จ: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = Supabase.instance.client.auth.currentUser!.id;
    final messages = ref.watch(messagesProvider(widget.conversationId));

    // ข้อความใหม่เข้ามาขณะเปิดห้องอยู่ -> บันทึกว่าอ่านแล้วอีกครั้ง
    ref.listen(messagesProvider(widget.conversationId), (prev, next) {
      final prevLen = prev?.value?.length ?? 0;
      final nextLen = next.value?.length ?? 0;
      if (nextLen > prevLen) {
        ref.read(chatRepositoryProvider).markAsRead(widget.conversationId);
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: messages.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                // TODO(cleanup): ก่อนส่งงานเอา $e ออก
                child: Text(
                  'โหลดข้อความไม่สำเร็จ\n$e',
                  textAlign: TextAlign.center,
                ),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return const Center(child: Text('เริ่มทักทายได้เลย 👋'));
                }
                // reverse: true ให้ข้อความล่าสุดอยู่ล่างสุดและเกาะติดคีย์บอร์ด
                // จึงต้องกลับลำดับรายการ (stream เรียงเก่า->ใหม่)
                final reversed = list.reversed.toList();
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  itemCount: reversed.length,
                  itemBuilder: (_, i) => _MessageBubble(
                    message: reversed[i],
                    isMine: reversed[i].senderId == myId,
                  ),
                );
              },
            ),
          ),
          _buildInputBar(context),
        ],
      ),
    );
  }

  /// แถบพิมพ์ข้อความด้านล่าง (SafeArea กันชนขอบล่างของเครื่อง)
  Widget _buildInputBar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(hintText: 'พิมพ์ข้อความ...'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}

/// กล่องข้อความ 1 อัน: ของเรา = สีหลักชิดขวา, ของอีกฝ่าย = พื้น surface มีขอบชิดซ้าย
class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isMine});

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = message.createdAt;
    final time =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        // จำกัดความกว้างไม่เกิน 75% ของจอ ข้อความยาวจะขึ้นบรรทัดใหม่
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMine ? scheme.primary : scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: isMine
              ? null
              : Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.content,
              style: TextStyle(color: isMine ? Colors.white : scheme.onSurface),
            ),
            const SizedBox(height: 2),
            Text(
              time,
              style: TextStyle(
                fontSize: 10,
                color: isMine ? Colors.white70 : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
