import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/helpers/rounding_limits.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:folio/ui/widgets/grade/grade_tile.dart';
import 'package:folio/utils/format.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_kreta_api/providers/absence_provider.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio_kreta_api/providers/timetable_provider.dart';
import 'package:folio_mobile_ui/common/panel/panel_button.dart';
import 'package:folio_mobile_ui/common/splitted_panel/splitted_panel.dart';
import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';
import 'package:provider/provider.dart';

import 'rounding_screen.i18n.dart';

String _show(int cents) =>
    (cents / 100).toStringAsFixed(2).replaceAll('.', ',');

/// "5: 4,67, 4: 3,50, 3: 2,50, 2: 1,50"
String _all(RoundingLimits l) => [
      for (var i = l.cents.length - 1; i >= 0; i--)
        '${RoundingLimits.marks[i]}: ${_show(l.cents[i])}',
    ].join(', ');

/// Settings row that opens the rounding page.
class MenuRounding extends StatelessWidget {
  const MenuRounding({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context).text.withValues(alpha: 0.95);
    return PanelButton(
      onPressed: () => RoundingScreen.open(context),
      title: Text('rounding'.i18n),
      leading: Icon(Icons.commit_rounded, size: 22.0, color: c),
      trailing: Icon(Icons.keyboard_arrow_right_rounded, size: 22.0, color: c),
    );
  }
}

/// From which average each mark is given: in general, or for one [subject].
class RoundingScreen extends StatefulWidget {
  const RoundingScreen({super.key, this.subject});

  final GradeSubject? subject;

  static Future<void> open(BuildContext context, {GradeSubject? subject}) =>
      Navigator.of(context, rootNavigator: true).push(CupertinoPageRoute(
          builder: (_) =>
              PhoneColumn(child: RoundingScreen(subject: subject))));

  @override
  State<RoundingScreen> createState() => _RoundingScreenState();
}

class _RoundingScreenState extends State<RoundingScreen> {
  static final _basic = RoundingLimits.uniform(5);

  late final _settings = Provider.of<SettingsProvider>(context, listen: false);
  late final _grades = Provider.of<GradeProvider>(context, listen: false);

  RoundingLimits? get _own => widget.subject == null
      ? null
      : _grades.customRoundingOf(widget.subject!.id);
  RoundingLimits get _saved => _own ?? _settings.roundingLimits;

  late final _fields = [
    for (final c in _saved.cents) TextEditingController(text: _show(c)),
  ];
  var _saving = false;

  @override
  void dispose() {
    for (final f in _fields) {
      f.dispose();
    }
    super.dispose();
  }

  int? _cents(int i) {
    final v = double.tryParse(_fields[i].text.trim().replaceAll(',', '.'));
    if (v == null || !v.isFinite) return null;
    final c = (v * 100).round();
    return RoundingLimits.valid(RoundingLimits.marks[i], c) ? c : null;
  }

  RoundingLimits? get _typed {
    final c = [for (var i = 0; i < _fields.length; i++) _cents(i)];
    return c.contains(null) ? null : RoundingLimits.of(c.cast<int>());
  }

  void _fill(RoundingLimits l) => setState(() {
        for (final (i, c) in l.cents.indexed) {
          _fields[i].text = _show(c);
        }
      });

