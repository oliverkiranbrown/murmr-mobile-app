import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
//import 'app/router/router_provider.dart';
import 'app/router/router_provider.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Ran flutter_rust_bridge_codegen integrate
/// https://cjycode.com/flutter_rust_bridge/quickstart
/// Needed for MAS potentially?

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  //await RustLib.init();

  runApp(const ProviderScope(child: MyApp()));
}

/// The main app.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    /// Make the connection to ESS
    final matrix = ref.watch(matrixServiceProvider);
    final router = ref.watch(routerProvider);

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




