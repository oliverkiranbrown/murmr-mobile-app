import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A scrollable, toggleable list of [MurmrProfile] contacts.
///
/// Each row shows the contact's avatar thumbnail (fetched server-direct via
/// [profileThumbnailProvider]), display name, Matrix ID, and a selection
/// indicator that animates between checked and unchecked states.
///
/// Phone-only contacts (no [MurmrProfile.matrixUserId]) are shown with a phone
/// icon. They can be added to groups (stored in the phone-members state event)
/// but cannot be invited to Matrix rooms directly.
///
/// Tapping a row calls [onToggle] with that [MurmrProfile] — the caller is
/// responsible for updating [selectedIds] in response.
///
/// Used in:
/// - [GroupDrawer] step 1 — selecting members for a new/edited group.
/// - [InviteFriends] — the individual friends section of event creation.
///
/// [contacts] is the resolved list of contacts to display.
/// [selectedIds] is the set of Matrix user IDs currently selected/invited.
/// [onToggle] is called when the user taps a row.
class FriendPickerList extends ConsumerWidget {
  final List<MurmrProfile> contacts;
  final Set<String> selectedIds;
  final void Function(MurmrProfile) onToggle;

  const FriendPickerList({
    super.key,
    required this.contacts,
    required this.selectedIds,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (contacts.isEmpty) {
      return const Center(child: Text('No friends yet.'));
    }

    return ListView.builder(
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final p = contacts[index];
        final asyncPhoto = ref.watch(profileThumbnailProvider(p.matrixUserId));
        final isSelected = selectedIds.contains(p.selectionKey);
        //print('Building row for ${p.displayName} (Matrix ID: ${p.matrixUserId}, Phone: ${p.phoneNumber}, Selected: $isSelected)');
        final isPhoneOnly = p.matrixUserId == null;

        return ListTile(
          leading: asyncPhoto.when(
            data: (image) => shadcn.Avatar(
              initials: p.displayName.isNotEmpty
                  ? p.displayName[0].toUpperCase()
                  : '?',
              provider: image != null ? MemoryImage(image.data) : null,
              size: 50,
            ),
            error: (e, _) => const Icon(Icons.person),
            loading: () => const CircularProgressIndicator(strokeWidth: 2),
          ),
          title: Text(p.displayName),
          subtitle: Text(p.matrixUserId ?? p.phoneNumber ?? '').mono,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isPhoneOnly)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.phone, size: 14, color: Colors.grey),
                ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: isSelected
                    ? const Icon(
                        Icons.check_circle,
                        key: ValueKey('checked'),
                        color: Colors.green,
                      )
                    : const Icon(
                        Icons.radio_button_unchecked,
                        key: ValueKey('unchecked'),
                      ),
              ),
            ],
          ),
          onTap: () => onToggle(p),
        );
      },
    );
  }
}
