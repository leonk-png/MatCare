import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/weekly_milestones.dart';
import '../l10n/app_localizations.dart';
import '../services/companion_share_service.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/baby_milestone_card.dart';

/// Read-only companion view shown to a partner or support person.
///
/// Open this screen by passing a [token] from the share URL.
/// If [snapshot] is provided directly (e.g. from in-app navigation)
/// the token is ignored.
class CompanionViewScreen extends StatefulWidget {
  const CompanionViewScreen({super.key, this.token, this.snapshot});

  final String? token;
  final CompanionSnapshot? snapshot;

  @override
  State<CompanionViewScreen> createState() => _CompanionViewScreenState();
}

class _CompanionViewScreenState extends State<CompanionViewScreen> {
  CompanionSnapshot? _snap;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    if (widget.snapshot != null) {
      _snap = widget.snapshot;
    } else if (widget.token != null) {
      _snap = CompanionShareService.decode(widget.token!);
      if (_snap == null) _error = true;
    } else {
      _error = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bg = MatCareTheme.pageColor(context);
    final pink = MatCareTheme.primaryPink;
    final muted = MatCareTheme.mutedColor(context);

    if (_error) {
      return Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          title: Text(l10n.text('Companion view', 'Mwonekano wa mwenza')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.link_off_rounded, color: muted, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Invalid or expired link',
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ask the mother to share a new link from her MatCare app.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 14, height: 1.5),
                ),
                if (!Navigator.of(context).canPop()) ...[
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pushNamedAndRemoveUntil('/', (_) => false),
                    child: Text(l10n.text('Open MatCare', 'Fungua MatCare')),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final s = _snap!;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: Text(l10n.text('Companion view', 'Mwonekano wa mwenza')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              label: Text(l10n.text('Read only', 'Usomaji pekee')),
              backgroundColor: MatCareTheme.surfaceColor(context),
              labelStyle: TextStyle(color: muted, fontSize: 11),
              side: BorderSide(color: MatCareTheme.borderColor(context)),
            ),
          ),
        ],
      ),
      body: ResponsiveContent(
        maxWidth: 760,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            Responsive.pagePadding(context),
            8,
            Responsive.pagePadding(context),
            32,
          ),
          children: [
          // ── Attribution banner ─────────────────────────────────────────
          if (s.companionName.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: pink.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.favorite_rounded, color: pink, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Shared with ${s.companionName} \u2014 MatCare companion access is read-only',
                      style: TextStyle(
                        color: pink,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // ── Week summary ───────────────────────────────────────────────
          _sectionLabel(l10n.text('Pregnancy', 'Ujauzito')),
          const SizedBox(height: 10),
          _weekSummaryCard(s, pink),
          const SizedBox(height: 20),

          // ── Baby milestone card (animated, read-only) ──────────────────
          _sectionLabel(l10n.text("Baby's growth", 'Ukuaji wa mtoto')),
          const SizedBox(height: 10),
          BabyMilestoneCard(week: s.week),
          const SizedBox(height: 20),

          // ── Hospital bag ───────────────────────────────────────────────
          _sectionLabel(l10n.text('Birth bag', 'Mfuko wa kujifungua')),
          const SizedBox(height: 10),
          _bagCard(s),
          const SizedBox(height: 20),

          // ── Appointments ───────────────────────────────────────────────
          if (s.appointments.isNotEmpty) ...[
            _sectionLabel(l10n.text('Upcoming appointments', 'Miadi ijayo')),
            const SizedBox(height: 10),
            _appointmentsCard(s),
            const SizedBox(height: 20),
          ],

          // ── Disclaimer ─────────────────────────────────────────────────
          Text(
            'This view was shared from MatCare. It reflects information at the time of sharing and may not show the latest updates. MatCare does not replace professional medical advice.',
            style: TextStyle(color: muted, fontSize: 10.5, height: 1.5),
            textAlign: TextAlign.center,
          ),
        ],
        ),
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

  Widget _sectionLabel(String label) => Text(
    label.toUpperCase(),
    style: TextStyle(
      color: MatCareTheme.accentTextColor(context),
      fontSize: 10.5,
      letterSpacing: 1.1,
      fontWeight: FontWeight.w800,
    ),
  );

  Widget _weekSummaryCard(CompanionSnapshot s, Color pink) {
    final l10n = AppLocalizations.of(context);
    final milestone = milestoneForWeek(s.week);
    final trimester = s.week <= 13
        ? l10n.text('First trimester', 'Trimesta ya kwanza')
        : s.week <= 27
        ? l10n.text('Second trimester', 'Trimesta ya pili')
        : l10n.text('Third trimester', 'Trimesta ya tatu');
    final progress = ((s.week - 1) * 7 / 280).clamp(0.0, 1.0);
    final ink = MatCareTheme.textColor(context);
    final muted = MatCareTheme.mutedColor(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MatCareTheme.secondarySurfaceColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MatCareTheme.borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.favorite_rounded, color: pink, size: 20),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l10n.text('Week', 'Wiki')} ${s.week} \u00b7 $trimester',
                    style: TextStyle(
                      color: ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (s.dueDate.isNotEmpty)
                    Text(
                      '${l10n.text('Due date', 'Tarehe ya kujifungua')}: ${_formatDate(s.dueDate, l10n.locale)}',
                      style: TextStyle(color: muted, fontSize: 12.5),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  color: pink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: MatCareTheme.borderColor(context),
              valueColor: AlwaysStoppedAnimation(pink),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Baby is about the size of a ${milestone.sizeComparison} ${milestone.emoji}',
            style: TextStyle(color: muted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  String _formatDate(String value, Locale locale) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    final pattern = locale.languageCode == 'sw' ? 'd MMM yyyy' : 'MMM d, yyyy';
    return DateFormat(pattern, locale.toLanguageTag()).format(parsed);
  }

  Widget _bagCard(CompanionSnapshot s) {
    if (s.bagItems.isEmpty) {
      return _emptyState('No bag items listed yet.');
    }
    return Container(
      decoration: BoxDecoration(
        color: MatCareTheme.secondarySurfaceColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MatCareTheme.borderColor(context)),
      ),
      child: Column(
        children: s.bagItems.asMap().entries.map((entry) {
          final item = entry.value;
          final packed = s.packedItems.contains(item);
          final isLast = entry.key == s.bagItems.length - 1;
          return Column(
            children: [
              ListTile(
                leading: Icon(
                  packed
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: packed
                      ? MatCareTheme.successColor(context)
                      : MatCareTheme.borderColor(context),
                  size: 22,
                ),
                title: Text(
                  item,
                  style: TextStyle(
                    color: packed
                        ? MatCareTheme.textColor(context)
                        : MatCareTheme.mutedColor(context),
                    fontSize: 14,
                    decoration: packed ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  indent: 56,
                  color: MatCareTheme.borderColor(context),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _appointmentsCard(CompanionSnapshot s) {
    return Container(
      decoration: BoxDecoration(
        color: MatCareTheme.secondarySurfaceColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MatCareTheme.borderColor(context)),
      ),
      child: Column(
        children: s.appointments.asMap().entries.map((entry) {
          final apt = entry.value;
          final isLast = entry.key == s.appointments.length - 1;
          return Column(
            children: [
              ListTile(
                leading: Icon(
                  Icons.calendar_month_rounded,
                  color: MatCareTheme.primaryPink,
                  size: 22,
                ),
                title: Text(
                  apt['title'] ?? 'Appointment',
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: apt['date'] != null
                    ? Text(
                        [
                          apt['date']!,
                          if (apt['location'] != null) apt['location']!,
                        ].join(' \u00b7 '),
                        style: TextStyle(
                          color: MatCareTheme.mutedColor(context),
                          fontSize: 12,
                        ),
                      )
                    : null,
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  indent: 56,
                  color: MatCareTheme.borderColor(context),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _emptyState(String message) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: MatCareTheme.secondarySurfaceColor(context),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: MatCareTheme.borderColor(context)),
    ),
    child: Center(
      child: Text(
        message,
        style: TextStyle(color: MatCareTheme.mutedColor(context), fontSize: 13),
      ),
    ),
  );
}
