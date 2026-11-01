import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme_mode_provider.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/change_email_screen.dart';

/// Application settings such as theme selection, login email, and logout.
///
/// This widget only coordinates navigation and small UI preferences. Auth
/// mutations are delegated to [AuthRepository] so the settings page does not
/// contain direct Supabase implementation details.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      appBar: AppBar(title: const Text('ตั้งค่า')),
      body: ListView(
        children: [
          SwitchListTile(
            secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
            title: const Text('ธีมมืด'),
            subtitle: Text(isDark ? 'กำลังใช้ธีมมืด' : 'กำลังใช้ธีมสว่าง'),
            value: isDark,
            onChanged: (value) {
              ref.read(themeModeProvider.notifier).state = value
                  ? ThemeMode.dark
                  : ThemeMode.light;
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('เปลี่ยนอีเมล'),
            subtitle: Text(
              ref.read(authRepositoryProvider).currentUser?.email ??
                  'ยังไม่มีอีเมล',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () {
              final email = ref.read(authRepositoryProvider).currentUser?.email;
              if (email == null || email.isEmpty) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChangeEmailScreen(currentEmail: email),
                ),
              );
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('ออกจากระบบ'),
            onTap: () async {
              try {
                await ref.read(authRepositoryProvider).signOut();
                if (context.mounted) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              } on AuthException catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('ออกจากระบบไม่สำเร็จ: ${error.message}'),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
