
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/user_status.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:matrix/matrix_api_lite/generated/model.dart';

class RequestsScreen extends ConsumerWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);
    final asyncRequests = ref.watch(outgoingRequestsProvider);

    return shadcn.ShadcnUI(
      child: Scaffold(
        appBar: AppBar(
          title: SafeArea(
            top: true,
            child: Column(
              children: [
                Text('Requests').h4,
              ],
            )
          ),
          actions: [
            IconButton(
              onPressed: () {
                /// Test
                asyncRequests.when(
                  error: (e, _) => Center(
                    child: Text('Error: $e'),
                  ), 
                  loading: () => Center(
                    child: CircularProgressIndicator(),
                  ),
                  data: (rooms) {
                    print(rooms);
                  }
                );
              },
              icon: Icon(shadcn.BootstrapIcons.markdown)
            )
          ],
        ),
        body: asyncRequests.when(
          error: (e, _) => Center(
            child: Text('Error: $e'),
          ), 
          loading: () => Center(
            child: CircularProgressIndicator(),
          ),
          data: (pendingRequests) {
            if (pendingRequests.isEmpty) {
              return Center(
                child: Text('No pending invites'),
              );
            }

            return ListView.builder(
              itemCount: pendingRequests.length,
              itemBuilder: (context, index) {
                final pendingRequest = pendingRequests[index];
                // TODO: might not be able to .requireValue here
                final relationship = ref.watch(
                  userRelationshipProvider(pendingRequest.other.id
                )).requireValue;
                /// Create a label for the inverse action
                final label = switch (relationship) {
                  FriendshipStatus.sentRequestAwaitingResponse => 'Cancel',
                  FriendshipStatus.recievedRequestCanRespond => 'Accept',
                  //Membership.ban => 'Blocked',
                  _ => 'Not implemented'
                };
                return ListTile(
                  leading: CircleAvatar(
                    child: Text(pendingRequest.other.id[1].toUpperCase()),
                  ),
                  title: Text(
                    pendingRequest.other.displayName 
                    ?? pendingRequest.other.id
                  ),
                  subtitle: Text(pendingRequest.other.id).muted,
                  trailing: TextButton(
                    onPressed: () async {
                      /// For this room, retract the creation and close
                      ref
                        .read(outgoingRequestsProvider.notifier)
                        .cancelRequest(pendingRequest);
                    }, 
                    child: Text(label)
                  ),
                  /// Tap contact to go to their contact page
                  onTap: () {
                    GoRouter.of(context).go('/contacts/requests/${pendingRequest.other.id}');
                  },
                );
              },
            );
          }
        )
      ),
    );
  }
}
