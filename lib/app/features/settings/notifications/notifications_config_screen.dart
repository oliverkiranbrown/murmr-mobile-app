
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/auth/auth_provider.dart';
import 'package:hudl_mobile_app/app/features/home/home_screen.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class NotificationsSettingsScreen extends HookConsumerWidget {
  const NotificationsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // TODO: implement build
    final userProfile = ref.watch(userProfileProvider);

    return userProfile.when(
      data: (user) => Scaffold(
        appBar: AppBar(
          title: shadcn.Text('Notifications').h4,
        ),
        body: shadcn.ShadcnUI(
          child: Padding(
            padding: EdgeInsetsGeometry.all(16),
            child: Center(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  shadcn.Avatar(
                    initials: user.displayname ?? 'N/A',
                    provider: const NetworkImage(
                      'https://avatars.githubusercontent.com/u/64018564?v=4',
                    ),
                    size: 128,
                  ),
                  shadcn.Button.text(child: Text('Edit')),
                  SizedBox(height: 32,),
                  //Text(user.displayname ?? 'No Display Name').h4
                  _inputPopup(
                    label: 'Username',
                    data: user.displayname ?? 'No Display Name'
                  )
                ],
              ),
            )
          )
        )
      ), 
      error: (e, _) => Center(child: Text(e.toString()),), 
      loading: () => Center(child: shadcn.CircularProgressIndicator(),)
    );
  }

  Widget _inputPopup({
    required String label, 
    required String data,
  }) {
    return shadcn.ShadcnUI(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          SizedBox(height: 8,),
          TextButton(
            onPressed: () {
            // implement function
            }, 
            child: Text(data).h4
          )
        ],
      )
    );
  }
}

