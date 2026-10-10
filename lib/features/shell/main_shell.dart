// วางไฟล์นี้ที่: lib/features/shell/main_shell.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/application/auth_controller.dart';
import '../feed/presentation/feed_screen.dart';
import '../chat/application/chat_providers.dart';
import '../notifications/application/notification_providers.dart';
import '../profile/presentation/profile_screen.dart';
import '../notifications/presentation/notifications_screen.dart';
import '../post/application/post_providers.dart';
import '../post/presentation/create_post_screen.dart';

/// โครงหลักของแอปหลัง login แล้ว
///
/// ปุ่ม "+" สร้างโพสต์อยู่ตรงกลางแถบด้านล่างแบบฝัง (docked) ตามที่ออกแบบไว้
/// ใน mockup ไม่ใช่ลอยมุมขวาล่างแบบ FAB ทั่วไป ทำได้โดยใช้
/// FloatingActionButtonLocation.centerDocked คู่กับ BottomAppBar ที่มี
/// shape เป็น CircularNotchedRectangle (สร้างรอยบากให้ปุ่มกลมฝังพอดี)
/// แทนการใช้ BottomNavigationBar ธรรมดา
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _selectedIndex = 0;

  // ใช้ IndexedStack แทน Navigator ธรรมดา เพื่อให้สลับแท็บไปมาแล้ว state
  // ของแต่ละแท็บ (เช่น ตำแหน่ง scroll ของฟีด) ไม่หายไป เหมือนแอป social
  // ทั่วไปที่กลับมาแท็บเดิมแล้วอยู่ตำแหน่งเดิม
  late final List<Widget> _tabs = [
    const FeedScreen(),
    const _PlaceholderTab(icon: Icons.groups_outlined, label: 'กลุ่มวิชา'),
    const NotificationsScreen(),
    // แท็บโปรไฟล์จริง (userId ว่าง = โปรไฟล์ตัวเอง) แทน _ProfileTab ชั่วคราวเดิม
    const ProfileScreen(),
  ];

  Future<void> _openCreatePost() async {
    // ปุ่มนี้อยู่ระดับ MainShell เลยกดสร้างโพสต์ได้จากทุกแท็บ ไม่ใช่แค่
    // ตอนอยู่แท็บฟีดเหมือนตอนที่ปุ่มเคยอยู่ใน feed_screen.dart
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const CreatePostScreen()));
    if (created == true) {
      // สั่งโหลดฟีดใหม่ แล้วสลับไปแท็บฟีดให้เห็นโพสต์ใหม่ทันที แม้ว่า
      // ตอนกดปุ่ม + จะอยู่แท็บอื่นอยู่ก็ตาม
      ref.invalidate(feedProvider);
      setState(() => _selectedIndex = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    // เปิดตัวซิงก์แจ้งเตือน + แชทไว้ตลอดที่ MainShell อยู่ (Realtime + timer สำรอง)
    ref.watch(notificationLiveSyncProvider);
    ref.watch(chatLiveSyncProvider);

    final primaryColor = Theme.of(context).colorScheme.primary;
    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _tabs),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreatePost,
        child: const Icon(Icons.add),
      ),
      // centerDocked วางปุ่มไว้กึ่งกลางแนวนอน และ "ฝัง" ลงไปครึ่งหนึ่งในแถบ
      // ด้านล่าง (แทนที่จะลอยอยู่เหนือแถบเฉยๆ แบบ endFloat ปกติ)
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        // CircularNotchedRectangle คือรูปทรงรอยบากโค้งมนรอบปุ่ม ทำให้แถบ
        // ด้านล่างไม่ถูกปุ่มทับตรงๆ แต่เว้นช่องโค้งรับปุ่มพอดี
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavBarItem(
              icon: Icons.home_outlined,
              label: 'ฟีด',
              selected: _selectedIndex == 0,
              selectedColor: primaryColor,
              mutedColor: mutedColor,
              onTap: () => setState(() => _selectedIndex = 0),
            ),
            _NavBarItem(
              icon: Icons.groups_outlined,
              label: 'กลุ่มวิชา',
              selected: _selectedIndex == 1,
              selectedColor: primaryColor,
              mutedColor: mutedColor,
              onTap: () => setState(() => _selectedIndex = 1),
            ),
            // ช่องว่างตรงกลางเว้นไว้ให้ปุ่ม + ที่ฝังอยู่ในรอยบาก ไม่ใส่
            // widget ใดๆ ทับตรงนี้ ไม่งั้นจะซ้อนกับปุ่ม
            const SizedBox(width: 48),
            _NavBarItem(
              icon: Icons.notifications_outlined,
              label: 'แจ้งเตือน',
              // ป้ายตัวเลขแจ้งเตือนที่ยังไม่อ่าน (มาจาก Realtime stream)
              badgeCount: ref.watch(unreadCountProvider),
              selected: _selectedIndex == 2,
              selectedColor: primaryColor,
              mutedColor: mutedColor,
              onTap: () => setState(() => _selectedIndex = 2),
            ),
            _NavBarItem(
              icon: Icons.person_outline,
              label: 'โปรไฟล์',
              selected: _selectedIndex == 3,
              selectedColor: primaryColor,
              mutedColor: mutedColor,
              onTap: () => setState(() => _selectedIndex = 3),
            ),
          ],
        ),
      ),
    );
  }
}

/// ปุ่มแท็บ 1 อัน ในแถบด้านล่างแบบ custom (แทนที่ BottomNavigationBarItem
/// เดิม เพราะ BottomNavigationBar ธรรมดาใช้คู่กับ BottomAppBar+notch ไม่ได้
/// ต้องประกอบ Row ของปุ่มเองแทน)
class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.mutedColor,
    required this.onTap,
    this.badgeCount = 0,
  });

  /// ตัวเลขบนมุมไอคอน (0 = ไม่แสดงป้าย)
  final int badgeCount;
  final IconData icon;
  final String label;
  final bool selected;
  final Color selectedColor;
  final Color mutedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? selectedColor : mutedColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Badge ของ Material 3 ซ้อนป้ายแดงบนไอคอน; isLabelVisible=false เมื่อไม่มีค้าง
            Badge(
              isLabelVisible: badgeCount > 0,
              label: Text(badgeCount > 99 ? '99+' : '$badgeCount'),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: color, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

/// แท็บชั่วคราวสำหรับฟีเจอร์ที่ยังไม่ได้ทำ (กลุ่มวิชา, แจ้งเตือน)
/// ลบทิ้งทีละแท็บเมื่อทำฟีเจอร์จริงเสร็จแล้ว
class _PlaceholderTab extends StatelessWidget {
  const _PlaceholderTab({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text('$label — เร็วๆ นี้'),
          ],
        ),
      ),
    );
  }
}

/// แท็บโปรไฟล์ชั่วคราว — มีแค่ปุ่มออกจากระบบไว้ทดสอบ flow logout
/// (จะแทนที่ด้วยหน้าโปรไฟล์เต็มรูปแบบตาม mockup_profile.png ในรอบถัดไป)
class _ProfileTab extends ConsumerWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(authRepositoryProvider);
    final email = repository.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('โปรไฟล์')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(email),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => repository.signOut(),
              child: const Text('ออกจากระบบ'),
            ),
          ],
        ),
      ),
    );
  }
}
