import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hudl_mobile_app/app/features/auth/auth_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:go_router/go_router.dart';
import '../../../matrix/matrix_service.dart';
import '../../../matrix/matrix_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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




class LoginSignupScreen extends ConsumerWidget {
  LoginSignupScreen({super.key});

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loginState = ref.watch(isLoginViewProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Welcome to hudl!').h3,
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

                      /// Email Field
                      _inputField(
                        label: 'Email Address',
                        hint: 'example@gmail.com',
                        theme: theme,
                        controller: _emailController,
                        icon: Icons.email_outlined,
                      ),
                      const SizedBox(height: 20),

                      /// Password Field
                      _inputField(
                        label: 'Password',
                        hint: 'Enter your password',
                        controller: _passwordController,
                        theme: theme,
                        obscureText: true,
                        icon: Icons.lock_outline,
                      ),
                      const SizedBox(height: 20),

                      // Signup Button
                      _signupButton(context, theme, ref),
                      const SizedBox(height: 24),

                      // Already have account
                      //_signinText(context, theme),
                      const shadcn.Button(
                        style: shadcn.ButtonVariance.ghost, 
                        child: Text('Sign up')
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
  
  /// Input infomation carefully
  Widget _inputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required ThemeData theme,
    bool obscureText = false,
    IconData? icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            prefixIcon: icon != null
                ? Icon(icon, color: theme.colorScheme.primary)
                : null,
            hintText: hint,
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: .5),
            ),
            filled: true,
            fillColor: theme.colorScheme.surface,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 20,
              horizontal: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  // -------------------
  // Signup Button
  // -------------------
  Widget _signupButton(BuildContext context, ThemeData theme, WidgetRef ref) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: theme.colorScheme.primary,
        elevation: 6,
        shadowColor: theme.colorScheme.primary.withValues(alpha: 0.3),
      ),
      onPressed: () async {
        // Sign the user up to a matrix account
        // Create some state for loading with a rotating screen...
        try {
          final matrix = await ref.read(matrixServiceProvider.future);

          // await matrix.register( 
          //   username: _emailController.text, 
          //   password: _passwordController.text
          // );
          
          // await matrix.testingMSC2964(
          //   username: _emailController.text, 
          //   password: _passwordController.text
          // );

          await ref.read(authStateProvider.notifier).signIn(
            _emailController.text, 
            _passwordController.text
          );

          // await matrix.login(
          //   username: _emailController.text, 
          //   password: _passwordController.text
          // );

          print('Success!');


          //GoRouter.of(context).go('/home');

        } catch (e) {
          print('Error: ${e}');
        } finally {
          // set the loading state to false
        }
      },
      child: Text(
        'Login',
        style: theme.textTheme.bodyLarge?.copyWith(
          color: theme.colorScheme.onPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }
}

