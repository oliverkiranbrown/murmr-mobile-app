import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A scrollable, toggleable list of [Profile] contacts.
///
/// Each row shows the contact's avatar thumbnail (fetched server-direct via
/// [profileThumbnailProvider]), display name, Matrix ID, and a selection
/// indicator that animates between checked and unchecked states.
///
/// Tapping a row calls [onToggle] with that [Profile] — the caller is
/// responsible for updating [selectedIds] in response.
///
/// Used in:
/// - [GroupDrawer] step 1 — selecting members for a new/edited group.
/// - [InviteFriends] — the individual friends section of event creation.
///
/// [contacts] is the resolved list of friends to display.
/// [selectedIds] is the set of user IDs currently selected/invited.
/// [onToggle] is called when the user taps a row.
class FriendPickerList extends ConsumerWidget {
  final List<Profile> contacts;
  final Set<String> selectedIds;
  final void Function(Profile) onToggle;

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
        final asyncPhoto = ref.watch(profileThumbnailProvider(p.userId));
        final isSelected = selectedIds.contains(p.userId);

        return ListTile(
          leading: asyncPhoto.when(
            data: (image) => shadcn.Avatar(
              initials: p.displayName?.isNotEmpty ?? false
                  ? p.displayName![0].toUpperCase()
                  : p.userId[0].toUpperCase(),
              provider: image != null ? MemoryImage(image.data) : null,
              size: 50,
            ),
            error: (e, _) => const Icon(Icons.person),
            loading: () =>
                const CircularProgressIndicator(strokeWidth: 2),
          ),
          title: Text(p.displayName ?? p.userId),
          subtitle: Text(p.userId),
          trailing: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: isSelected
                ? const Icon(Icons.check_circle,
                    key: ValueKey('checked'), color: Colors.green)
                : const Icon(Icons.radio_button_unchecked,
                    key: ValueKey('unchecked')),
          ),
          onTap: () => onToggle(p),
        );
      },
    );
  }
}
