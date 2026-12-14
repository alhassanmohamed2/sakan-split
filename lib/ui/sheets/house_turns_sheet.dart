import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/apartment_group.dart';
import '../../providers/app_providers.dart';

class HouseTurnsSheet extends ConsumerStatefulWidget {
  const HouseTurnsSheet({
    super.key,
    required this.groupId,
    required this.currentMember,
  });

  final String groupId;
  final GroupMember currentMember;

  static Future<void> show(
    BuildContext context, {
    required String groupId,
    required GroupMember currentMember,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => HouseTurnsSheet(
        groupId: groupId,
        currentMember: currentMember,
      ),
    );
  }

  @override
  ConsumerState<HouseTurnsSheet> createState() => _HouseTurnsSheetState();
}

class _HouseTurnsSheetState extends ConsumerState<HouseTurnsSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _addChore([String? preset]) async {
    final text = (preset ?? _ctrl.text).trim();
    if (text.isEmpty) return;
    if (preset == null) _ctrl.clear();
    HapticFeedback.lightImpact();
    await ref.read(firestoreRepositoryProvider).addChore(
          groupId: widget.groupId,
          title: text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final group = ref.watch(activeGroupProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    if (group == null) return const SizedBox.shrink();
    final members = group.memberList;
    final chores = group.chores;

    final quickIdeas = s.isArabic
        ? ['رمي الزبالة', 'قارورة المياه 19L', 'تنظيف المطبخ', 'تنظيف الحمام']
        : ['Take out trash', '19L Water Jug', 'Kitchen cleaning', 'Bathroom'];

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            s.houseTurns,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            s.houseTurnsSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  onSubmitted: (_) => _addChore(),
                  decoration: InputDecoration(
                    hintText: s.addChoreHint,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _addChore,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (chores.isEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: quickIdeas
                  .map((idea) => ActionChip(
                        avatar: const Icon(Icons.add_task_rounded, size: 16),
                        label: Text(idea),
                        onPressed: () => _addChore(idea),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
            Text(
              s.noChoresYet,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ] else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: chores.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final chore = chores[index];
                  final assigned = members.isNotEmpty
                      ? members[chore.currentTurnIndex % members.length]
                      : widget.currentMember;
                  final isMyTurn = assigned.uid == widget.currentMember.uid;

                  return Card(
                    color: isMyTurn
                        ? theme.colorScheme.primary.withValues(alpha: 0.08)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 19,
                            backgroundColor:
                                theme.colorScheme.primary.withValues(alpha: 0.15),
                            child: Text(
                              assigned.initials,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  chore.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${s.currentTurn}: ${assigned.displayName}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isMyTurn
                                        ? AppColors.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                    fontWeight: isMyTurn
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              ref
                                  .read(firestoreRepositoryProvider)
                                  .rotateChoreTurn(
                                    groupId: widget.groupId,
                                    choreId: chore.id,
                                    completedById: widget.currentMember.uid,
                                    completedByName:
                                        widget.currentMember.displayName,
                                  );
                            },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 38),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            child: Text(
                              s.markDoneNext,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            onPressed: () => ref
                                .read(firestoreRepositoryProvider)
                                .deleteChore(
                                  groupId: widget.groupId,
                                  choreId: chore.id,
                                ),
                            icon: const Icon(Icons.close_rounded, size: 18),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
