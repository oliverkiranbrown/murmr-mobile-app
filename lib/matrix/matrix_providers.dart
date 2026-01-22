import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'matrix_service.dart';

/// Provide a single instance of MatrixService
final matrixServiceProvider = FutureProvider<MatrixService>((ref) async {
  final service = MatrixService();
  await service.init();
  return service;
});