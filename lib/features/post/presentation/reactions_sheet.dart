// วางไฟล์นี้ที่: lib/features/post/presentation/reactions_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../../feed/presentation/feed_screen.dart' show kReactionEmojis;
import '../application/post_providers.dart';
import '../data/reaction_model.dart';

/// เปิด bottom sheet แสดงว่าใครกด reaction อะไรบ้างในโพสต์นี้
void showReactionsSheet(BuildContext context, String postId) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => ReactionsSheet(postId: postId),
  );
}

class ReactionsSheet extends ConsumerStatefulWidget {
  const ReactionsSheet({super.key, required this.postId});

  final String postId;

  @override
  ConsumerState<ReactionsSheet> createState() => _ReactionsSheetState();
}

class _ReactionsSheetState extends ConsumerState<ReactionsSheet> {
  /// ชนิด reaction ที่เลือกกรองอยู่ (null = ดูทั้งหมด)
  String? _filter;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(postReactionsProvider(widget.postId));
    final scheme = Theme.of(context).colorScheme;

    // จำกัดความสูงไม่เกิน 70% ของจอ เพื่อให้เห็นฟีดด้านหลังอยู่
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
        minHeight: 200,
      ),
      child: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text(
              'โหลดไม่สำเร็จ\n${friendlyError(e)}',
              textAlign: TextAlign.center,
            ),
          ),
          data: (all) {
            if (all.isEmpty) {
              return const Center(child: Text('ยังไม่มีใครรีแอคชั่น'));
            }
            // นับจำนวนแต่ละชนิด เก็บตามลำดับของ kReactionEmojis ให้ chip นิ่ง
            final counts = <String, int>{};
            for (final r in all) {
              counts[r.type] = (counts[r.type] ?? 0) + 1;
            }
            final shown = _filter == null
                ? all
                : all.where((r) => r.type == _filter).toList();

            return Column(
              children: [
                const SizedBox(height: 12),
                // แถบ chip กรองตามชนิด: "ทั้งหมด" + เฉพาะชนิดที่มีคนกดจริง
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      _chip(
                        'ทั้งหมด ${all.length}',
                        _filter == null,
                        () => setState(() => _filter = null),
                        scheme,
                      ),
                      for (final e in kReactionEmojis.entries)
                        if (counts.containsKey(e.key))
                          _chip(
                            '${e.value} ${counts[e.key]}',
                            _filter == e.key,
                            () => setState(() => _filter = e.key),
                            scheme,
                          ),
                    ],
                  ),
                ),
                const Divider(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (_, i) => _tile(shown[i], scheme),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap, ColorScheme s) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }

  Widget _tile(ReactionEntry r, ColorScheme scheme) {
    final name = r.userDisplayName ?? 'ผู้ใช้';
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: scheme.primary.withOpacity(0.15),
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: TextStyle(color: scheme.primary),
        ),
      ),
      title: Text(name),
      // emoji ของ reaction ที่คนนั้นกด อยู่ท้ายแถว
      trailing: Text(
        kReactionEmojis[r.type] ?? '👍',
        style: const TextStyle(fontSize: 22),
      ),
    );
  }
}
