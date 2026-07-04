import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:murmr_mobile_app/providers/auth_provider.dart';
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

    return Scaffold(
      appBar: AppBar(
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
      body: Padding(
        padding: EdgeInsetsGeometry.all(16),
        child: Center(
          child: shadcn.Card(
            borderWidth: 0,
            child: Padding(
              padding: const EdgeInsets.all(0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 365, maxHeight: 600),
                child: shadcn.Form(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      /// Big logo
                      // Icon(
                      //   shadcn.LucideIcons.bird,
                      //   size: 240,
                      // ),
                      Image(
                        image: AssetImage(
                          'assets/images/murmr-transparent-1024.png',
                        ),
                      ),
                      SizedBox(height: 50),

                      // // QR Code login
                      // shadcn.Button.primary(
                      //   onPressed: () {
                      //     /// Do the following (copying element)
                      //     /// 1. Pull up a draw explaining what's happening
                      //     /// 2. Link to camera and scan QR code
                      //   },
                      //   child: Row(
                      //     mainAxisAlignment: MainAxisAlignment.center,
                      //     children: [
                      //       Icon(Icons.qr_code),
                      //       SizedBox(width: 8,),
                      //       Text('Sign in with QR code'),
                      //     ],
                      //   )
                      // ),
                      // SizedBox(height: 12,),

                      /// Manual login
                      shadcn.Button.primary(
                        /// Deep link to MAS login
                        onPressed: () async {
                          ///
                          final auth = ref.read(authStateProvider.notifier);
                          await auth.signInWithOIDC();
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [Text('Sign in Manually')],
                        ),
                      ),
                      SizedBox(height: 12),

                      // Already have account
                      shadcn.Button(
                        style: shadcn.ButtonVariance.ghost,

                        onPressed: () async {
                          /// Register an account
                          final auth = ref.read(authStateProvider.notifier);
                          await auth.signInWithOIDC(register: true);
                        },
                        child: Center(child: Text('Create Account')),
                        // implement user registration later
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
