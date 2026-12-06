import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/ui/friend_picker_list.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Internal widget for the member-selection step of [GroupDrawer].
///
/// Delegates the contact list to [FriendPickerList]. "Next" is disabled until
/// at least one member is selected.
class SelectMembersStep extends ConsumerWidget {
  final AsyncValue<List<MurmrProfile>> asyncContacts;
  final ValueNotifier<Set<String>> selectedIds;
  final bool isEditing;
  final VoidCallback onClose;
  final VoidCallback onNext;

  const SelectMembersStep({
    super.key,
    required this.asyncContacts,
    required this.selectedIds,
    required this.isEditing,
    required this.onClose,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canProceed = selectedIds.value.isNotEmpty;

    return Column(
      children: [
        AppBar(
          title: Center(
            child: shadcn.Text(isEditing ? 'Edit Members' : 'Create Group').h4,
          ),
          leading: Tooltip(
            message: 'Close',
            child: shadcn.IconButton(
              icon: const Icon(Icons.close),
              variance: shadcn.ButtonStyle.ghost(),
              onPressed: onClose,
            ),
          ),
          actions: [
            Tooltip(
              message: 'Next',
              child: shadcn.IconButton(
                icon: const Icon(Icons.chevron_right),
                variance: shadcn.ButtonStyle.ghost(),
                onPressed: canProceed ? onNext : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: shadcn.ShadcnUI(
            child: asyncContacts.when(
              data: (contacts) => FriendPickerList(
                contacts: contacts,
                selectedIds: selectedIds.value,
                onToggle: (p) {
                  final key = p.selectionKey;
                  final next = Set<String>.from(selectedIds.value);
                  next.contains(key) ? next.remove(key) : next.add(key);
                  selectedIds.value = next;
                },
              ),
              error: (e, _) => Center(child: Text('Error: $e')),
              loading: () => const Center(child: CircularProgressIndicator()),
            ),
          ),
        ),
        const SizedBox(height: 16),
        shadcn.ShadcnUI(
          child: shadcn.Card(
            padding: const EdgeInsets.all(24),
            child: shadcn.Button(
              enabled: canProceed,
              style: const shadcn.ButtonStyle(
                variance: shadcn.ButtonVariance.secondary,
                size: shadcn.ButtonSize.normal,
              ),
              onPressed: canProceed ? onNext : null,
              child: const Text('Next'),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
