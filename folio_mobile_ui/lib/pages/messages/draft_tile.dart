import 'package:flutter/material.dart';
import 'package:folio/helpers/message_drafts.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/utils/presentation.dart';
import 'package:folio_mobile_ui/common/round_border_icon.dart';

import 'messages_page.i18n.dart';

/// An unsent message in the drafts tab, looks like [MessageTile].
class DraftTile extends StatelessWidget {
  const DraftTile(this.draft,
      {super.key, required this.onTap, required this.onDelete});

  final MessageDraft draft;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final text = draft.text.trim();
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: ListTile(
          onTap: onTap,
          visualDensity: VisualDensity.compact,
          contentPadding: const EdgeInsets.only(left: 8.0),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
          leading: const RoundBorderIcon(
            icon: Icon(Icons.edit_outlined, size: 22.0),
            padding: 6.0,
            width: 1.0,
          ),
          title: Text(
            draft.name.isEmpty
                ? "no_recipient".i18n
                : Presentation.teacher(draft.name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5),
          ),
          subtitle: Text(
            text.isEmpty ? draft.subject : text.replaceAll('\n', ' '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14.0),
          ),
          trailing: IconButton(
            tooltip: "delete_draft".i18n,
            icon: Icon(Icons.delete_outline_rounded,
                color: AppColors.of(context).text.withValues(alpha: .7)),
            onPressed: onDelete,
          ),
        ),
      ),
    );
  }
}
