import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:murmr_mobile_app/providers/auth_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

final isLoginViewProvider = NotifierProvider<LoginViewProvider, bool>(LoginViewProvider.new);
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
    //final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            shadcn.Text('Welcome to murmr').h3,
            SizedBox(height: 4,),
            shadcn.Text('Actually social media', style: TextStyle(fontSize: 2),).textMuted
          ],
        ),
      ),
      body: Padding(
        padding: EdgeInsetsGeometry.all(16),
        child: Center(
          child: shadcn.Card(
            child: Padding(
              padding: const EdgeInsets.all(0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 365),
                child: shadcn.Form(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      /// Big logo
                      Icon(
                        shadcn.LucideIcons.bird,
                        size: 240,
                      ),
                      SizedBox(height: 40,),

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
                          children: [
                            Text('Sign in Manually'),
                          ],
                        )
                      ),
                      SizedBox(height: 12,),

                      // Already have account
                      shadcn.Button(
                        style: shadcn.ButtonVariance.ghost, 

                        onPressed: () async {
                          /// Register an account
                          final auth = ref.read(authStateProvider.notifier);
                          await auth.signInWithOIDC(register: true);
                          
                        },
                        child: Center(
                          child: Text('Create Account'),
                        )
                        // implement user registration later
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      )
    );
  }
}