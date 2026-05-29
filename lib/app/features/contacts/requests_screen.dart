import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Displays all pending friendship requests in two sections:
/// incoming (requests the current user can accept or decline) and
/// outgoing (requests the current user has sent and can cancel).
class RequestsScreen extends ConsumerWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(matrixSyncProvider);

    final asyncIncoming = ref.watch(incomingRequestsProvider);
    final asyncOutgoing = ref.watch(outgoingRequestsProvider);

    final isLoading = asyncIncoming.isLoading || asyncOutgoing.isLoading;
    final hasError = asyncIncoming.hasError || asyncOutgoing.hasError;

    return shadcn.ShadcnUI(
      child: Scaffold(
        appBar: AppBar(title: SafeArea(top: true, child: Text('Requests').h4)),
        body: () {
          if (isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (hasError) {
            final err = asyncIncoming.error ?? asyncOutgoing.error;
            return Center(child: Text('Error: $err'));
          }

          final incoming = asyncIncoming.value ?? [];
          final outgoing = asyncOutgoing.value ?? [];

          if (incoming.isEmpty && outgoing.isEmpty) {
            return const Center(child: Text('No pending requests'));
          }

          return ListView(
            children: [
              if (incoming.isNotEmpty) ...[
                _SectionHeader(label: 'Incoming'),
                ...incoming.map(
                  (req) => ListTile(
                    leading: CircleAvatar(
                      child: Text(req.other.id[1].toUpperCase()),
                    ),
                    title: Text(req.other.displayName ?? req.other.id),
                    subtitle: Text(req.other.id).muted.mono,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(incomingRequestsProvider.notifier)
                                .acceptRequest(req);
                          },
                          child: const Text('Accept'),
                        ),
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(incomingRequestsProvider.notifier)
                                .declineRequest(req);
                          },
                          child: const Text('Decline'),
                        ),
                      ],
                    ),
                    onTap: () => GoRouter.of(
                      context,
                    ).go('/contacts/requests/${req.other.id}'),
                  ),
                ),
              ],
              if (outgoing.isNotEmpty) ...[
                _SectionHeader(label: 'Outgoing'),
                ...outgoing.map(
                  (req) => ListTile(
                    leading: CircleAvatar(
                      child: Text(req.other.id[1].toUpperCase()),
                    ),
                    title: Text(req.other.displayName ?? req.other.id),
                    subtitle: Text(req.other.id).muted.mono,
                    trailing: TextButton(
                      onPressed: () async {
                        await ref
                            .read(outgoingRequestsProvider.notifier)
                            .cancelRequest(req);
                      },
                      child: const Text('Cancel'),
                    ),
                    onTap: () => GoRouter.of(
                      context,
                    ).go('/contacts/requests/${req.other.id}'),
                  ),
                ),
              ],
            ],
          );
        }(),
      ),
    );
  }
}

/// A simple section header row used to label the incoming/outgoing groups.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(label).muted.small.mono,
    );
  }
}
