import 'package:hudl_mobile_app/matrix/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'app/router/routes.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

/// The main app.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    /// Make the connection to ESS
    print('hello');
    final matrix = ref.watch(matrixServiceProvider);

    print(matrix.toString());

    return matrix.when(
      /// Main app entry point. 
      data: (_) => ShadcnApp.router(
        routerConfig: router,
        title: 'Murmr: actually *social* media',
        theme: ThemeData(
          colorScheme: ColorSchemes.lightOrange
        ),
      ),
      error: (e, _) => ShadcnApp(
        home: Scaffold(child: Center(
          child: Text("Initialisation Error: $e"),
        )),
      ), 
      loading: () => ShadcnApp(
        home: Scaffold(child: Center(
          child: CircularProgressIndicator()
        )),
      ),
    );
  }
}




