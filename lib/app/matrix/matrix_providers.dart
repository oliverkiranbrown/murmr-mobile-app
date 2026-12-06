// The Matrix provider surface, split by concern:
//
//   matrix_core_providers.dart                service, client, sync, profile updates
//   matrix_user_providers.dart                display names, avatars, directory search
//   matrix_friendship_request_providers.dart  pending friendship requests
//
// This file is the single import consumers already use, so splitting the
// above out leaves every call site untouched.
export 'matrix_core_providers.dart';
export 'matrix_friendship_request_providers.dart';
export 'matrix_user_providers.dart';
