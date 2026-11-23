
import 'package:shadcn_flutter/shadcn_flutter.dart';

final typography = Typography.geist().copyWith(
  // Core families
  sans: () => const TextStyle(fontFamily: 'Sans'),
  mono: () => const TextStyle(fontFamily: 'Monospace'),

  // Headings → Serif
  h1: () => const TextStyle(
    fontFamily: 'Sans',
    fontSize: 36,
    fontWeight: FontWeight.w800,
  ),
  h2: () => const TextStyle(
    fontFamily: 'Sans',
    fontSize: 30,
    fontWeight: FontWeight.w600,
  ),
  h3: () => const TextStyle(
    fontFamily: 'Sans',
    fontSize: 24,
    fontWeight: FontWeight.w600,
  ),
  h4: () => const TextStyle(
    fontFamily: 'Sans',
    fontSize: 18,
    fontWeight: FontWeight.w600,
  ),

  // Body
  p: () => const TextStyle(
    fontFamily: 'Sans',
    fontSize: 16,
  ),

  // Code
  inlineCode: () => const TextStyle(
    fontFamily: 'Monospace',
    fontSize: 14,
    fontWeight: FontWeight.w500,
  ),

  // Supporting text
  textSmall: () => const TextStyle(
    fontFamily: 'Sans',
    fontSize: 14,
  ),
  textMuted: () => const TextStyle(
    fontFamily: 'Sans',
    fontSize: 14,
  ),
);