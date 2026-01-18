import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'matrix_service.dart';

/// Provide a single instance of MatrixService
final matrixServiceProvider = Provider<MatrixService>((ref) {
  return MatrixService();
});

/// Ensure you init MatrixService only once
final matrixInitProvider = FutureProvider<void>((ref) async {
  final matrix = ref.read(matrixServiceProvider);
  await matrix.init(); // makes the connection to ESS
});