import 'package:flutter/material.dart';
import '../data/weekly_milestones.dart';
import '../theme/app_theme.dart';

/// An animated card that shows the baby's size comparison, measurements,
/// and three development highlights for the given pregnancy [week].
///
/// Wrapping this in an [AnimatedSwitcher] with a [ValueKey] on [week]
/// produces a smooth fade+scale transition whenever the week changes.
class BabyMilestoneCard extends StatefulWidget {
  const BabyMilestoneCard({
    super.key,
    required this.week,
    this.onPrevious,
    this.onNext,
  });

  final int week;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  State<BabyMilestoneCard> createState() => _BabyMilestoneCardState();
}

class _BabyMilestoneCardState extends State<BabyMilestoneCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _scale = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    ).drive(Tween(begin: 0.72, end: 1.0));
    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(BabyMilestoneCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.week != widget.week) {
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = milestoneForWeek(widget.week);
    final pink = MatCareTheme.primaryPink;
    final blush = MatCareTheme.blushPink;
    final surface = MatCareTheme.tintedSurface;
    final ink = MatCareTheme.mainText;
    final muted = MatCareTheme.secondaryText;

    return FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header row ───────────────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "YOUR BABY'S GROWTH",
                          style: TextStyle(
                            color: pink,
                            fontSize: 10,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Week ${m.week}',
                          style: TextStyle(
                            color: ink,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'About the size of a ${m.sizeComparison}',
                          style: TextStyle(color: muted, fontSize: 13),
                        ),
                        const SizedBox(height: 10),
                        // Measurements pill row
                        Row(
                          children: [
                            _measurePill(
                              Icons.straighten_rounded,
                              m.lengthCm,
                              'length',
                              pink,
                            ),
                            const SizedBox(width: 8),
                            _measurePill(
                              Icons.monitor_weight_outlined,
                              m.weightG,
                              'weight',
                              blush,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // ── Emoji circle ────────────────────────────────────────
                  _EmojiOrb(emoji: m.emoji, color: blush),
                ],
              ),

              const SizedBox(height: 18),
              Divider(color: MatCareTheme.border, height: 1),
              const SizedBox(height: 14),

              // ── Highlights ───────────────────────────────────────────────
              Text(
                "This week's highlights",
                style: TextStyle(
                  color: ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 10),
              ...m.highlights.map(
                (h) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 5),
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: pink,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          h,
                          style: TextStyle(
                            color: ink,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 6),
              Text(
                'Illustrative only. Development varies between pregnancies.',
                style: TextStyle(color: muted, fontSize: 10.5, height: 1.4),
              ),

              // ── Prev / Next buttons ──────────────────────────────────────
              if (widget.onPrevious != null || widget.onNext != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: widget.onPrevious,
                        style: _outlineStyle(pink),
                        child: const Text('Previous'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: widget.onNext,
                        style: _outlineStyle(pink),
                        child: const Text('Next'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Widget _measurePill(IconData icon, String value, String label, Color tint) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: .15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: tint, size: 13),
            const SizedBox(width: 5),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: tint,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: tint.withValues(alpha: .7),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  ButtonStyle _outlineStyle(Color pink) => OutlinedButton.styleFrom(
        foregroundColor: pink,
        side: BorderSide(color: pink.withValues(alpha: .25)),
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      );
}

/// Animated emoji orb — pulses gently to draw attention.
class _EmojiOrb extends StatefulWidget {
  const _EmojiOrb({required this.emoji, required this.color});
  final String emoji;
  final Color color;

  @override
  State<_EmojiOrb> createState() => _EmojiOrbState();
}

class _EmojiOrbState extends State<_EmojiOrb>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double> _size;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _size = Tween(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: _size,
        child: Container(
          width: 94,
          height: 94,
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: .28),
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.color.withValues(alpha: .45),
              width: 2,
            ),
          ),
          child: Center(
            child: Text(widget.emoji, style: const TextStyle(fontSize: 46)),
          ),
        ),
      );
}
