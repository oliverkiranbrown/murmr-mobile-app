import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_vodozemac/flutter_vodozemac.dart' as vod;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/app/router/router_provider.dart';
import 'package:murmr_mobile_app/shared/ui/tokens/colours.dart';
import 'package:murmr_mobile_app/shared/ui/tokens/typography.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Ran flutter_rust_bridge_codegen integrate
/// https://cjycode.com/flutter_rust_bridge/quickstart
/// Needed for MAS potentially?

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await vod.init();

  // .env is gitignored; release builds may not bundle it. A missing file
  // must not crash the app — event_share.dart falls back to PROD URLs.
  try {
    await dotenv.load();
  } catch (_) {}

  runApp(const ProviderScope(child: MyApp()));
}

/// The main app.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matrix = ref.watch(matrixServiceProvider);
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
        home: Scaffold(child: Center(child: Text('Initialisation Error: $e'))),
      ),
      loading: () => ShadcnApp(
        home: Scaffold(child: Center(child: CircularProgressIndicator())),
      ),
    );
  }
}