  /// [limits] null: the subject follows the general rule again.
  Future<void> _save(RoundingLimits? limits) async {
    FocusScope.of(context).unfocus();
    final subject = widget.subject;
    if (subject == null) {
      await _settings.update(roundingLimits: limits);
      if (mounted) setState(() {});
      return;
    }
    setState(() => _saving = true);
    final timetable = Provider.of<TimetableProvider>(context, listen: false);
    final absences = Provider.of<AbsenceProvider>(context, listen: false);
    try {
      await _grades.setCustomRounding(subject.id, limits);
      await timetable.convertBySettings();
      await absences.convertBySettings();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _row(int i) {
    final mark = RoundingLimits.marks[i];
    final muted = AppColors.of(context).text.withValues(alpha: .6);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      child: Row(
        children: [
          GradeValueWidget(GradeValue(mark, '', '', 100),
              fill: true, size: 38.0),
          const SizedBox(width: 14.0),
          Expanded(
            child: Text('rounding_from'.i18n,
                style: TextStyle(fontSize: 15.0, color: muted)),
          ),
          SizedBox(
            width: 150.0,
            child: Semantics(
              label: '$mark, ${'rounding_from'.i18n}',
              child: TextField(
                key: ValueKey('limit$mark'),
                controller: _fields[i],
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                  LengthLimitingTextInputFormatter(4),
                ],
                textAlign: TextAlign.center,
                textInputAction: i < _fields.length - 1
                    ? TextInputAction.next
                    : TextInputAction.done,
                style: const TextStyle(
                    fontSize: 18.0, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12.0))),
                  errorMaxLines: 3,
                  errorText: _cents(i) == null
                      ? 'rounding_range'.i18n.fill([
                          _show((mark - 1) * 100 + 1),
                          _show(mark * 100),
                        ])
                      : null,
                ),
                onTap: () => _fields[i].selection = TextSelection(
                    baseOffset: 0, extentOffset: _fields[i].text.length),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final muted =
        TextStyle(fontSize: 14.0, color: colors.text.withValues(alpha: .65));
    final subject = widget.subject;
    final typed = _typed;
    final back = subject != null
        ? (_own == null ? null : () => _save(null))
        : (typed == _basic ? null : () => _fill(_basic));
    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Theme.of(context).scaffoldBackgroundColor,
        leading: BackButton(color: colors.text),
        title: Text(
          subject == null ? 'rounding'.i18n : _name(subject),
          style: TextStyle(color: colors.text, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        physics: const TintaScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            24.0, 8.0, 24.0, 24.0 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text('rounding_about'.i18n, style: muted),
          const SizedBox(height: 12.0),
          SplittedPanel(
            padding: EdgeInsets.zero,
            cardPadding: const EdgeInsets.all(4.0),
            children: [
              for (var i = _fields.length - 1; i >= 0; i--) _row(i),
            ],
          ),
          const SizedBox(height: 12.0),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            overflowAlignment: OverflowBarAlignment.end,
            spacing: 8.0,
            children: [
              if (back != null)
                TextButton(
                  onPressed: _saving ? null : back,
                  child: Text(
                      (subject == null ? 'rounding_reset' : 'rounding_general')
                          .i18n),
                ),
              FilledButton(
                onPressed: _saving || typed == null || typed == _saved
                    ? null
                    : () => _save(typed),
                child: Text('rounding_save'.i18n),
              ),
            ],
          ),
          if (subject == null) const _Subjects(),
        ],
      ),
    );
  }
}

String _name(GradeSubject s) => s.renamedTo ?? s.name.capital();

class _Subjects extends StatelessWidget {
  const _Subjects();

  @override
  Widget build(BuildContext context) {
    final grades = Provider.of<GradeProvider>(context);
    final subjects = {for (final g in grades.grades) g.subject}.toList()
      ..sort((a, b) {
        final own = (grades.customRoundingOf(a.id) == null ? 1 : 0) -
            (grades.customRoundingOf(b.id) == null ? 1 : 0);
        return own != 0 ? own : _name(a).compareTo(_name(b));
      });
    if (subjects.isEmpty) return const SizedBox();
    final colors = AppColors.of(context);
    final muted =
        TextStyle(fontSize: 13.5, color: colors.text.withValues(alpha: .65));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24.0),
        Text('rounding_subjects'.i18n,
            style:
                const TextStyle(fontSize: 17.0, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4.0),
        Text('rounding_subjects_about'.i18n, style: muted),
        const SizedBox(height: 12.0),
        SplittedPanel(
          padding: EdgeInsets.zero,
          cardPadding: const EdgeInsets.all(4.0),
          children: [
            for (final s in subjects)
              // the panel's own colour would hide the tap effect
              Material(
                type: MaterialType.transparency,
                child: ListTile(
                  onTap: () => RoundingScreen.open(context, subject: s),
                  title: Text(_name(s),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      switch (grades.customRoundingOf(s.id)) {
                        final l? => _all(l),
                        null => 'rounding_as_general'.i18n,
                      },
                      style: muted),
                  trailing: const Icon(Icons.keyboard_arrow_right_rounded),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
