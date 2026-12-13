import 'package:flutter/material.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/helpers/scholarship.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio_kreta_api/models/absence.dart';
import 'package:folio_kreta_api/providers/absence_provider.dart';
import 'package:folio_mobile_ui/common/tinta_dialog.dart';
import 'package:provider/provider.dart';

/// "25 000 Ft" (Hungarian: space between thousands, no-break).
String _ft(int amount) {
  final s = amount.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return '$b Ft';
}

String _avg(double a) => a.toStringAsFixed(2).replaceAll('.', ',');

/// Szakképzési ösztöndíj estimate on the Grades page (technikum and
/// szakképző iskola only). Shows nothing anywhere else.
class ScholarshipCard extends StatelessWidget {
  const ScholarshipCard({super.key, required this.average});

  /// Average of the rounded subject averages = the expected year-end average.
  final double average;

  @override
  Widget build(BuildContext context) {
    final student = Provider.of<UserProvider>(context).student;
    if (student == null) return const SizedBox.shrink();
    final outlook = scholarshipOutlook(
        schoolName: student.school.name, className: student.className);
    if (outlook == ScholarshipOutlook.none) return const SizedBox.shrink();
    if (outlook == ScholarshipOutlook.estimate && average <= 0) {
      return const SizedBox.shrink();
    }

    final unexcused = Provider.of<AbsenceProvider>(context)
        .absences
        .where((a) => a.state == Justification.unexcused)
        .length;

    final cs = Theme.of(context).colorScheme;
    final accent = cs.secondary;

    final String title;
    final String subtitle;
    if (outlook == ScholarshipOutlook.flat) {
      title = 'Ösztöndíj jövőre: ${_ft(scholarshipBase * 8 ~/ 100)}/hó';
      subtitle = '10.-ben még mindenki ennyit kap. Utána a 10. év végi '
          'átlagod számít.';
    } else {
      final amount = scholarshipAmount(average);
      final next = nextScholarshipBand(average);
      title = amount > 0
          ? 'Ösztöndíj jövőre: ${_ft(amount)}/hó'
          : 'Ösztöndíj jövőre: most nem járna';
      subtitle = 'Ha az év végi átlagod ${_avg(average)} marad.'
          '${next == null ? ' Ez a legmagasabb sáv!' : ' ${_avg(next.$1)}-tól ${_ft(next.$2)}.'}';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Material(
        color: Color.alphaBlend(accent.withValues(alpha: 0.10), cs.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(glassRadius(context, 16)),
          side: glassHairline(context),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showInfo(context, unexcused),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child:
                      Icon(Icons.savings_outlined, size: 20, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: cs.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                      if (unexcused > 6)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Hatnál több igazolatlan órád van: idén már nem '
                            'jár ösztöndíj.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange.shade700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.info_outline_rounded,
                    size: 18, color: cs.onSurface.withValues(alpha: 0.35)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showInfo(BuildContext context, int unexcused) {
    final rows = [
      ('2,00–2,99', 8),
      ('3,00–3,99', 25),
      ('4,00–4,49', 42),
      ('4,50–5,00', 59),
    ];
    final cs = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => TintaAlertDialog(
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(22.0))),
        icon: Icon(Icons.savings_outlined, size: 32, color: cs.secondary),
        title: const Text('Szakképzési ösztöndíj',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Technikumban és szakképző iskolában havonta jár. Az '
                'összegét a tavalyi év végi bizonyítványod átlaga határozza '
                'meg, ezért a mostani jegyeid a jövő évi ösztöndíjat '
                'döntik el.',
                style: TextStyle(height: 1.35),
              ),
              const SizedBox(height: 12),
              for (final (band, pct) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    Expanded(child: Text(band)),
                    Text(_ft(scholarshipBase * pct ~/ 100),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
              const SizedBox(height: 12),
              Text(
                'Technikum 9–10.: mindenki havi ${_ft(scholarshipBase * 8 ~/ 100)}. '
                'Szakképző iskola 9.: ${_ft(scholarshipBase * 16 ~/ 100)}. '
                'Ha nincs tavalyi év végi jegyed: ${_ft(scholarshipBase * 16 ~/ 100)}.\n\n'
                'Nem jár, ha hatnál több igazolatlan órád van (a tanév '
                'hátralévő részére), ha évet kell ismételned, vagy ha '
                'duális képzésben munkaszerződéssel tanulsz (ott fizetést '
                'kapsz).\n\n'
                'Ez csak becslés: az év végi jegyet a tanár adja, és az '
                'összeg $scholarshipBaseYear-es, évente változhat.',
                style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: cs.onSurface.withValues(alpha: 0.7)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => launchUrl(Uri.parse(scholarshipSource)),
            child: const Text('Jogszabály'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Rendben'),
          ),
        ],
      ),
    );
  }
}
