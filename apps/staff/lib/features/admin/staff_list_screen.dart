import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/app_user.dart';
import '../../core/services/auth_provider.dart';
import '../../core/services/staff_service.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  Stream<List<AppUser>>? _usersStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _usersStream ??= context.read<StaffService>().watchUsers();
  }

  void _retry() {
    setState(() {
      _usersStream = context.read<StaffService>().watchUsers();
    });
  }

  Future<void> _toggle(BuildContext context, AppUser user) async {
    final nextActive = !user.active;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          nextActive ? 'Reactivate ${user.name}?' : 'Deactivate ${user.name}?',
        ),
        content: Text(
          nextActive
              ? 'They will be able to use the app again.'
              : 'They will be signed out and cannot use the app until '
                    'reactivated.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(nextActive ? 'Reactivate' : 'Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;
    try {
      await context.read<StaffService>().setActive(user, nextActive);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update this account.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = context.watch<AuthProvider>().user;
    return StaffScaffold(
      title: 'Staff',
      actions: [
        AppHeaderActionButton(
          label: 'Add staff',
          icon: AppIcons.add,
          onPressed: () => context.push('/admin/staff/new'),
        ),
      ],
      padded: false,
      child: StreamBuilder<List<AppUser>>(
        stream: _usersStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not load staff accounts.',
              onRetry: _retry,
            );
          }
          final users = snapshot.data ?? const <AppUser>[];
          if (users.isEmpty) {
            return EmptyView(
              title: 'No staff accounts',
              message: 'Add the first staff member by email.',
              icon: AppIcons.badge,
              action: AppPrimaryButton(
                'Add staff',
                onPressed: () => context.push('/admin/staff/new'),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              for (final user in users) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              user.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          AppPill(
                            user.isAdmin ? 'Admin' : 'Staff',
                            tone: user.isAdmin
                                ? AppPillTone.accent
                                : AppPillTone.neutral,
                          ),
                          const SizedBox(width: 6),
                          AppPill(
                            user.active ? 'Active' : 'Inactive',
                            tone: user.active
                                ? AppPillTone.success
                                : AppPillTone.muted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.email,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.muted),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: current?.docId == user.docId
                            ? Text(
                                'This is your account.',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.muted),
                              )
                            : TextButton(
                                onPressed: () => _toggle(context, user),
                                style: user.active
                                    ? AppButtonStyles.destructiveText(
                                        Theme.of(context).textTheme,
                                      )
                                    : AppButtonStyles.text(
                                        Theme.of(context).textTheme,
                                      ),
                                child: Text(
                                  user.active ? 'Deactivate' : 'Reactivate',
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}
