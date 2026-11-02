import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Labelled form input field with MatCare styling.
class FormInput extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final String? Function(String?)? validator;
  final int maxLines;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final void Function(String)? onChanged;
  final void Function(String)? onFieldSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final bool readOnly;
  final VoidCallback? onTap;
  final bool showLabel;

  const FormInput({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.suffixIcon,
    this.prefixIcon,
    this.validator,
    this.maxLines = 1,
    this.focusNode,
    this.textInputAction,
    this.onChanged,
    this.onFieldSubmitted,
    this.inputFormatters,
    this.readOnly = false,
    this.onTap,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showLabel) ...[
          Text(label.toUpperCase(), style: MatCareTheme.fieldLabel),
          const SizedBox(height: 8),
        ],
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: maxLines > 1 ? TextInputType.multiline : keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          textInputAction: textInputAction,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted,
          inputFormatters: inputFormatters,
          readOnly: readOnly,
          onTap: onTap,
          style: MatCareTheme.inputText,
          decoration: MatCareTheme.inputDecoration(
            hint: hint,
            suffix: suffixIcon,
            prefix: prefixIcon,
          ),
        ),
      ],
    );
  }
}

/// Two-option segmented unit selector (e.g. cm / ft·in or kg / lb).
class SegmentedUnitSelector extends StatelessWidget {
  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const SegmentedUnitSelector({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: MatCareTheme.inputSurface,
        borderRadius: MatCareTheme.chipRadius,
      ),
      child: Row(
        children: List.generate(options.length, (i) {
          final isSelected = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isSelected
                      ? MatCareTheme.primaryPink
                      : Colors.transparent,
                  borderRadius: MatCareTheme.chipRadius,
                ),
                alignment: Alignment.center,
                child: Text(
                  options[i],
                  style: TextStyle(
                    color: isSelected
                        ? MatCareTheme.white
                        : MatCareTheme.secondaryText,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.w400,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Selectable chip for condition / allergy / mode selection.
class MatCareChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const MatCareChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color:
              selected ? MatCareTheme.primaryPink : MatCareTheme.inputSurface,
          borderRadius: MatCareTheme.chipRadius,
          border: Border.all(
            color: selected
                ? MatCareTheme.primaryPink
                : MatCareTheme.border,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: MatCareTheme.chipLabel.copyWith(
            color: selected
                ? MatCareTheme.white
                : MatCareTheme.mainText,
          ),
        ),
      ),
    );
  }
}

/// MatCare primary button.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onTap,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: MatCareTheme.white,
                ),
              )
            : Text(label, style: MatCareTheme.buttonLabel),
      ),
    );
  }
}

/// Provider type for [SocialAuthButton].
enum SocialProvider { google, apple }

/// Premium social-auth button that matches the MatCare brand.
///
/// Usage:
/// ```dart
/// SocialAuthButton(provider: SocialProvider.google, onTap: () {})
/// SocialAuthButton(provider: SocialProvider.apple,  onTap: () {})
/// ```
class SocialAuthButton extends StatefulWidget {
  final SocialProvider provider;
  final VoidCallback? onTap;

  const SocialAuthButton({
    super.key,
    required this.provider,
    this.onTap,
  });

  @override
  State<SocialAuthButton> createState() => _SocialAuthButtonState();
}

class _SocialAuthButtonState extends State<SocialAuthButton> {
  bool _pressed = false;

  bool get _isGoogle => widget.provider == SocialProvider.google;

  @override
  Widget build(BuildContext context) {
    // ── Brand tokens ──────────────────────────────────────────────────
    const Color googleBg   = Color(0xFFFFFFFF);
    const Color googleBorder = Color(0xFFF1D4E3);
    const Color googleText = Color(0xFF4A0E4E);
    const Color appleBg   = Color(0xFF4A0E4E);
    const Color appleText = Color(0xFFFFFFFF);

    final Color bg     = _isGoogle ? googleBg   : appleBg;
    final Color border = _isGoogle ? googleBorder : appleBg;
    final Color fg     = _isGoogle ? googleText  : appleText;
    final String label = _isGoogle ? 'Continue with Google' : 'Continue with Apple';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedOpacity(
          opacity: _pressed ? 0.85 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: Semantics(
            label: label,
            button: true,
            child: Container(
              width: double.infinity,
              height: 54,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border, width: 1.5),
                boxShadow: _isGoogle
                    ? [
                        BoxShadow(
                          color: const Color(0xFFF1D4E3).withValues(alpha: 0.5),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        )
                      ]
                    : [
                        BoxShadow(
                          color: const Color(0xFF4A0E4E).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        )
                      ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icon
                  if (_isGoogle)
                    const _GoogleGLogo(size: 22)
                  else
                    const Icon(
                      Icons.apple,
                      size: 24,
                      color: appleText,
                    ),
                  const SizedBox(width: 10),
                  // Label
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: fg,
                      letterSpacing: 0.1,
                    ),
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

/// Paints the official multicolor Google G logo using canvas paths.
class _GoogleGLogo extends StatelessWidget {
  final double size;
  const _GoogleGLogo({this.size = 22});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2;
    final double r  = size.width / 2;

    // ── Clip to a circle ──────────────────────────────────────────────
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r)));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = const Color(0xFFFFFFFF));

