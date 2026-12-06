import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/shared/ui/share_sheet.dart';

const _kAppShareUrl = 'https://murmr.coop';
const _kAppShareMessage =
    'Check out murmr — share events with your friends: $_kAppShareUrl';

/// Shows the "Share murmr" bottom sheet from [context].
///
/// Presents four options: copy link to clipboard, share to WhatsApp,
/// copy link and open Instagram, and share via SMS.
Future<void> showShareAppSheet(BuildContext context) {
  return showShareSheet(
    context,
    url: _kAppShareUrl,
    message: _kAppShareMessage,
    title: 'Share murmr',
    displayUrl: 'murmr.coop',
  );
}

/// Shows a generic share bottom sheet from [context].
///
/// Presents four share options (copy link, WhatsApp, Instagram, SMS) for
/// the given [url].
///
/// [url] — the full URL to share.
/// [message] — pre-filled share text for WhatsApp and SMS.
/// [title] — heading text shown at the top of the sheet.
/// [displayUrl] — short label shown in the URL pill (e.g. `murmr.coop/e/abc`).
Future<void> showShareSheet(
  BuildContext context, {
  required String url,
  required String message,
  required String title,
  required String displayUrl,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => ShareSheet(
      url: url,
      message: message,
      title: title,
      displayUrl: displayUrl,
    ),
  );
}
