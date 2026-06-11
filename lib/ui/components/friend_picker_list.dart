import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A scrollable, searchable, toggleable list of [MurmrProfile] contacts.
///
/// Renders a search field at the top that filters contacts by display name,
/// followed by a scrollable list with a visible scroll indicator on the right.
/// Each row shows the contact's avatar thumbnail (fetched server-direct via
/// [profileThumbnailProvider]), display name, Matrix ID or phone number, and a
/// selection indicator that animates between checked and unchecked states.
///
/// Phone-only contacts (no [MurmrProfile.matrixUserId]) are shown with a phone
/// icon. They can be added to groups but cannot be invited to Matrix rooms.
///
/// Tapping a row calls [onToggle] with that [MurmrProfile] — the caller is
/// responsible for updating [selectedIds] in response.
///
/// Used in:
/// - [GroupDrawer] step 1 — selecting members for a new/edited group.
/// - [InviteFriends] — the individual friends section of event creation.
///
/// [contacts] is the full list of contacts to display (filtering is internal).
/// [selectedIds] is the set of selection keys currently selected/invited.
/// [onToggle] is called when the user taps a row.
class FriendPickerList extends HookConsumerWidget {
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
    final searchController = useTextEditingController();
    final query = useState('');
    final scrollController = useScrollController();

    useEffect(() {
      void listener() => query.value = searchController.text;
      searchController.addListener(listener);
      return () => searchController.removeListener(listener);
    }, [searchController]);

    final filtered = query.value.isEmpty
        ? contacts
        : contacts
              .where(
                (p) => p.displayName.toLowerCase().contains(
                  query.value.toLowerCase(),
                ),
              )
              .toList();

    return Column(
      children: [
        // ── Search field ─────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              const Icon(Icons.search, size: 18, color: Color(0xFF797D86)),
              const SizedBox(width: 8),
              Expanded(
                child: shadcn.TextField(
                  controller: searchController,
                  placeholder: const Text('Search contacts'),
                ),
              ),
            ],
          ),
        ),

        // ── Contact list ──────────────────────────────────────────────────
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    query.value.isEmpty
                        ? 'No friends yet.'
                        : 'No results for "${query.value}".',
                    style: const TextStyle(color: Color(0xFF797D86)),
                    textAlign: TextAlign.center,
                  ),
                )
              : Scrollbar(
                  controller: scrollController,
                  thumbVisibility: true,
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final p = filtered[index];
                      final asyncPhoto = ref.watch(
                        profileThumbnailProvider(p.matrixUserId),
                      );
                      final isSelected = selectedIds.contains(p.selectionKey);
                      final isPhoneOnly = p.matrixUserId == null;

                      return ListTile(
                        leading: asyncPhoto.when(
                          data: (image) => shadcn.Avatar(
                            initials: p.displayName.isNotEmpty
                                ? p.displayName[0].toUpperCase()
                                : '?',
                            provider: image != null
                                ? MemoryImage(image.data)
                                : null,
                            size: 50,
                          ),
                          error: (e, _) => const Icon(Icons.person),
                          loading: () =>
                              const CircularProgressIndicator(strokeWidth: 2),
                        ),
                        title: Text(p.displayName),
                        subtitle: Text(
                          p.matrixUserId ?? p.phoneNumber ?? '',
                        ).mono,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isPhoneOnly)
                              const Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: Icon(
                                  Icons.phone,
                                  size: 14,
                                  color: Colors.grey,
                                ),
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
                  ),
                ),
        ),
      ],
    );
  }
}
