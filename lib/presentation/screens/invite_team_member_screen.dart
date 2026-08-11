import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../feature/business/domain/business_model.dart';
import '../providers/business_provider.dart';

/// FR-BUS-016 – Invite Team Members via email with an assigned role.
/// Invitation stays "Pending" (TeamMember.isPending) until accepted —
/// in the real system this would trigger a Supabase email invite;
/// here it's added directly to the team list with isPending = true.
class InviteTeamMemberScreen extends ConsumerStatefulWidget {
  final String businessId;
  const InviteTeamMemberScreen({super.key, required this.businessId});

  @override
  ConsumerState<InviteTeamMemberScreen> createState() => _InviteTeamMemberScreenState();
}

class _InviteTeamMemberScreenState extends ConsumerState<InviteTeamMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  TeamRole _role = TeamRole.salesStaff;
  bool _isSending = false;

  Future<void> _handleInvite() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSending = true);

    await ref.read(businessProvider.notifier).inviteTeamMember(
      widget.businessId,
      _nameController.text.trim(),
      _emailController.text.trim(),
      _role,
    );

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invitation sent to ${_emailController.text.trim()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Invite Team Member')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  label: 'Full Name',
                  controller: _nameController,
                  prefixIcon: Icons.person_outline,
                  validator: (v) => Validators.required(v, field: 'Name'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Email Address',
                  controller: _emailController,
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 18),

                const Text('Assign Role', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                ...TeamRole.values.where((r) => r != TeamRole.owner).map((role) {
                  return RadioListTile<TeamRole>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(role.label, style: const TextStyle(fontSize: 13.5)),
                    value: role,
                    groupValue: _role,
                    onChanged: (v) => setState(() => _role = v!),
                  );
                }),
                const SizedBox(height: 24),

                CustomButton(
                  label: 'Send Invitation',
                  icon: Icons.send_outlined,
                  isLoading: _isSending,
                  onPressed: _handleInvite,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}