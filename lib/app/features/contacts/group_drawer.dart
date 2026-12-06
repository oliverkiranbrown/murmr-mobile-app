
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:murmr_mobile_app/app/features/contacts/group_drawer_steps.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/contact_providers.dart';
import 'package:murmr_mobile_app/shared/providers/group_provider.dart';
import 'package:murmr_mobile_app/shared/ui/friend_picker_list.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Two-step drawer for creating or editing a friend group.
///
/// **Step 1 — Select Members**: shows the current user's friends via
/// [FriendPickerList]. The "Next" button is disabled until ≥1 member is selected.
///
/// **Step 2 — Name & Avatar**: avatar picker (pre-populated from server when
/// editing) and a group name field. A delete icon in the AppBar lets the user
/// delete the group when editing. The "Create" / "Save" button is disabled
/// until the name is non-empty.
///
/// When [existingGroup] is provided the drawer starts pre-populated and saves
/// changes via [GroupsNotifier] actions rather than creating a new room.
///
/// When [initialSelectedIds] is provided (create mode only), the member
/// selection step opens with those contacts already ticked.
class GroupDrawer extends HookConsumerWidget {
  /// The group to edit, or null when creating a new group.
  final FriendGroup? existingGroup;

  /// Contact selection-keys to pre-tick in step 1 when creating a new group.
  ///
  /// Ignored when [existingGroup] is non-null (edit mode uses the group's
  /// existing member list instead).
  final Set<String> initialSelectedIds;

  const GroupDrawer({
    super.key,
    this.existingGroup,
    this.initialSelectedIds = const {},
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEditing = existingGroup != null;

    // Step state: false = select members, true = name & avatar.
    final onNameStep = useState(false);

    // Selection keys for chosen members — uses MurmrProfile.selectionKey
    // so Matrix and phone-only contacts are tracked uniformly.
    final selectedIds = useState<Set<String>>(
      isEditing
          ? existingGroup!.members.map((p) => p.selectionKey).toSet()
          : Set<String>.from(initialSelectedIds),
    );

    // Name text field controller, pre-populated when editing.
    final nameController = useTextEditingController(
      text: isEditing ? existingGroup!.name : '',
    );

    /// Description text field controller, pre-populated when editing.
    final descriptionController = useTextEditingController(
      text: isEditing ? existingGroup!.description ?? '' : '',
    );

    // Locally picked avatar image (null = keep existing / none).
    final pickedAvatar = useState<XFile?>(null);

    // Whether an async operation is in flight.
    final isLoading = useState(false);

    final asyncContacts = ref.watch(contactsProvider);

    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: onNameStep.value
          ? NameAvatarStep(
              nameController: nameController,
              descriptionController: descriptionController,
              pickedAvatar: pickedAvatar,
              existingRoomId: existingGroup?.roomId,
              isEditing: isEditing,
              isLoading: isLoading.value,
              onBack: () => onNameStep.value = false,
              onDelete: isEditing
                  ? () async {
                      isLoading.value = true;
                      try {
                        await ref
                            .read(groupsProvider.notifier)
                            .deleteGroup(existingGroup!.roomId);
                        if (context.mounted) {
                          await shadcn.closeDrawer(context);
                        }
                      } finally {
                        isLoading.value = false;
                      }
                    }
                  : null,
              onConfirm: () async {
                final name = nameController.text.trim();
                final description = descriptionController.text.trim();
                if (name.isEmpty) return;

                isLoading.value = true;
                try {
                  if (isEditing) {
                    await _saveEdits(
                      ref,
                      existingGroup!,
                      name,
                      description,
                      pickedAvatar.value,
                      selectedIds.value,
                      asyncContacts.value ?? [],
                    );
                  } else {
                    final allContacts = asyncContacts.value ?? [];
                    final selected = allContacts
                        .where(
                          (p) => selectedIds.value.contains(p.selectionKey),
                        )
                        .toList();
                    await ref
                        .read(groupsProvider.notifier)
                        .createGroup(
                          name,
                          description,
                          pickedAvatar.value,
                          selected,
                        );
                  }
                  if (context.mounted) {
                    await shadcn.closeDrawer(context);
                  }
                } finally {
                  isLoading.value = false;
                }
              },
            )
          : SelectMembersStep(
              asyncContacts: asyncContacts,
              selectedIds: selectedIds,
              isEditing: isEditing,
              onClose: () => shadcn.closeDrawer(context),
              onNext: () => onNameStep.value = true,
            ),
    );
  }

  /// Applies the minimal set of edits needed to update [group] to the new state.
  ///
  /// Only calls [GroupsNotifier] actions for fields that actually changed:
  /// rename if the name differs, update avatar if a new image was picked,
  /// invite newly selected members, kick deselected members.
  /// Applies the minimal set of edits needed to update [group] to the new state.
  ///
  /// Matrix members are added/removed granularly via [GroupsNotifier.addMember]
  /// and [GroupsNotifier.removeMember]. Phone-only members are re-written as a
  /// whole via [GroupsNotifier.updatePhoneMembers].
  Future<void> _saveEdits(
    WidgetRef ref,
    FriendGroup group,
    String name,
    String description,
    XFile? pickedAvatar,
    Set<String> newSelectedIds,
    List<MurmrProfile> allContacts,
  ) async {
    final notifier = ref.read(groupsProvider.notifier);

    if (name != group.name) {
      await notifier.renameGroup(group.roomId, name);
    }

    if (pickedAvatar != null) {
      await notifier.updateAvatar(group.roomId, pickedAvatar);
    }

    // Reconstruct the full MurmrProfile list for selected contacts
    final selectedProfiles = allContacts
        .where((p) => newSelectedIds.contains(p.selectionKey))
        .toList();

    /// Update the state event with new member list
    await notifier.updateMembers(
      group.roomId,
      group.copyWith(members: selectedProfiles),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 1: select members
// ---------------------------------------------------------------------------


// ---------------------------------------------------------------------------
// Step 2: name & avatar
// ---------------------------------------------------------------------------

