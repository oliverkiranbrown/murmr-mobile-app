
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class RequestsScreen extends ConsumerWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          data: (rooms) {
            if (rooms.isEmpty) {
              return Center(
                child: Text('No pending invites'),
              );
            }

            return ListView.builder(
              itemCount: rooms.length,
              itemBuilder: (context, index) {
                final room = rooms[index];

                final other = room
                  .getParticipants()
                  .firstWhere((m) => m.id != 
                    ref.read(matrixServiceProvider).value!.client.userID);

                return ListTile(
                  leading: CircleAvatar(
                    child: Text(other.id[1].toUpperCase()),
                  ),
                  title: Text(other.displayName ?? other.id),
                  subtitle: Text('Pending request'),
                );
              },
            );
          }
        )
      ),
    );
  }
}
