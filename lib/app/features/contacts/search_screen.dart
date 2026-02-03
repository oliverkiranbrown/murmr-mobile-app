
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix_api_lite/generated/model.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import '../../../ui/components/search_bar.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchSheetState();
}

class _SearchSheetState extends ConsumerState<SearchScreen> {
  final searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // rebuild as user types, with debounce
    searchController.addListener(() {
      setState(() {}); // triggers rebuild so watch(directorySearchProvider(...)) updates
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = searchController.text;
    /// TODO: integrate this with your contacts so you have an integrated
    /// view of both users on murmr and just from your contact book
    /// Additionally, you could add other social networks (insta) after bridges
    final asyncResults = ref.watch(directorySearchProvider(query));

    return shadcn.ShadcnUI(
      child: Scaffold(
        appBar: AppBar(
          title: Text('Search').h4,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: ContactSearchBar(
                      controller: searchController,
                      hintText: 'Search for contacts',
                      onChanged: (_) {
                        // nothing extra needed — provider rebuilds automatically
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: asyncResults.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (profiles) {
                    if (profiles.isEmpty) {
                      return const Center(child: Text('No users found'));
                    }

                    return ListView.builder(
                      itemCount: profiles.length,
                      itemBuilder: (context, index) {
                        final p = profiles[index];
                        final asyncProfilePhoto = ref.watch(profileThumbnailProvider(p.userId));
                        return ListTile(
                          //leading: const Icon(shadcn.RadixIcons.person),
                          leading: asyncProfilePhoto.when(
                            data: (image) {
                              return shadcn.Avatar(
                                initials: p.displayName?.isNotEmpty ?? false
                                  ? p.displayName![0].toUpperCase()
                                  : p.userId[0].toUpperCase(),
                                  // show avatar if avalible
                                provider: image != null
                                  ? MemoryImage(image.data)
                                  : null,
                                size: 50,
                              );
                            }, 
                            error: (e, _) => Text('Error $e'), 
                            loading: () => CircularProgressIndicator()
                          ),
                          title: Text(p.displayName ?? p.userId),
                          subtitle: Text(p.userId),
                          onTap: () {
                            // When a user clicks on a profile
                            GoRouter.of(context).go('/contacts/search/${p.userId}');
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      )
    );
  }
}