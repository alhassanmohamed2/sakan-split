import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/app_error_mapper.dart';
import '../../providers/app_providers.dart';
import '../../providers/settings_provider.dart';
import '../wallet/add_personal_expense_sheet.dart';
import '../wallet/personal_wallet_view.dart';

class GroupSetupScreen extends ConsumerStatefulWidget {
  const GroupSetupScreen({
    super.key,
    required this.user,
    this.allowBack = false,
  });

  final User user;
  final bool allowBack;

  @override
  ConsumerState<GroupSetupScreen> createState() => _GroupSetupScreenState();
}

class _GroupSetupScreenState extends ConsumerState<GroupSetupScreen> {
  final _nameCtrl = TextEditingController();
  final _periodCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  String _currency = 'EGP';
  late DateTime _startDate;
  late DateTime _endDate;
  bool _busy = false;
  bool _isCreateMode = true;

  static const _currencies = ['EGP', 'SAR', 'AED', 'USD', 'EUR', 'GBP', 'KWD', 'QAR'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0);
    _periodCtrl.text = DateFormat('MMMM yyyy').format(now);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _periodCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final group = await ref.read(firestoreRepositoryProvider).createGroup(
            user: widget.user,
            name: _nameCtrl.text,
            currency: _currency,
            initialPeriodTitle: _periodCtrl.text.trim().isEmpty
                ? DateFormat('MMMM yyyy').format(_startDate)
                : _periodCtrl.text,
            periodStart: _startDate,
            periodEnd: _endDate,
          );
      await ref.read(settingsProvider.notifier).selectGroup(group.id);
      if (mounted && widget.allowBack) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        final s = AppStrings.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppErrorMapper.toUserMessage(e, isArabic: s.isArabic)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _joinGroup() async {
    final s = AppStrings.of(context);
    if (_codeCtrl.text.trim().length < 4) return;
    setState(() => _busy = true);
    try {
      final group = await ref.read(firestoreRepositoryProvider).joinGroupByCode(
            user: widget.user,
            inviteCode: _codeCtrl.text,
          );
      if (group == null) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.invalidInviteCode)));
        }
        return;
      }
      await ref.read(settingsProvider.notifier).selectGroup(group.id);
      if (mounted && widget.allowBack) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        final s = AppStrings.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppErrorMapper.toUserMessage(e, isArabic: s.isArabic)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.allowBack,
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(settingsProvider.notifier).toggleLocale(),
            icon: const Icon(Icons.translate_rounded, size: 18),
            label: Text(s.language),
          ),
          if (!widget.allowBack)
            IconButton(
              onPressed: () => ref.read(authRepositoryProvider).signOut(),
              icon: const Icon(Icons.logout_rounded),
              tooltip: s.signOut,
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Icon(Icons.apartment_rounded,
                size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              '${s.welcome}, ${widget.user.displayName ?? ''}',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              s.setupSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),

            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.add_home_rounded),
                  label: Text(s.create),
                ),
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.key_rounded),
                  label: Text(s.join),
                ),
              ],
              selected: {_isCreateMode},
              onSelectionChanged: (v) =>
                  setState(() => _isCreateMode = v.first),
            ),
            const SizedBox(height: 24),

            if (_isCreateMode) ...[
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: s.apartmentName,
                  hintText: s.apartmentNameHint,
                  prefixIcon: const Icon(Icons.home_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _currency,
                decoration: InputDecoration(
                  labelText: s.currency,
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
                items: _currencies
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _currency = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _periodCtrl,
                decoration: InputDecoration(
                  labelText: s.firstPeriodTitle,
                  prefixIcon: const Icon(Icons.calendar_month_outlined),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _createGroup,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.rocket_launch_rounded),
                label: Text(s.createApartment),
              ),
            ] else ...[
              TextField(
                controller: _codeCtrl,
                textCapitalization: TextCapitalization.characters,
                maxLength: 6,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                ),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  labelText: s.inviteCode,
                  hintText: 'ABC123',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _joinGroup,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login_rounded),
                label: Text(s.joinApartment),
              ),
            ],
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (ctx) => Scaffold(
                      appBar: AppBar(title: Text(s.myPrivateWallet)),
                      body: PersonalWalletView(
                        currentUserId: widget.user.uid,
                        currency: _currency,
                      ),
                      floatingActionButton: FloatingActionButton.extended(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        onPressed: () => AddPersonalExpenseSheet.show(
                          ctx,
                          currency: _currency,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(s.addPersonalExpense),
                      ),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.lock_rounded, color: Color(0xFF4F46E5)),
              label: Text(s.myPrivateWallet),
            ),
          ],
        ),
      ),
    );
  }
}
