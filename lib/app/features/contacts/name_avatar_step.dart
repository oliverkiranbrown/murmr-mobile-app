import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import 'package:murmr_mobile_app/app/features/contacts/group_avatar_picker.dart';
import 'package:murmr_mobile_app/app/features/contacts/group_delete_dialog.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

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
                  onPressed: () => showDeleteGroupDialog(
                    context,
                    onDelete: () => onDelete?.call(),
                  ),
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
                GroupAvatarPicker(
                  initials: nameController.text.trim().isNotEmpty
                      ? nameController.text.trim()[0].toUpperCase()
                      : '?',
                  avatarProvider: avatarProvider,
                  onPicked: (image) => pickedAvatar.value = image,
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
}
