import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'app/router/routes.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

/// The main app.
class MyApp extends StatelessWidget {
  /// Constructs a [Home]
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ShadcnApp.router(
      routerConfig: router, 
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorSchemes.lightOrange
      ),
    );
  }
}




