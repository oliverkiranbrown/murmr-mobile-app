
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/auth/auth_provider.dart';
//import 'package:hudl_mobile_app/app/features/home/home_screen.dart';
import 'package:hudl_mobile_app/matrix/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import './edit_profile_photo_sheet.dart';

class ProfileSettingsScreen extends HookConsumerWidget {
  const ProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // TODO: implement build
    final userProfile = ref.watch(userProfileProvider);
    final matrix = ref.watch(matrixServiceProvider.future);

    return userProfile.when(
      data: (user) => Scaffold(
        appBar: AppBar(
          title: shadcn.Text('Profile').h4,
        ),
        body: shadcn.ShadcnUI(
          child: Padding(
            padding: EdgeInsetsGeometry.all(16),
            child: Center(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      // Enable a full sized view of profile photo
                      print('enable view of profile photo');

                      

                      print(matrix.runtimeType);
                      print(matrix.runtimeType);
                    },
                    child: shadcn.Avatar(
                      initials: user.displayname ?? 'N/A',
                      provider: const NetworkImage(
                        'https://avatars.githubusercontent.com/u/64018564?v=4',
                      ),
                      size: 128,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      // Popup to edit profile pic
                      shadcn.openSheet(
                        context: context, 
                        builder: (context) {
                          // Build the bottom sheet for editing profile photo
                          return buildEditProfilePhotoSheet(context, ref);
                        }, 
                        position: shadcn.OverlayPosition.bottom
                      
                      );
                    },
                    child: shadcn.Button.text(child: Text('Edit')),
                  ),
                  SizedBox(height: 32,),
                  //Text(user.displayname ?? 'No Display Name').h4
                  _inputDisplay(title: 'Display Name'),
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

  // Widget _inputDisplayTest({
  //   required String title,
  //   required UserProfile user,
  //   required WidgetRef ref
  // }) {
  //   final controller = useTextEditingController();

  //   // Seed inital value
  //   useEffect(() {
  //     controller.text = user.displayname ?? '';
  //     return null;
  //   });

  //   // Future<void> save() async {
  //   //   ProfileFieldsCapability(enabled: )
  //   //   final matrix = await ref.read(matrixServiceProvider.future);
      
  //   //   //await matrix.Api.
  //   // }
  // }


  Widget _inputDisplay({
    required String title,
  }) {
    return shadcn.ShadcnUI(
      child: Padding(
        padding: EdgeInsetsGeometry.all(16),
        child: SizedBox(
          child: Column(
            // Top bar title
            children: [
              Text(title),
              Card(
                margin: EdgeInsets.all(16),
                child: shadcn.TextField(
                  placeholder: Text('hello'),
                ),
              )
            ],
          ),
        ),
      )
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

