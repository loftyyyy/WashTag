import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/auth_provider.dart';

class StaffScaffold extends StatelessWidget {
  const StaffScaffold({
    super.key,
    required this.title,
    required this.child,
    this.titleWidget,
    this.actions,
    this.showNav = true,
    this.showBack = false,
    this.padded = true,
    this.appBarColor,
    this.headerDivider = false,
    this.floatingActionButton,
  });

  final String title;
  final Widget? titleWidget;
  final Widget child;
  final List<Widget>? actions;
  final bool showNav;
  final bool showBack;
  final bool padded;
  final Color? appBarColor;
  final bool headerDivider;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final path = GoRouterState.of(context).uri.path;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: appBarColor,
        title: titleWidget ?? Text(title),
        automaticallyImplyLeading: showBack,
        bottom: headerDivider
            ? const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: AppColors.border),
              )
            : null,
        actions: [
          if (showNav)
            IconButton(
              tooltip: 'Log out',
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout, size: 20),
              style: IconButton.styleFrom(
                minimumSize: const Size(40, 40),
                padding: const EdgeInsets.all(8),
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ...?actions,
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: padded
            ? Padding(padding: const EdgeInsets.all(24), child: child)
            : child,
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: showNav
          ? AppBottomNav(isAdmin: isAdmin, path: path)
          : null,
    );
  }
}

Future<void> _confirmLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text('You will return to the staff login screen.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Log out'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await context.read<AuthProvider>().signOut();
  if (context.mounted) context.go('/login');
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.isAdmin, required this.path});

  final bool isAdmin;
  final String path;

  @override
  Widget build(BuildContext context) {
    final items = isAdmin
        ? const [
            (Icons.space_dashboard_outlined, 'Dashboard', '/admin'),
            (Icons.receipt_long_outlined, 'Orders', '/staff/orders'),
            (Icons.inventory_2_outlined, 'Inventory', '/staff/inventory'),
            (Icons.badge_outlined, 'Staff', '/admin/staff'),
          ]
        : const [
            (Icons.receipt_long_outlined, 'Orders', '/staff/orders'),
            (Icons.add_circle_outline, 'New order', '/staff/new'),
            (Icons.inventory_2_outlined, 'Inventory', '/staff/inventory'),
          ];

    int selected = 0;
    if (isAdmin) {
      if (path.startsWith('/staff/inventory') ||
          path.startsWith('/admin/inventory')) {
        selected = 2;
      } else if (path.startsWith('/admin/staff')) {
        selected = 3;
      } else if (path == '/admin' || path.startsWith('/admin/settings')) {
        selected = 0;
      } else {
        selected = 1;
      }
    } else if (path.startsWith('/staff/new')) {
      selected = 1;
    } else if (path.startsWith('/staff/inventory')) {
      selected = 2;
    } else {
      selected = 0;
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: BottomNavigationBar(
        currentIndex: selected,
        onTap: (index) {
          if (index == selected) return;
          context.go(items[index].$3);
        },
        items: [
          for (final item in items)
            BottomNavigationBarItem(
              icon: Icon(item.$1, size: 22),
              label: item.$2,
            ),
        ],
      ),
    );
  }
}
