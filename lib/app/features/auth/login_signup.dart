import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:murmr_mobile_app/providers/auth_provider.dart';
import 'package:murmr_mobile_app/ui/tokens/colours.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

final isLoginViewProvider = NotifierProvider<LoginViewProvider, bool>(
  LoginViewProvider.new,
);

/// [Notifier] is the base class for a provider with a mutatable state.
/// [bool] is the type of state which this notifier changes.
class LoginViewProvider extends Notifier<bool> {
  @override
  bool build() => true;

  void toggle() {
    state = !state;
  }

  void setLogin() {
    state = true;
  }

  void setSignup() {
    state = false;
  }

  void setLoading() {
    state = false;
  }
}

class LoginSignupScreen extends ConsumerStatefulWidget {
  const LoginSignupScreen({super.key});

  @override
  ConsumerState<LoginSignupScreen> createState() => _LoginSignupScreenState();
}

class _LoginSignupScreenState extends ConsumerState<LoginSignupScreen> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(authStateProvider, (previous, next) {
      if (next is AsyncError) {
        final msg = next.error is Exception
            ? next.error.toString().replaceFirst('Exception: ', '')
            : 'Sign in failed. Please try again.';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = shadcn.Theme.of(context);
    final subtitleStyle = theme.typography.textMuted.copyWith(fontSize: 14);

    // ShadcnApp does not provide a Material Theme, so Material widgets like
    // Scaffold and AppBar fall back to their own white defaults. Set the
    // background explicitly so the login screen matches the rest of the app.
    final bg = AppColours.background;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        title: shadcn.Text('murmr').mono.h3,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Center(
            child: Text.rich(
              TextSpan(
                style: subtitleStyle,
                children: [
                  const TextSpan(text: 'Actually '),
                  const TextSpan(
                    text: 'social',
                    style: TextStyle(fontStyle: FontStyle.italic),
                  ),
                  const TextSpan(text: '  media'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            // maxHeight removed — SingleChildScrollView makes it unnecessary
            // and the old 600pt cap was clipping the buttons off-screen.
            constraints: const BoxConstraints(maxWidth: 365),
            child: shadcn.Form(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 220,
                    child: Image(
                      image: const AssetImage(
                        'assets/images/murmr-transparent-1024.png',
                      ),
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 40),

                  /// Manual login
                  shadcn.Button.primary(
                    onPressed: () async {
                      final auth = ref.read(authStateProvider.notifier);
                      await auth.signInWithOIDC();
                    },
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [Text('Sign in Manually')],
                    ),
                  ),
                  const SizedBox(height: 12),

                  shadcn.Button(
                    style: shadcn.ButtonVariance.ghost,
                    onPressed: () async {
                      final auth = ref.read(authStateProvider.notifier);
                      await auth.signInWithOIDC(register: true);
                    },
                    child: const Center(child: Text('Create Account')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
