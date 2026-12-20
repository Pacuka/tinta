// import 'package:folio_mobile_ui/pages/absences/absences_page.dart';
import 'package:folio_mobile_ui/pages/absences/absences_page.dart';
import 'package:folio_mobile_ui/pages/grades/grades_page.dart';
import 'package:folio_mobile_ui/pages/home/home_page.dart';
import 'package:folio_mobile_ui/pages/children/children_page.dart';
import 'package:folio_mobile_ui/pages/messages/messages_page.dart';
import 'package:folio_mobile_ui/pages/notes/notes_page.dart';
// import 'package:folio_mobile_ui/pages/messages/messages_page.dart';
import 'package:folio_mobile_ui/pages/timetable/timetable_page.dart';
import 'package:flutter/material.dart';
import 'package:animations/animations.dart';

Route navigationRouteHandler(RouteSettings settings) {
  switch (settings.name) {
    case "home":
      return navigationPageRoute((context) => const HomePage());
    case "grades":
      return navigationPageRoute((context) => const GradesPage());
    case "timetable":
      return navigationPageRoute((context) => const TimetablePage());
    case "children":
      return navigationPageRoute((context) => const ChildrenPage());
    case "notes":
      return navigationPageRoute((context) => const NotesPage());
    case "absences":
      return navigationPageRoute((context) => const AbsencesPage());
    case "messages":
      return navigationPageRoute((context) => const MessagesPage());
    // case "absences":
    //   return navigationPageRoute((context) => const AbsencesPage());
    default:
      return navigationPageRoute((context) => const HomePage());
  }
}

Route navigationPageRoute(Widget Function(BuildContext) builder) {
  return PageRouteBuilder(
    pageBuilder: (context, _, __) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeThroughTransition(
        fillColor: Theme.of(context).scaffoldBackgroundColor,
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        child: SnapshotWhileAnimating(animation: animation, child: child),
      );
    },
  );
}

/// The fade-through scales the incoming page from 92% to 100%. Impeller
/// draws text again at every new size, so each frame of a tab switch spent
/// 5-7 ms on new glyphs (Órarend: 17% of the frames late, Redmi,
/// 2026-12-20). So the incoming page is drawn once into a picture and that
/// picture is scaled; when the transition ends, the live page is back.
///
/// The picture is taken only once the page starts to show (the first ~35%
/// of the transition it is fully transparent): by then its first builds,
/// scroll-to-today jumps and such have run, so what it shows is current.
/// The outgoing page only fades and stays live.
class SnapshotWhileAnimating extends StatefulWidget {
  const SnapshotWhileAnimating(
      {super.key, required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  /// Where the fade-through starts to show the incoming page.
  static const double showsFrom = 0.3;

  @override
  State<SnapshotWhileAnimating> createState() => _SnapshotWhileAnimatingState();
}

class _SnapshotWhileAnimatingState extends State<SnapshotWhileAnimating> {
  final _controller = SnapshotController();

  @override
  void initState() {
    super.initState();
    widget.animation.addListener(_update);
    _update();
  }

  @override
  void didUpdateWidget(SnapshotWhileAnimating old) {
    super.didUpdateWidget(old);
    if (old.animation != widget.animation) {
      old.animation.removeListener(_update);
      widget.animation.addListener(_update);
      _update();
    }
  }

  void _update() {
    final a = widget.animation;
    final snap = a.status == AnimationStatus.forward &&
        a.value >= SnapshotWhileAnimating.showsFrom;
    if (_controller.allowSnapshotting != snap) {
      _controller.allowSnapshotting = snap;
    }
  }

  @override
  void dispose() {
    widget.animation.removeListener(_update);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SnapshotWidget(
        controller: _controller,
        mode: SnapshotMode.permissive,
        child: widget.child,
      );
}
