
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import '../../../../providers/matrix_providers.dart';

/// Account settings screen — delegates all sensitive account actions to the
/// MAS web UI, opened via flutter_web_auth_2 (ASWebAuthenticationSession on
/// iOS, Chrome Custom Tabs on Android).
///
/// Using ASWebAuthenticationSession (not SFSafariViewController / url_launcher)
/// is critical on iOS: only ASWebAuthenticationSession shares the OIDC browser
/// session cookies established during login, so the user is not prompted to
/// sign in again inside the account management page. This mirrors the approach
/// documented in Element X iOS's OIDCAccountSettingsPresenter.
///
/// Action buttons are shown only for actions advertised by the server in
/// account_management_actions_supported (MSC4191). If the server returns no
/// account_management_uri (e.g. not running MAS), the screen degrades
/// gracefully with an informational message.
class AccountSettingsScreen extends HookConsumerWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileUrl = useState<String?>(null);
    final sessionsUrl = useState<String?>(null);
    final crossSigningUrl = useState<String?>(null);
    final isLoading = useState(true);

    useEffect(() {
      Future<void> fetchUrls() async {
        final matrix = await ref.read(matrixServiceProvider.future);
        profileUrl.value =
            await matrix.getAccountManagementUrl(action: 'org.matrix.profile');
        sessionsUrl.value = await matrix.getAccountManagementUrl(
            action: 'org.matrix.sessions_list');
        crossSigningUrl.value = await matrix.getAccountManagementUrl(
            action: 'org.matrix.cross_signing_reset');
        isLoading.value = false;
      }

      fetchUrls();
      return null;
    }, []);

    Future<void> openMasPage(String url) async {
      try {
        // flutter_web_auth_2 uses ASWebAuthenticationSession on iOS
        // (prefersEphemeralWebBrowserSession defaults to false, sharing the
        // OIDC cookie) and Chrome Custom Tabs on Android — matching Element X.
        // MAS does not redirect back to murmr://auth after account actions, so
        // the session ends when the user closes the browser, producing a
        // CANCELED exception which we treat as a normal close.
        await FlutterWebAuth2.authenticate(
          url: url,
          callbackUrlScheme: 'murmr',
        );
      } on PlatformException catch (e) {
        if (e.code == 'CANCELED') return;
        rethrow;
      }
    }

    final hasAnyAction = profileUrl.value != null ||
        sessionsUrl.value != null ||
        crossSigningUrl.value != null;

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Account').h4,
      ),
      body: shadcn.ShadcnUI(
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: isLoading.value
              ? const Center(child: CircularProgressIndicator())
              : !hasAnyAction
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.manage_accounts_outlined, size: 48),
                          const SizedBox(height: 16),
                          shadcn.Text('Account management unavailable').h4,
                          const SizedBox(height: 8),
                          const Text(
                            'Your server does not support account management.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (profileUrl.value != null)
                          _AccountActionRow(
                            icon: shadcn.BootstrapIcons.person,
                            label: 'Manage Profile',
                            onTap: () => openMasPage(profileUrl.value!),
                          ),
                        if (sessionsUrl.value != null)
                          _AccountActionRow(
                            icon: shadcn.BootstrapIcons.laptop,
                            label: 'Active Sessions',
                            onTap: () => openMasPage(sessionsUrl.value!),
                          ),
                        if (crossSigningUrl.value != null)
                          _AccountActionRow(
                            icon: shadcn.BootstrapIcons.shield,
                            label: 'Reset Cross-Signing',
                            onTap: () => openMasPage(crossSigningUrl.value!),
                          ),
                      ],
                    ),
        ),
      ),
    );
  }
}

class _AccountActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _AccountActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return shadcn.Button(
      style: shadcn.ButtonVariance.ghost,
      onPressed: onTap,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 16),
          Expanded(child: shadcn.Text(label)),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
