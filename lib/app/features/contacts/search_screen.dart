import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/app/features/contacts/search_results.dart';
import 'package:murmr_mobile_app/app/features/contacts/search_screen_widgets.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/contact_providers.dart';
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
      return const SearchErrorState();
    }

    if (query.isEmpty) {
      return const SearchPromptState();
    }

    final items = buildSearchItems(
      matrix: asyncMatrix.value ?? [],
      phone: asyncPhone.value ?? [],
      query: query,
    );

    if (items.isEmpty) {
      return SearchEmptyState(query: _debouncedQuery);
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        if (item is HeaderItem) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
            child: shadcn.Text(item.label).muted.small.mono,
          );
        }
        final profileItem = item as ProfileItem;
        return SearchResultTile(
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
