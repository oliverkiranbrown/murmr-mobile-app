import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'app/router/routes.dart';

void main() {
  runApp(const MyApp());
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




