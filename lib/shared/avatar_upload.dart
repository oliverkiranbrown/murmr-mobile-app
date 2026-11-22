import 'package:image_picker/image_picker.dart';
import 'package:matrix/matrix.dart';

/// Converts an [XFile] from [ImagePicker] into a [MatrixFile] ready for
/// upload via [Client.setAvatar] (user profile) or [Room.setAvatar] (room).
///
/// Reading the bytes and constructing [MatrixFile] is the common step shared
/// by all avatar-setting flows in the app. Callers pass the returned
/// [MatrixFile] directly to the appropriate SDK method:
///
/// ```dart
/// // User profile
/// await client.setAvatar(await xFileToMatrixFile(image));
///
/// // Room avatar
/// await room.setAvatar(await xFileToMatrixFile(image));
/// ```
///
/// [image] is the file selected by the user (e.g. from [ImagePicker]).
///
/// Throws if the file cannot be read.
Future<MatrixFile> xFileToMatrixFile(XFile image) async {
  final bytes = await image.readAsBytes();
  return MatrixFile(bytes: bytes, name: image.name);
}
