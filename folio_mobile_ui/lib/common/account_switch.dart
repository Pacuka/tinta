import 'package:flutter/widgets.dart';
import 'package:folio/api/providers/sync.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/providers/absence_provider.dart';
import 'package:folio_kreta_api/providers/event_provider.dart';
import 'package:folio_kreta_api/providers/exam_provider.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio_kreta_api/providers/homework_provider.dart';
import 'package:folio_kreta_api/providers/message_provider.dart';
import 'package:folio_kreta_api/providers/note_provider.dart';
import 'package:folio_kreta_api/providers/timetable_provider.dart';
import 'package:provider/provider.dart';

/// Switches the whole app to [account] (notification of another child,
/// parents' overview). Shows the stored data right away, then syncs.
/// A failed token refresh still switches: the status bar then asks for a
/// new login, like on any expired account.
Future<void> switchToAccount(BuildContext context, User account) async {
  final user = Provider.of<UserProvider>(context, listen: false);
  final kreta = Provider.of<KretaClient>(context, listen: false);
  if (user.id == account.id) return;

  user.setUser(account.id);
  kreta.accessToken = account.accessToken;
  kreta.refreshToken = account.refreshToken;
  kreta.idpApplicationCookie = account.idpApplication;
  await kreta.refreshLogin();
  if (!context.mounted) return;

  await Future.wait([
    Provider.of<GradeProvider>(context, listen: false).restore(),
    Provider.of<TimetableProvider>(context, listen: false).restoreUser(),
    Provider.of<ExamProvider>(context, listen: false).restore(),
    Provider.of<HomeworkProvider>(context, listen: false).restore(),
    Provider.of<MessageProvider>(context, listen: false).restore(),
    Provider.of<MessageProvider>(context, listen: false).restoreRecipients(),
    Provider.of<NoteProvider>(context, listen: false).restore(),
    Provider.of<EventProvider>(context, listen: false).restore(),
    Provider.of<AbsenceProvider>(context, listen: false).restore(),
  ]);
  user.setUser(account.id);
  if (context.mounted) syncAll(context);
}