    // ── Quadrant arcs (Blue=top-right, Red=top-left,
    //                   Yellow=bottom-left, Green=bottom-right) ─────
    final Rect arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    void drawSector(double startAngle, double sweepAngle, Color color) {
      final paint = Paint()..color = color;
      final path = Path()
        ..moveTo(cx, cy)
        ..arcTo(arcRect, startAngle, sweepAngle, false)
        ..close();
      canvas.drawPath(path, paint);
    }

    // Angles in radians, measured clockwise from 3-o'clock
    drawSector(-1.5708, 1.5708, const Color(0xFF4285F4)); // top-right – Blue
    drawSector(-3.1416, 1.5708, const Color(0xFFEA4335)); // top-left  – Red
    drawSector(1.5708,  1.5708, const Color(0xFFFBBC05)); // bot-left  – Yellow
    drawSector(0,       1.5708, const Color(0xFF34A853)); // bot-right – Green

    // ── White centre circle (creates the "G" ring appearance) ────────
    canvas.drawCircle(
      Offset(cx, cy),
      r * 0.62,
      Paint()..color = const Color(0xFFFFFFFF),
    );

    // ── Blue right bar of the G ───────────────────────────────────────
    final barLeft   = cx;
    final barTop    = cy - r * 0.13;
    final barRight  = cx + r;
    final barBottom = cy + r * 0.13;
    canvas.drawRect(
      Rect.fromLTRB(barLeft, barTop, barRight, barBottom),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Legacy wrapper — kept for backward compatibility.
/// Prefer [SocialAuthButton] for new usages.
class AuthSocialButton extends StatelessWidget {
  final String label;
  final Widget icon;
  final VoidCallback? onTap;
  final bool dark;

  const AuthSocialButton({
    super.key,
    required this.label,
    required this.icon,
    this.onTap,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isGoogle = label.toLowerCase().contains('google');
    return SocialAuthButton(
      provider: isGoogle ? SocialProvider.google : SocialProvider.apple,
      onTap: onTap,
    );
  }
}


/// Notification preference tile with pink animated selection indicator.
class NotificationPreferenceTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onToggle;

  const NotificationPreferenceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: MatCareTheme.inputSurface,
          borderRadius: MatCareTheme.tileRadius,
          border: Border.all(
            color: selected
                ? MatCareTheme.primaryPink
                : MatCareTheme.border,
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: MatCareTheme.tileLabel),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? MatCareTheme.primaryPink
                    : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? MatCareTheme.primaryPink
                      : MatCareTheme.border,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check_rounded,
                      size: 14, color: MatCareTheme.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// 3-column blood type selection grid.
class BloodTypeGrid extends StatelessWidget {
  final String? selectedType;
  final ValueChanged<String> onSelect;

  static const List<String> types = [
    'A+', 'A−', 'B+',
    'B−', 'AB+', 'AB−',
    'O+', 'O−', 'Unknown',
  ];

  const BloodTypeGrid({
    super.key,
    required this.selectedType,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: types.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.6,
      ),
      itemBuilder: (context, index) {
        final t = types[index];
        final selected = t == selectedType;
        return GestureDetector(
          onTap: () => onSelect(t),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? MatCareTheme.primaryPink
                  : MatCareTheme.inputSurface,
              borderRadius: MatCareTheme.tileRadius,
              border: Border.all(
                color: selected
                    ? MatCareTheme.primaryPink
                    : MatCareTheme.border,
                width: 1.2,
              ),
            ),
            child: Text(
              t,
              style: TextStyle(
                color: MatCareTheme.white,
                fontWeight:
                    selected ? FontWeight.w700 : FontWeight.w400,
                fontSize: 14,
              ),
            ),
          ),
        );
      },
    );
  }
}
