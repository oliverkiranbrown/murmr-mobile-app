import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/providers/event_provider.dart';
import 'package:murmr_mobile_app/shared/ui/frosted_card.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A compact, tappable row that summarises the event's optional external link.
///
/// Displays a link icon and either the [linkLabel] (falling back to the raw
/// URL) or an "Add link" placeholder when no URL has been set.
///
/// Tapping opens a dialog with two fields: a display label and a URL.
/// Changes are written back to [eventDraftProvider] via its notifier.
class LinkSummaryRow extends ConsumerWidget {
  /// Creates a [LinkSummaryRow].
  const LinkSummaryRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(eventDraftProvider);
    final notifier = ref.read(eventDraftProvider.notifier);

    final hasLink = draft.linkUrl.isNotEmpty;
    final display = draft.linkLabel.isNotEmpty
        ? draft.linkLabel
        : draft.linkUrl;

    return GestureDetector(
      onTap: () =>
          _openDialog(context, draft.linkUrl, draft.linkLabel, notifier),
      child: FrostedCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            const Icon(Icons.link, size: 18, color: Color(0xFF797D86)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasLink ? display : 'Add link (optional)',
                style: TextStyle(
                  fontSize: 14,
                  color: hasLink
                      ? const Color(0xFF18191B)
                      : const Color(0xFF797D86),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFF797D86)),
          ],
        ),
      ),
    );
  }

  void _openDialog(
    BuildContext context,
    String currentUrl,
    String currentLabel,
    EventDraftNotifier notifier,
  ) {
    shadcn.showDialog(
      context: context,
      builder: (_) => _LinkDialog(
        initialUrl: currentUrl,
        initialLabel: currentLabel,
        onChanged: (url, label) {
          notifier.setLinkUrl(url);
          notifier.setLinkLabel(label);
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dialog
// ---------------------------------------------------------------------------

/// Modal dialog for entering a display label and URL for the event link.
///
/// [initialUrl] — the currently stored URL (may be empty).
/// [initialLabel] — the currently stored display label (may be empty).
/// [onChanged] — called with the new (url, label) pair when the user taps Done.
class _LinkDialog extends HookWidget {
  const _LinkDialog({
    required this.initialUrl,
    required this.initialLabel,
    required this.onChanged,
  });

  final String initialUrl;
  final String initialLabel;
  final void Function(String url, String label) onChanged;

  @override
  Widget build(BuildContext context) {
    final urlController = useTextEditingController(text: initialUrl);
    final labelController = useTextEditingController(text: initialLabel);

    return shadcn.AlertDialog(
      title: const shadcn.Text('Add Link'),
      content: shadcn.ShadcnUI(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Display text',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF797D86),
              ),
            ),
            const SizedBox(height: 6),
            shadcn.TextField(
              controller: labelController,
              placeholder: const Text('e.g. Buy Tickets'),
            ),
            const SizedBox(height: 16),
            const Text(
              'URL',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF797D86),
              ),
            ),
            const SizedBox(height: 6),
            shadcn.TextField(
              controller: urlController,
              placeholder: const Text('https://'),
            ),
          ],
        ),
      ),
      actions: [
        shadcn.Button(
          style: const shadcn.ButtonStyle(
            variance: shadcn.ButtonVariance.primary,
            size: shadcn.ButtonSize.normal,
          ),
          onPressed: () {
            onChanged(urlController.text.trim(), labelController.text.trim());
            Navigator.of(context).pop();
          },
          child: const Text('Done'),
        ),
      ],
    );
  }
}
