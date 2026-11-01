// วางไฟล์นี้ที่: lib/features/chat/presentation/chat_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/error_message.dart';
import '../../../core/utils/media_message_content.dart';
import '../../../data/storage_repository.dart';
import '../../../shared_widgets/media_attachments.dart';
import '../../../shared_widgets/giphy_picker_sheet.dart';
import '../../../shared_widgets/remote_media_view.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../application/chat_providers.dart';
import '../data/chat_models.dart';
import 'chat_settings_screen.dart';

/// หน้าห้องแชท 1-1: แสดงข้อความแบบ realtime + ช่องพิมพ์ส่งข้อความ
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.title,
    required this.otherUserId,
    this.avatarUrl,
    this.nickname,
  });

  final String conversationId;
  final String title; // ชื่อจริงของอีกฝ่าย (ชื่อที่แสดงจริงดูที่ _shownName)
  final String
  otherUserId; // id อีกฝ่าย (ส่งต่อให้หน้าตั้งค่าแชทไว้เปิดโปรไฟล์)
  final String?
  nickname; // ชื่อเล่นเริ่มต้น (ถ้ารู้อยู่แล้ว) ไม่ส่งมาก็โหลดเองจาก DB
  final String? avatarUrl; // รูปโปรไฟล์อีกฝ่าย แสดงข้างชื่อบน AppBar

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _inputFocusNode = FocusNode();
  final List<PickedMedia> _pendingMedia = [];
  bool _sending = false;
  String? _nickname; // ชื่อเล่นที่เราตั้งให้อีกฝ่าย (null/ว่าง = ใช้ชื่อจริง)
  Timer? _readReceiptTimer;

  /// ชื่อที่แสดงบน AppBar และใช้เป็นตัวอักษรในรูปสำรอง
  String get _shownName => (_nickname != null && _nickname!.trim().isNotEmpty)
      ? _nickname!
      : widget.title;

  @override
  void initState() {
    super.initState();
    // เปิดห้องมาก็ถือว่าอ่านแล้ว
    ref.read(chatRepositoryProvider).markAsRead(widget.conversationId);
    // อีกฝ่ายอาจเปิดอ่านข้อความในอีกอุปกรณ์หนึ่ง จึงดึงสถานะอ่านซ้ำเป็นระยะ
    _readReceiptTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        ref.invalidate(peerLastReadAtProvider(widget.conversationId));
      }
    });
    _nickname = widget.nickname;
    // ทางเข้าบางทาง (โปรไฟล์/แชทใหม่) ไม่มีชื่อเล่นส่งมา -> โหลดจาก DB เอง
    ref
        .read(chatRepositoryProvider)
        .fetchNickname(widget.conversationId)
        .then((n) {
          if (mounted) setState(() => _nickname = n);
        })
        .catchError((_) {
          // โหลดชื่อเล่นไม่ได้ไม่ใช่เรื่องใหญ่ ใช้ชื่อจริงต่อไปได้
        });
  }

  @override
  void dispose() {
    _controller.dispose();
    _inputFocusNode.dispose();
    _readReceiptTimer?.cancel();
    super.dispose();
  }

  Future<void> _sendContent(
    String content, {
    bool clearComposer = false,
    List<PickedMedia> attachments = const [],
  }) async {
    if ((content.trim().isEmpty && attachments.isEmpty) || _sending) return;
    setState(() => _sending = true);
    try {
      final uploaded = <MessageAttachment>[];
      final storage = ref.read(storageRepositoryProvider);
      for (final item in attachments) {
        final url = await storage.uploadMessageMedia(
          item.file,
          kind: item.kind,
        );
        uploaded.add(MessageAttachment(url: url, kind: item.kind));
      }
      final messageContent = MessageContent.encode(
        text: content.trim(),
        attachments: uploaded,
      );
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(
            conversationId: widget.conversationId,
            content: messageContent,
          );
      // ส่ง GIF เป็นข้อความของตัวเองและเก็บ draft ที่กำลังพิมพ์ไว้
      if (clearComposer) {
        _controller.clear();
        setState(() => _pendingMedia.clear());
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ส่งไม่สำเร็จ: ${friendlyError(e)}')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _send() => _sendContent(
    _controller.text.trim(),
    clearComposer: true,
    attachments: List.of(_pendingMedia),
  );

  /// เลือก GIF จากหน้าต่างเดียวกับที่ใช้ในคอมเมนต์ แล้วส่งเข้าแชททันที
  Future<void> _pickGif() async {
    final gifUrl = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const GiphyPickerSheet(),
    );
    if (gifUrl != null && mounted) await _sendContent(gifUrl);
  }

  /// เลือกรูปหรือวิดีโอจากคลังเครื่อง (แนบได้ไม่เกิน 4 ไฟล์ต่อข้อความ)
  Future<void> _pickMedia() async {
    try {
      final picked = await pickMessageMedia(
        remaining: 4 - _pendingMedia.length,
      );
      if (!mounted || picked.isEmpty) return;
      setState(() => _pendingMedia.addAll(picked));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เลือกรูป/วิดีโอไม่สำเร็จ: ${friendlyError(e)}'),
        ),
      );
    }
  }

  /// โฟกัสช่องพิมพ์เพื่อเปิดคีย์บอร์ดของเครื่อง แล้วเลือกหน้าอิโมจิ
  /// จากคีย์บอร์ดที่ติดตั้งอยู่ เช่น ปุ่ม 😀 บนมือถือ
  void _openKeyboard() => _inputFocusNode.requestFocus();

  /// แตะรูป/ชื่ออีกฝ่าย -> เปิดหน้าตั้งค่าแชท (ชื่อเล่น, ดูโปรไฟล์)
  /// หน้าตั้งค่าคืนชื่อเล่นล่าสุดกลับมา (null = ไม่ได้แก้) เพื่ออัปเดตชื่อบน AppBar ทันที
  Future<void> _openSettings() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ChatSettingsScreen(
          conversationId: widget.conversationId,
          otherUserId: widget.otherUserId,
          displayName: widget.title,
          avatarUrl: widget.avatarUrl,
          nickname: _nickname,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() => _nickname = result.isEmpty ? null : result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = Supabase.instance.client.auth.currentUser!.id;
    final messages = ref.watch(messagesProvider(widget.conversationId));
    final peerLastReadAt = ref
        .watch(peerLastReadAtProvider(widget.conversationId))
        .value;

    // ข้อความใหม่เข้ามาขณะเปิดห้องอยู่ -> บันทึกว่าอ่านแล้วอีกครั้ง
    ref.listen(messagesProvider(widget.conversationId), (prev, next) {
      final prevLen = prev?.value?.length ?? 0;
      final nextLen = next.value?.length ?? 0;
      if (nextLen > prevLen) {
        ref.read(chatRepositoryProvider).markAsRead(widget.conversationId);
      }
    });

    return Scaffold(
      appBar: AppBar(
        // รูปโปรไฟล์ + ชื่ออีกฝ่าย
        title: InkWell(
          onTap: _openSettings,
          child: Row(
            children: [
              UserAvatar(name: _shownName, url: widget.avatarUrl, radius: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_shownName, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text(
                  'โหลดข้อความไม่สำเร็จ\n${friendlyError(e)}',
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
                // แสดงสถานะใต้ข้อความล่าสุดของเราที่อยู่ก่อนเวลาอ่านล่าสุด
                String? readMessageId;
                if (peerLastReadAt != null) {
                  for (final message in reversed) {
                    if (message.senderId == myId &&
                        !message.createdAt.isAfter(peerLastReadAt)) {
                      readMessageId = message.id;
                      break;
                    }
                  }
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  itemCount: reversed.length,
                  itemBuilder: (_, i) {
                    final m = reversed[i];
                    final isMine = m.senderId == myId;
                    // reversed[0] = ใหม่สุด, reversed[i + 1] = ข้อความที่เก่ากว่าถัดไป
                    // ขึ้นป้ายวันที่เหนือข้อความแรกของแต่ละวัน
                    // (ไม่มีข้อความที่เก่ากว่า หรือเก่ากว่าแต่คนละวัน)
                    final showDate =
                        i == reversed.length - 1 ||
                        !_sameDay(reversed[i + 1].createdAt, m.createdAt);
                    // โชว์รูปอีกฝ่ายที่ข้อความ "ล่างสุด" ของชุดข้อความต่อเนื่องจากคนเดียวกัน
                    // (แบบ Messenger) ข้อความอื่นในชุดเว้นที่ว่างไว้ให้ตัวชิดกัน
                    final isLastOfGroup =
                        i == 0 ||
                        reversed[i - 1].senderId != m.senderId ||
                        !_sameDay(reversed[i - 1].createdAt, m.createdAt);
                    return Column(
                      children: [
                        if (showDate) _DateChip(label: _dayLabel(m.createdAt)),
                        _MessageBubble(
                          message: m,
                          isMine: isMine,
                          isRead: m.id == readMessageId,
                          // ข้อความของเราไม่ต้องมีรูป
                          avatar: isMine
                              ? null
                              : (isLastOfGroup
                                    ? InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: _openSettings,
                                        child: UserAvatar(
                                          name: _shownName,
                                          url: widget.avatarUrl,
                                          radius: 14,
                                        ),
                                      )
                                    : const SizedBox(width: 28)),
                        ),
                      ],
                    );
                  },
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_pendingMedia.isNotEmpty) ...[
              PendingMediaStrip(
                media: _pendingMedia,
                onRemove: (index) =>
                    setState(() => _pendingMedia.removeAt(index)),
                enabled: !_sending,
              ),
            ],
            /*
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'ส่งข้อความ',
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    )
                  : const Icon(Icons.send),
            ),
            */
            Row(
              children: [
                IconButton(
                  tooltip: 'เปิดคีย์บอร์ดสำหรับพิมพ์อิโมจิ',
                  onPressed: _sending ? null : _openKeyboard,
                  icon: const Icon(Icons.emoji_emotions_outlined),
                ),
                TextButton(
                  onPressed: _sending ? null : _pickGif,
                  child: const Text('GIF'),
                ),
                IconButton(
                  tooltip: 'แนบรูปหรือวิดีโอ',
                  onPressed: _sending || _pendingMedia.length >= 4
                      ? null
                      : _pickMedia,
                  icon: const Icon(Icons.attach_file),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _inputFocusNode,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'พิมพ์ข้อความ...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  icon: _sending
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// ป้ายวันที่คั่นกลางรายการ (วันนี้ / เมื่อวาน / 13 ต.ค. 2569)
class _DateChip extends StatelessWidget {
  const _DateChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// ข้อความ 2 ข้อความเป็นวันเดียวกันไหม (เทียบแค่ ปี/เดือน/วัน ไม่สนเวลา)
bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// ข้อความป้ายวันที่: วันนี้ / เมื่อวาน / วันที่แบบไทย (ปี พ.ศ.)
String _dayLabel(DateTime t) {
  const months = [
    'ม.ค.',
    'ก.พ.',
    'มี.ค.',
    'เม.ย.',
    'พ.ค.',
    'มิ.ย.',
    'ก.ค.',
    'ส.ค.',
    'ก.ย.',
    'ต.ค.',
    'พ.ย.',
    'ธ.ค.',
  ];
  final now = DateTime.now();
  // ตัดเวลาทิ้งก่อนลบ เพื่อนับเป็น "จำนวนวัน" ที่ต่างกันจริง
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'วันนี้';
  if (diff == 1) return 'เมื่อวาน';
  return '${t.day} ${months[t.month - 1]} ${t.year + 543}';
}

/// กล่องข้อความ 1 อัน: ของเรา = สีหลักชิดขวา, ของอีกฝ่าย = พื้น surface มีขอบชิดซ้าย
class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.isRead,
    this.avatar,
  });

  final ChatMessage message;
  final bool isMine;
  final bool isRead;

  /// รูปอีกฝ่ายด้านซ้ายของฟอง (null = ไม่แสดง เช่น ข้อความของเราเอง)
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = message.createdAt;
    final time =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    final bubble = Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      // จำกัดความกว้างไม่เกิน 70% ของจอ (เผื่อที่ให้รูปด้านซ้าย) ข้อความยาวจะขึ้นบรรทัดใหม่
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.7,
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
          if (message.parsedContent.text.isNotEmpty)
            Text(
              message.parsedContent.text,
              // onPrimary = ขาวบนฟ้าเข้ม (5.17:1) / เข้มบนฟ้าอ่อนใน dark mode (7.0:1)
              style: TextStyle(
                color: isMine ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          const SizedBox(height: 2),
          Text(
            time,
            style: TextStyle(
              fontSize: 11,
              // เดิม white70 / grey ให้ contrast แค่ 2.7-2.9:1 -> ใช้สีเต็มที่ผ่าน AA
              color: isMine ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
          ),
          /*
          if (message.parsedContent.text.isNotEmpty)
            Text(
              message.parsedContent.text,
              style: TextStyle(color: isMine ? Colors.white : scheme.onSurface),
            ),
          */
          for (final attachment in message.parsedContent.attachments) ...[
            const SizedBox(height: 4),
            RemoteMediaView(attachment: attachment),
            if (attachment.kind == 'gif')
              const Text('GIPHY', style: TextStyle(fontSize: 10)),
          ],
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                time,
                style: TextStyle(
                  fontSize: 10,
                  color: isMine ? Colors.white70 : Colors.grey,
                ),
              ),
              if (isRead) ...[
                const SizedBox(width: 6),
                const Text(
                  'อ่านแล้ว',
                  style: TextStyle(fontSize: 10, color: Colors.white70),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      // Row แค่พอดีเนื้อหา: [รูปอีกฝ่าย] [ฟองข้อความ] จัดชิดล่างให้รูปอยู่ระดับบรรทัดล่างของฟอง
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (avatar != null) ...[
            Padding(padding: const EdgeInsets.only(bottom: 3), child: avatar!),
            const SizedBox(width: 6),
          ],
          bubble,
        ],
      ),
    );
  }
}
