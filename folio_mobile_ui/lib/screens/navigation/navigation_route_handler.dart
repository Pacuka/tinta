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
        child: SnapshotWhileAnimating(
          animations: [animation, secondaryAnimation],
          child: child,
        ),
      );
    },
  );
}

/// The fade-through scales the page from 92% to 100%. Impeller draws text
/// again at every new size, so each frame of a tab switch spent 5-7 ms on
/// new glyphs (Órarend: 17% of the frames late, Redmi, 2026-12-20). While
/// the transition runs, the page is drawn once into a picture and that
/// picture is scaled; when it ends, the live page is back. Android's own
/// page transitions do the same.
class SnapshotWhileAnimating extends StatefulWidget {
  const SnapshotWhileAnimating(
      {super.key, required this.animations, required this.child});

  final List<Animation<double>> animations;
  final Widget child;

  @override
  State<SnapshotWhileAnimating> createState() => _SnapshotWhileAnimatingState();
}

class _SnapshotWhileAnimatingState extends State<SnapshotWhileAnimating> {
  final _controller = SnapshotController();

  @override
  void initState() {
    super.initState();
    for (final a in widget.animations) {
      a.addStatusListener(_update);
    }
    _update(AnimationStatus.completed);
  }

  @override
  void didUpdateWidget(SnapshotWhileAnimating old) {
    super.didUpdateWidget(old);
    for (final a in old.animations) {
      a.removeStatusListener(_update);
    }
    for (final a in widget.animations) {
      a.addStatusListener(_update);
    }
    _update(AnimationStatus.completed);
  }

  void _update(AnimationStatus _) {
    _controller.allowSnapshotting = widget.animations.any((a) => a.isAnimating);
  }

  @override
  void dispose() {
    for (final a in widget.animations) {
      a.removeStatusListener(_update);
    }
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
