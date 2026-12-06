import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sb_icon.dart';

export 'sb_icon.dart';

/// The Sinbad design system for the phone (`../sinbad/design/systems/sinbad/tokens.css`).
/// Values are copied from there; change them in the design repo first.
class Sb {
  // Color: neutrals
  static const ink = Color(0xFF1B1E23);
  static const ink2 = Color(0xFF5B616B);
  static const ink3 = Color(0xFF8B919A);
  static const line = Color(0xFFE1E4E8);
  static const lineStrong = Color(0xFFC5CAD1);
  static const surface = Color(0xFFFFFFFF);
  static const surface2 = Color(0xFFF5F6F8);
  static const surface3 = Color(0xFFECEEF1);

  // Color: sky, the one accent
  static const sky50 = Color(0xFFEEF2FE);
  static const sky100 = Color(0xFFDCE4FD);
  static const sky500 = Color(0xFF3D5FEA);
  static const sky600 = Color(0xFF2747D6);
  static const sky700 = Color(0xFF1C35A6);

  // Color: status
  static const danger = Color(0xFFB8232A);
  static const changed = Color(0xFF8F4C00);
  static const changedBg = Color(0xFFFFF3DC);

  // Space (4px steps)
  static const space1 = 4.0;
  static const space2 = 8.0;
  static const space3 = 12.0;
  static const space4 = 16.0;
  static const space5 = 20.0;
  static const space6 = 24.0;
  static const space8 = 32.0;
  static const gutter = 20.0;

  // Radius
  static const radiusS = 10.0;
  static const radiusM = 16.0;
  static const radiusL = 24.0;

  // Controls
  static const controlH = 48.0;
  static const controlHL = 52.0;

  static const _font = 'Onest';

  // Type
  static const display = TextStyle(
    fontFamily: _font,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.56,
    color: ink,
  );
  static const title = TextStyle(
    fontFamily: _font,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.22,
    color: ink,
  );
  static const titleS = TextStyle(
    fontFamily: _font,
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: ink,
  );
  static const body = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    height: 24 / 16,
    color: ink,
  );
  static const small = TextStyle(
    fontFamily: _font,
    fontSize: 14,
    height: 20 / 14,
    color: ink,
  );
  static const caption = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    height: 16 / 12,
    color: ink,
  );
  static final muted = body.copyWith(color: ink2);
  static final smallMuted = small.copyWith(color: ink2);
  static final captionMuted = caption.copyWith(color: ink2);
  static final bold = body.copyWith(fontWeight: FontWeight.w600);
  static final smallBold = small.copyWith(fontWeight: FontWeight.w600);

  static ThemeData theme() => ThemeData(
    useMaterial3: true,
    fontFamily: _font,
    scaffoldBackgroundColor: surface,
    colorScheme: ColorScheme.fromSeed(
      seedColor: sky600,
      primary: sky600,
      onPrimary: Colors.white,
      surface: surface,
      error: danger,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: ink,
    ),
  );
}

/// The app mark: a sky-blue tile with a compass (`sb-logo`).
class SbLogo extends StatelessWidget {
  const SbLogo({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 56,
    height: 56,
    decoration: BoxDecoration(
      color: Sb.sky600,
      borderRadius: BorderRadius.circular(Sb.radiusM),
    ),
    child: const Center(
      child: SbIcon('compass', size: 30, color: Colors.white),
    ),
  );
}

/// `sb-btn sb-btn--primary sb-btn--l sb-btn--block`.
class SbPrimaryButton extends StatelessWidget {
  const SbPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: Sb.controlHL,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Sb.sky600,
        disabledBackgroundColor: Sb.surface3,
        disabledForegroundColor: Sb.ink3,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Sb.radiusM),
        ),
        textStyle: Sb.bold,
      ),
      child: Text(label),
    ),
  );
}

/// `sb-field`: a bold label over a 48px input with a 1.5px border that turns sky on focus.
class SbField extends StatelessWidget {
  const SbField({
    super.key,
    required this.label,
    required this.controller,
    this.fieldKey,
    this.keyboardType,
    this.autofillHints,
    this.inputFormatters,
    this.textInputAction,
    this.onSubmitted,
    this.codeStyle = false,
    this.help,
    this.error,
  });

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// `sb-input--code`: 60px, centered, wide-spaced digits.
  final bool codeStyle;
  final Widget? help;
  final String? error;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Sb.radiusS),
      borderSide: BorderSide(color: color, width: 1.5),
    );
    final hasError = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Sb.smallBold),
        const SizedBox(height: 6),
        TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: keyboardType,
          autofillHints: autofillHints,
          inputFormatters: inputFormatters,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          autocorrect: false,
          textAlign: codeStyle ? TextAlign.center : TextAlign.start,
          style: codeStyle ? Sb.title.copyWith(letterSpacing: 8.8) : Sb.body,
          cursorColor: Sb.sky600,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: Sb.space4,
              vertical: codeStyle ? 16 : 13,
            ),
            border: border(hasError ? Sb.danger : Sb.lineStrong),
            enabledBorder: border(hasError ? Sb.danger : Sb.lineStrong),
            focusedBorder: border(hasError ? Sb.danger : Sb.sky600),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(error!, style: Sb.caption.copyWith(color: Sb.danger)),
        ] else if (help != null) ...[
          const SizedBox(height: 6),
          help!,
        ],
      ],
    );
  }
}

/// `sb-card`: white, 1px line, 16px radius.
class SbCard extends StatelessWidget {
  const SbCard({super.key, required this.child, this.quiet = false});

  final Widget child;

  /// `sb-card--quiet`: grey fill, no border.
  final bool quiet;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(Sb.space4),
    decoration: BoxDecoration(
      color: quiet ? Sb.surface2 : Sb.surface,
      border: quiet ? null : Border.all(color: Sb.line),
      borderRadius: BorderRadius.circular(Sb.radiusM),
    ),
    child: child,
  );
}

/// `sb-badge`: a small status pill. [changed] is amber (changed or needs follow-up).
class SbBadge extends StatelessWidget {
  const SbBadge.changed(this.label, {super.key})
    : background = Sb.changedBg,
      foreground = Sb.changed;

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: Sb.caption.copyWith(
        color: foreground,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// One tab of [SbTabBar].
class SbTab {
  const SbTab(this.label, this.icon);

  final String label;

  /// A design icon name (`SbIcon`).
  final String icon;
}

/// `sb-tabbar`: 72px, a line on top, the current tab in sky.
class SbTabBar extends StatelessWidget {
  const SbTabBar({
    super.key,
    required this.tabs,
    required this.current,
    required this.onSelected,
  });

  final List<SbTab> tabs;
  final int current;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Sb.surface,
      border: Border(top: BorderSide(color: Sb.line)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: GestureDetector(
                  key: Key('tab-${tabs[i].label.toLowerCase()}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SbIcon(
                        tabs[i].icon,
                        color: i == current ? Sb.sky600 : Sb.ink3,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tabs[i].label,
                        style: TextStyle(
                          fontFamily: 'Onest',
                          fontSize: 11,
                          height: 14 / 11,
                          fontWeight: FontWeight.w600,
                          color: i == current ? Sb.sky600 : Sb.ink3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
