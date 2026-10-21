import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../post/application/post_providers.dart';
import '../application/profile_providers.dart';
import '../data/profile_model.dart';
import 'profile_screen.dart';

class FriendRequestsScreen extends ConsumerWidget {
  const FriendRequestsScreen({super.key});

  Future<void> _accept(
    BuildContext context,
    WidgetRef ref,
    FriendRequest request,
  ) async {
    try {
      await ref
          .read(profileRepositoryProvider)
          .acceptFriendRequest(request.requesterId);
      ref.invalidate(incomingFriendRequestsProvider);
      ref.invalidate(friendStatusProvider(request.requesterId));
      ref.invalidate(feedProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('รับคำขอเป็นเพื่อนแล้ว')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('รับคำขอไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    }
  }

  Future<void> _decline(
    BuildContext context,
    WidgetRef ref,
    FriendRequest request,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ปฏิเสธคำขอเป็นเพื่อน?'),
        content: Text(
          'ต้องการปฏิเสธคำขอจาก ${request.requester.displayName} หรือไม่',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ปฏิเสธ'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(profileRepositoryProvider)
          .removeFriend(request.requesterId);
      ref.invalidate(incomingFriendRequestsProvider);
      ref.invalidate(friendStatusProvider(request.requesterId));
      ref.invalidate(feedProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ปฏิเสธคำขอไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(incomingFriendRequestsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('คำขอเป็นเพื่อน')),
      body: requests.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('โหลดคำขอไม่สำเร็จ\n${friendlyError(error)}')),
        data: (items) {
          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(incomingFriendRequestsProvider);
                await ref.read(incomingFriendRequestsProvider.future);
              },
              child: ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(child: Text('ยังไม่มีคำขอเป็นเพื่อน')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(incomingFriendRequestsProvider);
              await ref.read(incomingFriendRequestsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final request = items[index];
                return ListTile(
                  leading: UserAvatar(
                    name: request.requester.displayName,
                    url: request.requester.avatarUrl,
                  ),
                  title: Text(
                    request.requester.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '@${request.requester.username} ต้องการเป็นเพื่อนกับคุณ',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ProfileScreen(userId: request.requesterId),
                    ),
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: 'รับคำขอ',
                        onPressed: () => _accept(context, ref, request),
                        icon: const Icon(Icons.check_circle_outline),
                      ),
                      IconButton(
                        tooltip: 'ปฏิเสธ',
                        onPressed: () => _decline(context, ref, request),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
