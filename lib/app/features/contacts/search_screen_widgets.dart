import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/ui/cached_avatar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Shown when the directory search itself failed.
class SearchErrorState extends StatelessWidget {
  const SearchErrorState({super.key});

  @override
  Widget build(BuildContext context) {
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
}

/// Shown before the user has typed anything.
class SearchPromptState extends StatelessWidget {
  const SearchPromptState({super.key});

  @override
  Widget build(BuildContext context) {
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
}

/// Shown when a query matched nobody, in either source.
///
/// [query] — the query as typed, for the 'no results' message.
class SearchEmptyState extends StatelessWidget {
  const SearchEmptyState({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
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
            'No results for "$query"',
            style: TextStyle(color: Colors.grey[500], fontSize: 15),
          ),
        ],
      ),
    );
  }
}

/// A single row in the search results list.
///
/// Shows the [CachedAvatar], display name, subtitle (Matrix ID or phone
/// number), and optionally an "Invite" chip for phone-only contacts.
class SearchResultTile extends ConsumerWidget {
  const SearchResultTile({
    super.key,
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
