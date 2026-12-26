import 'dart:async';

// ignore_for_file: use_build_context_synchronously

import 'dart:math' show max, min;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:folio/helpers/message_drafts.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/theme/colors/utils.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio/utils/presentation.dart';
import 'package:folio_kreta_api/models/message.dart';
import 'package:folio_kreta_api/providers/message_provider.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/rounded_bottom_sheet.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/sheet_scroll_view.dart';
import 'package:folio_mobile_ui/common/custom_snack_bar.dart';
import 'package:folio_mobile_ui/common/round_border_icon.dart';
import 'package:folio_mobile_ui/pages/absences/justification/attachments.dart';
import 'package:folio_mobile_ui/pages/messages/send_message/send_message.i18n.dart';

class SendMessageSheet extends StatefulWidget {
  const SendMessageSheet(this.availableRecipients,
      {super.key, this.replyTo, this.draftKey});

  final List<SendRecipient> availableRecipients;

  /// The received message this one answers: its sender is the recipient.
  final Message? replyTo;

  /// Continue this draft, e.g. an answer whose message is gone by now.
  final String? draftKey;

  static void show(BuildContext context, List<SendRecipient> recipients,
          {Message? replyTo, String? draftKey}) =>
      showDraggableModalSheet<void>(
        context,
        builder: (ctx) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: RoundedBottomSheet(
            showHandle: false,
            child: SendMessageSheet(recipients,
                replyTo: replyTo, draftKey: draftKey),
          ),
        ),
      );

  @override
  SendMessageSheetState createState() => SendMessageSheetState();
}

class SendMessageSheetState extends State<SendMessageSheet> {
  late MessageProvider messageProvider;

  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  /// Picked files, uploaded to KRÉTA's temporary storage right away
  /// (same flow as justification attachments).
  final _attachments = AttachmentController();
  bool _sending = false;

  /// Why it was not sent. Shown in the sheet: a snack bar would be behind it.
  String? _error;

  /// The unsent text is kept: the sheet is easy to pull down by accident, and
  /// the system may close the app in the background.
  late final String _draftKey;
  bool _sent = false;
  Timer? _draftTimer;

  List<SendRecipient> selectedRecipients = [];
  late List<SendRecipient> _available;

  @override
  void initState() {
    super.initState();
    _available = List.from(widget.availableRecipients);
    final replyTo = widget.replyTo;
    if (replyTo != null)
      _subjectController.text = replySubject(replyTo.subject);
    final account = Provider.of<UserProvider>(context, listen: false).id;
    _draftKey = widget.draftKey ??
        MessageDrafts.key('$account', replyTo?.id.toString());
    _subjectController.addListener(_draftSoon);
    _messageController.addListener(_draftSoon);
    _restoreDraft();
  }

  Future<void> _restoreDraft() async {
    final draft = await MessageDrafts.instance.get(_draftKey);
    if (!mounted) return;
    // someone who already started typing goes on with that
    if (draft != null && _messageController.text.isEmpty) {
      _subjectController.text = draft.subject;
      _messageController.text = draft.text;
      setState(() {
        for (final id in draft.to) {
          final i = _available.indexWhere((r) => r.id == id);
          if (i >= 0) selectedRecipients.add(_available.removeAt(i));
        }
      });
      // nothing changed yet: a recipient missing from the list stays saved
      _draftTimer?.cancel();
    }
  }

