
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import '../../../ui/components/search_bar.dart';

class BuildSearchSheet extends ConsumerStatefulWidget {
  const BuildSearchSheet({super.key});

  @override
  ConsumerState<BuildSearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends ConsumerState<BuildSearchSheet> {
  final searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // Optional: rebuild as user types, with debounce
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
    final asyncResults = ref.watch(directorySearchProvider(query));

    return shadcn.ShadcnUI(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => shadcn.closeSheet(context),
                  icon: const Icon(shadcn.RadixIcons.chevronLeft),
                ),
                const SizedBox(width: 8),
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
                      return ListTile(
                        //leading: const Icon(shadcn.RadixIcons.person),
                        leading: shadcn.Avatar(
                          initials: p.displayName?.isNotEmpty ?? false
                            ? p.displayName![0].toUpperCase()
                            : p.userId[0].toUpperCase(),
                            // show avatar if avalible
                          provider: p.avatarUrl != null ? NetworkImage(p.avatarUrl.toString()) : null,
                          size: 40,
                        ),
                        title: Text(p.displayName ?? p.userId),
                        subtitle: Text(p.userId),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
