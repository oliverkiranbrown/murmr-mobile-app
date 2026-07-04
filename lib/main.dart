import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:murmr_mobile_app/ui/tokens/colours.dart';
import 'package:murmr_mobile_app/ui/tokens/typography.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:flutter_vodozemac/flutter_vodozemac.dart' as vod;
import 'app/router/router_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Ran flutter_rust_bridge_codegen integrate
/// https://cjycode.com/flutter_rust_bridge/quickstart
/// Needed for MAS potentially?

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await vod.init();
  await dotenv.load();

  runApp(const ProviderScope(child: MyApp()));
}

/// The main app.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    /// Make the connection to ESS
    final matrix = ref.read(matrixServiceProvider);
    final router = ref.watch(routerProvider);

    return matrix.when(
      /// Main app entry point.
      data: (_) => ShadcnApp.router(
        routerConfig: router,
        title: 'Murmr: actually *social* media',
        theme: ThemeData(
          colorScheme: MurmrColorSchemes.warmPeach,
          typography: typography,
        ),
      ),
      error: (e, _) => ShadcnApp(
        home: Scaffold(child: Center(child: Text("Initialisation Error: $e"))),
      ),
      loading: () => ShadcnApp(
        home: Scaffold(child: Center(child: CircularProgressIndicator())),
      ),
    );
  }
}