  void _draftSoon() {
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 600), _saveDraft);
  }

  void _saveDraft() {
    if (_sent) return;
    MessageDrafts.instance.put(
        _draftKey,
        MessageDraft(
          subject: _subjectController.text,
          text: _messageController.text,
          name: widget.replyTo?.author ??
              selectedRecipients.map((r) => r.name ?? '').join(', '),
          to: [for (final r in selectedRecipients) r.id ?? 0],
        ));
  }

  @override
  void dispose() {
    // only what is not saved yet
    if (_draftTimer?.isActive ?? false) _saveDraft();
    _draftTimer?.cancel();
    _subjectController.dispose();
    _messageController.dispose();
    _attachments.dispose();
    super.dispose();
  }

  void _showRecipientPicker() {
    if (_available.isEmpty) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6,
        ),
        child: TintaSheetSurface(
            borderRadius: 20.0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12.0, bottom: 8.0),
                  decoration: BoxDecoration(
                    color: AppColors.of(context).text.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20.0, vertical: 8.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "select_recipient".i18n,
                      style: TextStyle(
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                        color: AppColors.of(context).text,
                      ),
                    ),
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _available.length,
                    itemBuilder: (_, i) {
                      final r = _available[i];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20.0, vertical: 2.0),
                        title: Text(
                          r.name ?? (r.id ?? 'Nincs név').toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.of(context).text,
                          ),
                        ),
                        onTap: () {
                          setState(() {
                            selectedRecipients.add(r);
                            _available.remove(r);
                          });
                          _draftSoon();
                          Navigator.of(ctx).pop();
                        },
                      );
                    },
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom + 12.0),
              ],
            )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    messageProvider = Provider.of<MessageProvider>(context);
    // What the keyboard leaves free, so the send button stays above it.
    final mq = MediaQuery.of(context);
    final room = max(
      0.0,
      mq.size.height - mq.viewInsets.bottom - mq.viewPadding.top - 24.0,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: min(mq.size.height * 0.88, room),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(12.0),
          ),
        ),
        child: Stack(
          children: [
            // Background SVG + gradient
            Stack(
              children: [
                popupArtFade(
                  context,
                  stops: const [0.0, 0.3, 0.6, 0.95],
                  child: SvgPicture.asset(
                    "assets/svg/cover_arts/line.svg",
                    // ignore: deprecated_member_use
                    color: ColorsUtils()
                        .fade(context, Theme.of(context).colorScheme.secondary,
                            darkenAmount: 0.1, lightenAmount: 0.1)
                        .withValues(alpha: 0.33),
                    width: MediaQuery.of(context).size.width,
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12.0),
                    ),
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).scaffoldBackgroundColor,
                        Theme.of(context)
                            .scaffoldBackgroundColor
                            .withValues(alpha: 0.1),
                        Theme.of(context)
                            .scaffoldBackgroundColor
                            .withValues(alpha: 0.1),
                        Theme.of(context).scaffoldBackgroundColor,
                      ],
                      stops: const [0.0, 0.3, 0.6, 0.95],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  width: MediaQuery.of(context).size.width,
                  height: 200.0,
                ),
              ],
            ),

            // as tall as the content, up to the limit above
            Column(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: SheetScrollView(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 18.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Handle
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: ColorsUtils()
                                .fade(context,
                                    Theme.of(context).colorScheme.secondary,
                                    darkenAmount: 0.1, lightenAmount: 0.1)
                                .withValues(alpha: 0.33),
                            borderRadius: BorderRadius.circular(2.0),
                          ),
                        ),

                        const SizedBox(height: 14.0),

                        // Centered icon
                        Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            borderRadius: BorderRadius.circular(50.0),
                          ),
                          child: RoundBorderIcon(
                            color: ColorsUtils()
                                .darken(
                                  Theme.of(context).colorScheme.secondary,
                                  amount: 0.1,
                                )
                                .withValues(alpha: 0.9),
                            width: 1.5,
                            padding: 10.0,
                            icon: Icon(
                              Icons.edit_rounded,
                              size: 32.0,
                              color: ColorsUtils()
                                  .darken(
                                    Theme.of(context).colorScheme.secondary,
                                    amount: 0.1,
                                  )
                                  .withValues(alpha: 0.8),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24.0),

                        // Recipients card
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(12.0),
                              bottom: Radius.circular(6.0),
                            ),
                          ),
                          padding: const EdgeInsets.all(14.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (widget.replyTo == null
                                        ? "send_message"
                                        : "reply")
                                    .i18n,
                                style: TextStyle(
                                  color: AppColors.of(context).text,
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10.0),
                              Wrap(
                                spacing: 6.0,
                                runSpacing: 6.0,
                                children: [
                                  if (widget.replyTo != null)
                                    Text(
                                      "${"reply_to".i18n} "
                                      "${Presentation.teacher(widget.replyTo!.author)}",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.of(context)
                                            .text
                                            .withValues(alpha: 0.75),
                                      ),
                                    ),
                                  ...selectedRecipients.map(
                                    (r) => GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          selectedRecipients.remove(r);
                                          _available.add(r);
                                        });
                                        _draftSoon();
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10.0, vertical: 5.0),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .secondaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(20.0),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              r.name ??
                                                  (r.id ?? 'Nincs név')
                                                      .toString(),
                                              style: TextStyle(
                                                fontSize: 13.0,
                                                fontWeight: FontWeight.w600,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSecondaryContainer,
                                              ),
                                            ),
                                            const SizedBox(width: 4.0),
                                            Icon(
                                              Icons.close_rounded,
                                              size: 14.0,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSecondaryContainer
                                                  .withValues(alpha: 0.7),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_available.isNotEmpty)
                                    GestureDetector(
                                      onTap: _showRecipientPicker,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10.0, vertical: 5.0),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .secondary
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(20.0),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.add_rounded,
                                              size: 15.0,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                            ),
                                            const SizedBox(width: 4.0),
                                            Text(
                                              "select_recipient".i18n,
                                              style: TextStyle(
                                                fontSize: 13.0,
                                                fontWeight: FontWeight.w600,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .secondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Subject card
                        const SizedBox(height: 6.0),
                        _NeutralTextField(
                          controller: _subjectController,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6.0),
                            bottom: Radius.circular(6.0),
                          ),
                          hintText: "message_subject".i18n,
                          fontWeight: FontWeight.w600,
                          fontSize: 16.0,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(100),
                          ],
                        ),

                        // Content card
                        const SizedBox(height: 6.0),
                        _NeutralTextField(
                          controller: _messageController,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6.0),
                            bottom: Radius.circular(12.0),
                          ),
                          hintText: "message_text".i18n,
                          fontWeight: FontWeight.w500,
                          fontSize: 15.0,
                          keyboardType: TextInputType.multiline,
                          maxLines: 8,
                          minLines: 4,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(500),
                          ],
                        ),

                        const SizedBox(height: 12.0),

                        // Full width, so the title stays left-aligned when empty.
                        SizedBox(
                          width: double.infinity,
                          child: AttachmentSection(
                            title: "attachments".i18n,
                            controller: _attachments,
                            maxItems: 5,
                            enabled: !_sending,
                          ),
                        ),
                        const SizedBox(height: 12.0),
                      ],
                    ),
                  ),
                ),
              ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22.0, 8.0, 22.0, 0.0),
                  child: Semantics(
                    liveRegion: true,
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded,
                            size: 20.0,
                            color: Theme.of(context).colorScheme.error),
                        const SizedBox(width: 10.0),
                        Expanded(
                          child: Text(
                            error.i18n,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // Pinned below the scrolled part: always in reach
              Padding(
                padding: EdgeInsets.fromLTRB(18.0, 8.0, 18.0, 12.0),
                child:
                    // Send button: waits for uploads, keeps the draft on failure
                    ListenableBuilder(
                  listenable: _attachments,
                  builder: (context, _) => SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _sending || _attachments.uploading
                          ? null
                          : () async {
                              if (_messageController.text.replaceAll(' ', '') ==
                                  '') return;
                              if (widget.replyTo == null &&
                                  selectedRecipients.isEmpty) return;
                              if (_attachments.hasFailed) {
                                setState(() => _error = 'attach_failed');
                                return;
                              }
                              setState(() {
                                _sending = true;
                                _error = null;
                              });

                              final subjectText =
                                  _subjectController.text.replaceAll(' ', '') !=
                                          ''
                                      ? _subjectController.text
                                      : 'Nincs tárgy';

                              // No network / timeout can throw instead of
                              // returning; treat it as a failed send so the
                              // draft stays and the user gets told.
                              String? res;
                              try {
                                res = await messageProvider.sendMessage(
                                  recipients: selectedRecipients,
                                  replyTo: widget.replyTo,
                                  subject: subjectText,
                                  messageText: _messageController.text,
                                  attachments: _attachments.uploaded,
                                );
                              } catch (_) {
                                res = 'send_failed';
                              }
                              if (res == 'successfully_sent') {
                                _sent = true;
                                MessageDrafts.instance.remove(_draftKey);
                              }
                              if (!mounted) return;
                              setState(() => _sending = false);

                              // keep the sheet and the draft
                              if (res == 'send_failed') {
                                setState(() => _error = 'send_failed');
                                return;
                              }
                              if (res == 'send_permission_error') {
                                setState(() => _error = widget.replyTo == null
                                    ? 'cant_send'
                                    : 'cant_reply');
                                return;
                              }
                              if (res == 'successfully_sent') {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    CustomSnackBar(
                                        content: Text('sent'.i18n),
                                        context: context));
                                // Show the new message in the Sent tab right away.
                                messageProvider
                                    .fetch(type: MessageType.sent)
                                    .catchError((_) {});
                              }

                              Navigator.of(context).pop();
                            },
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator.adaptive(
                                  strokeWidth: 2))
                          : const Icon(Icons.send_rounded, size: 18.0),
                      label: Text("send".i18n),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _NeutralTextField extends StatelessWidget {
  const _NeutralTextField({
    required this.controller,
    required this.borderRadius,
    required this.hintText,
    required this.fontWeight,
    required this.fontSize,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.minLines = 1,
    this.inputFormatters = const [],
  });

  final TextEditingController controller;
  final BorderRadiusGeometry borderRadius;
  final String hintText;
  final FontWeight fontWeight;
  final double fontSize;
  final TextInputType keyboardType;
  final int maxLines;
  final int minLines;
  final List<TextInputFormatter> inputFormatters;

  @override
  Widget build(BuildContext context) {
    final textColor = AppColors.of(context).text;
    final neutralColor = textColor.withValues(alpha: 0.5);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: borderRadius,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 4.0),
      child: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: neutralColor,
              ),
          textSelectionTheme: TextSelectionThemeData(
            cursorColor: neutralColor,
            selectionColor: textColor.withValues(alpha: 0.15),
            selectionHandleColor: neutralColor,
          ),
        ),
        child: TextField(
          controller: controller,
          cursorColor: neutralColor,
          style: TextStyle(
            fontWeight: fontWeight,
            fontSize: fontSize,
            color: textColor,
          ),
          autocorrect: true,
          keyboardType: keyboardType,
          maxLines: maxLines,
          minLines: minLines,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            hintText: hintText,
            hintStyle: TextStyle(
              color: textColor.withValues(alpha: 0.4),
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
