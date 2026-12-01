import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/app_user.dart';
import '../../core/services/staff_service.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class AddStaffScreen extends StatefulWidget {
  const AddStaffScreen({super.key});

  @override
  State<AddStaffScreen> createState() => _AddStaffScreenState();
}

class _AddStaffScreenState extends State<AddStaffScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  UserRole _role = UserRole.staff;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<StaffService>().addStaff(
            name: _name.text,
            email: _email.text,
            role: _role,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Staff member added.')),
      );
      context.pop();
    } on StaffException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not add this staff member.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StaffScaffold(
      title: 'Add staff',
      showBack: true,
      showNav: false,
      child: Form(
        key: _formKey,
        child: ListView(
          children: [
            Text(
              'Add the Google email they will sign in with. They can only '
              'access the app after this record exists.',
              style:
                  theme.textTheme.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[
              CalloutBox(
                tone: AppPillTone.warning,
                child: Text(_error!),
              ),
              const SizedBox(height: 16),
            ],
            LabeledField(
              label: 'Full name',
              child: TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Staff name'),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Enter the name.'
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            LabeledField(
              label: 'Google email',
              child: TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'name@gmail.com'),
                validator: (value) {
                  final email = (value ?? '').trim();
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch(email)) {
                    return 'Enter a valid email.';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 20),
            LabeledField(
              label: 'Role',
              child: Wrap(
                spacing: 8,
                children: [
                  for (final role in UserRole.values)
                    ChoiceChip(
                      label: Text(role == UserRole.admin ? 'Admin' : 'Staff'),
                      selected: _role == role,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _role = role),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            AppPrimaryButton(
              'Add staff',
              busy: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
