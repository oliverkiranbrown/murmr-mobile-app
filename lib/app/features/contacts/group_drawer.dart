import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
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
          ? _NameAvatarStep(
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
          : _SelectMembersStep(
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

/// Internal widget for the member-selection step of [GroupDrawer].
///
/// Delegates the contact list to [FriendPickerList]. "Next" is disabled until
/// at least one member is selected.
class _SelectMembersStep extends ConsumerWidget {
  final AsyncValue<List<MurmrProfile>> asyncContacts;
  final ValueNotifier<Set<String>> selectedIds;
  final bool isEditing;
  final VoidCallback onClose;
  final VoidCallback onNext;

  const _SelectMembersStep({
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

// ---------------------------------------------------------------------------
// Step 2: name & avatar
// ---------------------------------------------------------------------------

/// Internal widget for the name-and-avatar step of [GroupDrawer].
///
/// When [existingRoomId] is non-null (edit mode), the avatar is pre-populated
/// by watching [roomAvatarProvider] directly from the server — the same
/// approach used by [UserProfilePhotoNotifier] to avoid serving stale cache.
/// Picking a new image via the gallery overrides the server avatar with a
/// local preview.
///
/// When [onDelete] is non-null (edit mode), a delete icon is shown in the
/// AppBar. Tapping it shows a confirmation dialog before calling [onDelete].
class _NameAvatarStep extends HookConsumerWidget {
  final TextEditingController nameController;
  final TextEditingController descriptionController;
  final ValueNotifier<XFile?> pickedAvatar;

  /// Room ID of the group being edited, used to fetch the current avatar
  /// server-direct. Null when creating a new group.
  final String? existingRoomId;

  final bool isEditing;
  final bool isLoading;
  final VoidCallback onBack;

  /// Called when the user confirms deletion (after a dialog). Null for create.
  final Future<void> Function()? onDelete;

  final VoidCallback onConfirm;

  const _NameAvatarStep({
    required this.nameController,
    required this.descriptionController,
    required this.pickedAvatar,
    required this.existingRoomId,
    required this.isEditing,
    required this.isLoading,
    required this.onBack,
    required this.onDelete,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nameEmpty = useState(nameController.text.trim().isEmpty);
    final descriptionEmpty = useState(
      descriptionController.text.trim().isEmpty,
    );
    useEffect(() {
      void listener() {
        nameEmpty.value = nameController.text.trim().isEmpty;
        descriptionEmpty.value = descriptionController.text.trim().isEmpty;
      }

      nameController.addListener(listener);
      return () => nameController.removeListener(listener);
    }, [nameController]);

    // Fetch the current room avatar from the server so edits are reflected
    // immediately — same pattern as userProfilePhotoProvider.
    final asyncServerAvatar = existingRoomId != null
        ? ref.watch(roomAvatarProvider(existingRoomId!))
        : const AsyncData<FileResponse?>(null);

    // Determine which image to show: locally picked > server-fetched > initials.
    ImageProvider? avatarProvider;
    if (pickedAvatar.value != null) {
      avatarProvider = FileImage(File(pickedAvatar.value!.path));
    } else if (asyncServerAvatar.asData?.value != null) {
      avatarProvider = MemoryImage(asyncServerAvatar.asData!.value!.data);
    }

    final canConfirm = !nameEmpty.value && !isLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppBar(
          title: Center(
            child: shadcn.Text(isEditing ? 'Edit Group' : 'Name Group').h4,
          ),
          leading: Tooltip(
            message: 'Back',
            child: shadcn.IconButton(
              icon: const Icon(Icons.chevron_left),
              variance: shadcn.ButtonStyle.ghost(),
              onPressed: onBack,
            ),
          ),
          actions: [
            if (onDelete != null)
              Tooltip(
                message: 'Delete group',
                child: shadcn.IconButton(
                  icon: const Icon(Icons.delete_outline),
                  variance: shadcn.ButtonStyle.ghost(),
                  onPressed: () => _confirmDelete(context),
                ),
              ),
          ],
        ),

        // Scrollable body — keeps text fields visible when the keyboard appears.
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              0,
              24,
              0,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar picker — tapping opens the image gallery.
                Center(
                  child: GestureDetector(
                    onTap: () async {
                      final picker = ImagePicker();
                      final image = await picker.pickImage(
                        source: ImageSource.gallery,
                      );
                      if (image != null) pickedAvatar.value = image;
                    },
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        shadcn.Avatar(
                          initials: nameController.text.trim().isNotEmpty
                              ? nameController.text.trim()[0].toUpperCase()
                              : '?',
                          provider: avatarProvider,
                          size: 80,
                        ),
                        Container(
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(4),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                shadcn.ShadcnUI(
                  child: shadcn.TextField(
                    controller: nameController,
                    placeholder: const Text('Group name'),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                  ),
                ),
                const SizedBox(height: 16),

                shadcn.ShadcnUI(
                  child: shadcn.TextField(
                    controller: descriptionController,
                    placeholder: const Text('Group description'),
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                  ),
                ),
              ],
            ),
          ),
        ),

        shadcn.ShadcnUI(
          child: shadcn.Card(
            padding: const EdgeInsets.all(24),
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : shadcn.Button(
                    enabled: canConfirm,
                    style: const shadcn.ButtonStyle(
                      variance: shadcn.ButtonVariance.secondary,
                      size: shadcn.ButtonSize.normal,
                    ),
                    onPressed: canConfirm ? onConfirm : null,
                    child: Center(child: Text(isEditing ? 'Save' : 'Create')),
                  ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  /// Shows a confirmation dialog; calls [onDelete] if the user confirms.
  void _confirmDelete(BuildContext context) {
    shadcn.showDialog<void>(
      context: context,
      builder: (ctx) => shadcn.AlertDialog(
        title: const Text('Delete group?'),
        content: const Text(
          'This will remove the group. Your friendships are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onDelete?.call();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
