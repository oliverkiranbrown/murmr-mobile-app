
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'edit_profile_photo_sheet.dart';

class ProfilePictureScreen extends HookConsumerWidget {
  const ProfilePictureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    
    final aysncImage = ref.watch(UserProfilePhotoProvider); 

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Profile Photo').h4,
        actions: [
          shadcn.IconButton.text(
            icon: Icon(shadcn.RadixIcons.pencil1), 
            onPressed: () {
              shadcn.openSheet(
                context: context, 
                builder: (context) {
                  return buildEditProfilePhotoSheet(context, ref);
                }, 
                position: shadcn.OverlayPosition.bottom
              );
            },
          )
        ]
      ),
      body: shadcn.ShadcnUI(
        child: aysncImage.when(
          data: (image) {
            return Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Image(
                  image: MemoryImage(image.data),
                  fit: BoxFit.cover,
                ),
              ),
            );
          }, 
          error: (e, _) => Center(child: Text('Error $e'),), 
          loading: () => CircularProgressIndicator()
        )
      )
    );
  }
}



