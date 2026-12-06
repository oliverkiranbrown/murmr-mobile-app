import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:url_launcher/url_launcher.dart';

/// The bottom sheet behind [showShareSheet].
///
/// Shows the drag handle, the title, a pill with [displayUrl] and the four
/// share actions. Every action closes the sheet before handing off to the
/// platform (clipboard, WhatsApp, Instagram or SMS).
class ShareSheet extends StatelessWidget {
  /// Creates a [ShareSheet].
  const ShareSheet({
    super.key,
    required this.url,
    required this.message,
    required this.title,
    required this.displayUrl,
  });

  final String url;
  final String message;
  final String title;
  final String displayUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            const SizedBox(height: 20),

            shadcn.Text(title).h4,

            const SizedBox(height: 6),

            // URL pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: shadcn.Text(displayUrl).mono,
            ),

            const SizedBox(height: 20),

            _ShareOption(
              icon: Icons.copy_outlined,
              label: 'Copy link',
              onTap: () => _copyLink(context),
            ),
            _ShareOption(
              icon: shadcn.BootstrapIcons.whatsapp,
              label: 'Share to WhatsApp',
              onTap: () => _shareWhatsApp(context),
            ),
            _ShareOption(
              icon: shadcn.BootstrapIcons.instagram,
              label: 'Share to Instagram',
              onTap: () => _shareInstagram(context),
            ),
            _ShareOption(
              icon: Icons.sms_outlined,
              label: 'Share via text',
              onTap: () => _shareText(context),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _copyLink(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareWhatsApp(BuildContext context) async {
    final uri = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(message)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!context.mounted) return;
    Navigator.pop(context);
  }

  Future<void> _shareInstagram(BuildContext context) async {
    // Instagram doesn't support pre-filling text — copy the link first,
    // then open the app so the user can paste it.
    await Clipboard.setData(ClipboardData(text: url));

    final appUri = Uri.parse('instagram://');
    final webUri = Uri.parse('https://www.instagram.com');

    final launched = await canLaunchUrl(appUri)
        ? await launchUrl(appUri, mode: LaunchMode.externalApplication)
        : await launchUrl(webUri, mode: LaunchMode.externalApplication);

    if (!context.mounted) return;
    Navigator.pop(context);

    if (launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Link copied — paste it on Instagram'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _shareText(BuildContext context) async {
    final uri = Uri(
      scheme: 'sms',
      query: 'body=${Uri.encodeComponent(message)}',
    );
    await launchUrl(uri);
    if (!context.mounted) return;
    Navigator.pop(context);
  }
}

class _ShareOption extends StatelessWidget {
  const _ShareOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 22, color: Colors.black87),
            const SizedBox(width: 16),
            shadcn.Text(label),
          ],
        ),
      ),
    );
  }
}
