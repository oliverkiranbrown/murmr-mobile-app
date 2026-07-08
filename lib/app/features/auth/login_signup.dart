import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:murmr_mobile_app/providers/auth_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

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
      if (next is AsyncError && mounted) {
        final msg = next.error is Exception
            ? next.error.toString().replaceFirst('Exception: ', '')
            : 'Sign in failed. Please try again.';
        // Use shadcn toast — ScaffoldMessenger is not available in ShadcnApp.
        showToast(
          context: context,
          builder: (context, overlay) => Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(msg),
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitleStyle = theme.typography.textMuted.copyWith(fontSize: 14);

    // shadcn Scaffold + AppBar inherit the ShadcnApp theme automatically,
    // so the background and header colour match the rest of the app.
    return Scaffold(
      headers: [
        AppBar(
          title: Text('murmr').mono.h3,
          subtitle: Text.rich(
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
      ],
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 365),
            child: Form(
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
                  Button.primary(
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
                  Button(
                    style: ButtonVariance.ghost,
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
