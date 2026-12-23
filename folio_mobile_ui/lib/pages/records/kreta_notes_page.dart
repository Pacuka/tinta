import 'package:flutter/material.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio_kreta_api/providers/note_provider.dart';
import 'package:folio_mobile_ui/common/empty.dart';
import 'package:folio_mobile_ui/common/widgets/note/note_viewable.dart';
import 'package:i18n_extension/i18n_extension.dart' show I18n;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'record_page_scaffold.dart';
import 'records.i18n.dart';

/// KRÉTA notes (szaktanári, osztályfőnöki, intők, dicséretek), newest first,
/// grouped by month. Until now they were only on an optional home widget.
class KretaNotesPage extends StatelessWidget {
  const KretaNotesPage({super.key});

  /// Shown in Több only when there is something to show.
  static bool shown(BuildContext context) =>
      Provider.of<NoteProvider>(context).notes.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<NoteProvider>(context);
    final notes = [...provider.notes]..sort((a, b) => b.date.compareTo(a.date));
    final locale = I18n.of(context).locale.toString();

    final children = <Widget>[];
    String? month;
    for (final n in notes) {
      final m = DateFormat.yMMMM(locale).format(n.date);
      if (m != month) {
        month = m;
        children.add(recordSectionHeader(context, m));
      }
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        // the same card as in the home feed
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(glassRadius(context, 16.0)),
            border: Border.fromBorderSide(glassHairline(context)),
          ),
          child: NoteViewable(n),
        ),
      ));
    }
    if (notes.isEmpty) {
      children.add(Empty(subtitle: "kreta_notes_empty".i18n));
    }

    return RecordPageScaffold(
      title: "kreta_notes".i18n,
      onRefresh: provider.fetch,
      children: children,
    );
  }
}
