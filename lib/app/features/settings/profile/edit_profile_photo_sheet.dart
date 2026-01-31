import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/auth/auth_provider.dart';
import 'package:hudl_mobile_app/matrix/matrix_providers.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:image_picker/image_picker.dart';

Widget buildEditProfilePhotoSheet(BuildContext context, WidgetRef ref) {

  return shadcn.ShadcnUI(
    child: SizedBox(
      height: 300,
      child: Container(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Edit Profile Picture').h4,
            SizedBox(height: 16,),
            shadcn.Button.text(
              onPressed: () async {
                // choose a photo
                print('choosing photo');

                final picker = ImagePicker();

                final XFile? image = 
                  await picker.pickImage(source: ImageSource.gallery);
                
                if (image == null) return;

                final bytes = await image.readAsBytes();

                final matrix = await ref.read(matrixServiceProvider.future);

                final matrixFile = MatrixFile(
                  bytes: bytes, 
                  name: image.name,
                  //mimeType: image.mimeType ?? 'image/jpg',
                );

                await matrix.client.setAvatar(matrixFile);

                // Refresh profile UI
                //ref.invalidate(userProfileProvider);

                final userId = ref.watch(userIdProvider);

                if (userId == null) return;

                final result = await matrix.client.getProfileField(
                  userId, 'avatar_url'
                );

                print(result.entries);
                print(userId);

                final test = await matrix.client.getUserProfile(userId);
                print(test.avatarUrl);
                print(test.displayname);

                final test2 = await ref.watch(userProfileProvider.future);
                print(test2.displayname);
                print(test2.avatarUrl);

                // now try access profile
                //final userProfile = await ref.watch(userProfileProvider.future);

                //print(userProfile.avatarUrl);
          

              },
              child: Text('Choose Photo')
            )
          ],
        ),
      ),
    )
  );
}