import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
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
class NameAvatarStep extends HookConsumerWidget {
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

  const NameAvatarStep({
    super.key,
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
