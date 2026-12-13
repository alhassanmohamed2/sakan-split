import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../models/apartment_group.dart';
import '../../providers/app_providers.dart';
import '../../providers/settings_provider.dart';
import '../onboarding/group_setup_screen.dart';
import '../sheets/add_expense_sheet.dart';
import '../widgets/ux_feedback_widgets.dart';
import 'dashboard_tab.dart';
import 'expenses_tab.dart';
import 'settlements_tab.dart';
import 'shopping_tab.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({
    super.key,
    required this.user,
    required this.group,
  });

  final User user;
  final ApartmentGroup group;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tabIndex = 0;

  void _copyInviteCode(BuildContext context, AppStrings s) {
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: widget.group.inviteCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${s.inviteCodeCopied} (${widget.group.inviteCode})'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showGroupSwitcher(BuildContext context) {
    final s = AppStrings.of(context);
    final groups = ref.read(userGroupsProvider).value ?? const [];
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.switchApartment,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            for (final g in groups)
              ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                selected: g.id == widget.group.id,
                leading: const Icon(Icons.apartment_rounded),
                title: Text(g.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${g.memberIds.length} ${s.roommates} • ${g.inviteCode}'),
                onTap: () {
                  ref.read(settingsProvider.notifier).selectGroup(g.id);
                  ref.read(selectedPeriodIdProvider.notifier).select(null);
                  Navigator.of(ctx).pop();
                },
              ),
            const Divider(height: 20),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        GroupSetupScreen(user: widget.user, allowBack: true),
                  ),
                );
              },
              icon: const Icon(Icons.add_home_rounded),
              label: Text('${s.createApartment} / ${s.join}'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final period = ref.watch(activePeriodProvider);
    final settings = ref.watch(settingsProvider);

    final currentMember = widget.group.members[widget.user.uid] ??
        GroupMember(
          uid: widget.user.uid,
          displayName: widget.user.displayName ?? 'Member',
          email: widget.user.email ?? '',
          role: widget.group.isLeader(widget.user.uid) ? 'leader' : 'member',
          joinedAt: DateTime.now(),
        );

    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: () => _showGroupSwitcher(context),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    widget.group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
              ],
            ),
          ),
        ),
        actions: [
          // 1-Tap Copy Invite Code Pill
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: InkWell(
              onTap: () => _copyInviteCode(context, s),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.group.inviteCode,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.copy_rounded,
                        size: 14, color: theme.colorScheme.primary),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) async {
              if (value == 'lang') {
                ref.read(settingsProvider.notifier).toggleLocale();
              } else if (value == 'theme') {
                final next = settings.themeMode == ThemeMode.dark
                    ? ThemeMode.light
                    : ThemeMode.dark;
                ref.read(settingsProvider.notifier).setThemeMode(next);
              } else if (value == 'signout') {
                await ref.read(authRepositoryProvider).signOut();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'lang',
                child: Row(
                  children: [
                    const Icon(Icons.translate_rounded, size: 18),
                    const SizedBox(width: 10),
                    Text(s.language),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'theme',
                child: Row(
                  children: [
                    Icon(
                      settings.themeMode == ThemeMode.dark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(s.theme),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'signout',
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded, size: 18),
                    const SizedBox(width: 10),
                    Text(s.signOut),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: period == null
          ? const DashboardSkeleton()
          : IndexedStack(
              index: _tabIndex,
              children: [
                DashboardTab(
                  group: widget.group,
                  period: period,
                  currentUserId: widget.user.uid,
                ),
                ExpensesTab(
                  group: widget.group,
                  period: period,
                  currentUserId: widget.user.uid,
                ),
                ShoppingTab(
                  group: widget.group,
                  period: period,
                  currentMember: currentMember,
                ),
                SettlementsTab(
                  group: widget.group,
                  period: period,
                  currentUserId: widget.user.uid,
                ),
              ],
            ),
      floatingActionButton: (period != null && period.isActive && _tabIndex != 2)
          ? FloatingActionButton.extended(
              onPressed: () => AddExpenseSheet.show(
                context,
                group: widget.group,
                period: period,
                currentMember: currentMember,
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(s.addExpense),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: s.tabDashboard,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: s.tabExpenses,
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_cart_outlined),
            selectedIcon: const Icon(Icons.shopping_cart_rounded),
            label: s.tabShopping,
          ),
          NavigationDestination(
            icon: const Icon(Icons.balance_outlined),
            selectedIcon: const Icon(Icons.balance_rounded),
            label: s.tabSplit,
          ),
        ],
      ),
    );
  }
}
