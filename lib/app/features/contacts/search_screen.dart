import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/contact_providers.dart';
import 'package:murmr_mobile_app/shared/ui/cached_avatar.dart';
import 'package:murmr_mobile_app/shared/ui/search_bar.dart';
import 'package:murmr_mobile_app/shared/ui/share_app_sheet.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Unified search screen that merges Matrix user-directory results with the
/// user's phone contacts into a single ranked list.
///
/// Matrix results (existing murmr users) appear first; phone-only contacts
/// appear beneath with an "Invite" badge so the user can distinguish them.
/// A 400 ms debounce prevents a directory call on every keystroke.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _debouncedQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onQueryChanged);
  }

  void _onQueryChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() => _debouncedQuery = _searchController.text.trim());
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onQueryChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncMatrixResults = ref.watch(
      directorySearchProvider(_debouncedQuery),
    );
    final asyncPhoneContacts = ref.watch(phoneContactsProvider);

    return shadcn.ShadcnUI(
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Scaffold(
          appBar: AppBar(title: const Text('Search').h4),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ContactSearchBar(
                  controller: _searchController,
                  hintText: 'Name, username, or phone number',
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _buildResultList(
                    asyncMatrixResults,
                    asyncPhoneContacts,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultList(
    AsyncValue<List<Profile>> asyncMatrix,
    AsyncValue<List<MurmrProfile>> asyncPhone,
  ) {
    final query = _debouncedQuery.toLowerCase();

    // Show spinner only while loading the initial Matrix query.
    if (asyncMatrix.isLoading && query.isNotEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (asyncMatrix.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              'Search failed. Please try again.',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    if (query.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              shadcn.RadixIcons.magnifyingGlass,
              size: 48,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 12),
            Text(
              'Search for people on murmr\nor from your contacts',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500], fontSize: 15),
            ),
          ],
        ),
      );
    }

    // Matrix directory results converted to MurmrProfile.
    final matrixProfiles = (asyncMatrix.value ?? [])
        .map(MurmrProfile.fromMatrixProfile)
        .toList();

    // Phone contacts filtered by query (name or number substring match).
    final phoneProfiles = (asyncPhone.value ?? []).where((p) {
      final name = p.displayName.toLowerCase();
      final phone = p.phoneNumber ?? '';
      return name.contains(query) || phone.contains(query);
    }).toList();

    // Deduplicate phone contacts already present in Matrix results by phone.
    final matrixPhones = matrixProfiles
        .map((p) => p.phoneNumber)
        .whereType<String>()
        .toSet();
    final matrixIds = matrixProfiles
        .map((p) => p.matrixUserId)
        .whereType<String>()
        .toSet();
    final uniquePhone = phoneProfiles.where((p) {
      if (p.matrixUserId != null && matrixIds.contains(p.matrixUserId)) {
        return false;
      }
      if (p.phoneNumber != null && matrixPhones.contains(p.phoneNumber)) {
        return false;
      }
      return true;
    }).toList();

    final allResults = [...matrixProfiles, ...uniquePhone];

    if (allResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              shadcn.RadixIcons.magnifyingGlass,
              size: 48,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 12),
            Text(
              'No results for "$_debouncedQuery"',
              style: TextStyle(color: Colors.grey[500], fontSize: 15),
            ),
          ],
        ),
      );
    }

    // Section headers: "On murmr" and "From your contacts".
    final items = <_SearchItem>[];
    if (matrixProfiles.isNotEmpty) {
      items.add(_HeaderItem('On murmr'));
      for (final p in matrixProfiles) {
        items.add(_ProfileItem(p, isPhoneOnly: false));
      }
    }
    if (uniquePhone.isNotEmpty) {
      items.add(_HeaderItem('From your contacts'));
      for (final p in uniquePhone) {
        items.add(_ProfileItem(p, isPhoneOnly: true));
      }
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        if (item is _HeaderItem) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
            child: shadcn.Text(item.label).muted.small.mono,
          );
        }
        final profileItem = item as _ProfileItem;
        return _SearchResultTile(
          profile: profileItem.profile,
          isPhoneOnly: profileItem.isPhoneOnly,
          onTap: () {
            FocusScope.of(context).unfocus();
            GoRouter.of(context).go(
              '/contacts/search/${Uri.encodeComponent(profileItem.profile.selectionKey)}',
              extra: profileItem.profile,
            );
          },
          onInviteTap: profileItem.isPhoneOnly
              ? () {
                  FocusScope.of(context).unfocus();
                  final profile = profileItem.profile;
                  showShareSheet(
                    context,
                    url: 'https://murmr.coop',
                    message:
                        "Hey ${profile.firstName}! I'm offa insta, but you can catch me here - https://murmr.coop. It'd be rad if you joined 🕊️",
                    title: 'Invite ${profile.firstName}',
                    displayUrl: 'murmr.coop',
                  );
                }
              : null,
        );
      },
    );
  }
}

// --- List item types ---------------------------------------------------------

sealed class _SearchItem {}

final class _HeaderItem extends _SearchItem {
  final String label;
  _HeaderItem(this.label);
}

final class _ProfileItem extends _SearchItem {
  final MurmrProfile profile;
  final bool isPhoneOnly;
  _ProfileItem(this.profile, {required this.isPhoneOnly});
}

// --- Tile widget -------------------------------------------------------------

/// A single row in the search results list.
///
/// Shows the [CachedAvatar], display name, subtitle (Matrix ID or phone
/// number), and optionally an "Invite" chip for phone-only contacts.
class _SearchResultTile extends ConsumerWidget {
  const _SearchResultTile({
    required this.profile,
    required this.isPhoneOnly,
    this.onTap,
    this.onInviteTap,
  });

  final MurmrProfile profile;
  final bool isPhoneOnly;
  final VoidCallback? onTap;
  final VoidCallback? onInviteTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncPhoto = ref.watch(
      profileThumbnailProvider(profile.matrixUserId),
    );

    return ListTile(
      leading: CachedAvatar(
        photo: asyncPhoto,
        initials: profile.displayName.isNotEmpty
            ? profile.displayName[0].toUpperCase()
            : '?',
        size: 46,
      ),
      title: Text(profile.displayName),
      subtitle: Text(profile.matrixUserId ?? profile.phoneNumber ?? '').mono,
      trailing: isPhoneOnly
          ? GestureDetector(
              onTap: onInviteTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Invite',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}
