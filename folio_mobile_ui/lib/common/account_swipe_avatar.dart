import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/models/user.dart';
import 'package:folio_mobile_ui/common/account_switch.dart';
import 'package:folio_mobile_ui/common/profile_image/profile_image.dart';
import 'package:folio_mobile_ui/screens/navigation/more_menu.dart';
import 'package:provider/provider.dart';

/// Profile picture in the home header, like in Gmail: swipe it up for the
/// next account, down for the previous one; a tap opens the "Több" menu
/// (account list). Only shown with two or more accounts.
class AccountSwipeAvatar extends StatefulWidget {
  const AccountSwipeAvatar({super.key});

  @override
  State<AccountSwipeAvatar> createState() => _AccountSwipeAvatarState();
}

class _AccountSwipeAvatarState extends State<AccountSwipeAvatar> {
  bool _switching = false;

  /// +1: the new picture comes from below (swiped up), -1: from above.
  int _direction = 1;

  /// Finger movement while dragging, for a little follow-the-finger feel.
  double _drag = 0;

  Future<void> _go(int step) async {
    if (_switching) return;
    final users = Provider.of<UserProvider>(context, listen: false);
    final next = neighbourAccount(users.getUsers(), users.id, step);
    if (next == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _switching = true;
      _direction = step;
    });
    try {
      await switchToAccount(context, next);
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = Provider.of<UserProvider>(context);
    final all = users.getUsers();
    final user = users.user;
    if (all.length < 2 || user == null) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;

    return Semantics(
      label: "Fiókváltás: ${user.displayName}. Húzd fel vagy le a "
          "következő fiókhoz.",
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => MoreMenu.show(context),
        onVerticalDragUpdate: (d) =>
            setState(() => _drag = (_drag + d.delta.dy).clamp(-14.0, 14.0)),
        onVerticalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          final moved = _drag;
          setState(() => _drag = 0);
          if (v < -150 || moved <= -10) {
            _go(1);
          } else if (v > 150 || moved >= 10) {
            _go(-1);
          }
        },
        onVerticalDragCancel: () => setState(() => _drag = 0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
          child: SizedBox(
            width: 40,
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // a thin track hints that it slides up and down
                Container(
                  width: 4,
                  height: 52,
                  decoration: BoxDecoration(
                    color: cs.onSurface.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                AnimatedSlide(
                  offset: Offset(0, _drag / 40),
                  duration: const Duration(milliseconds: 80),
                  child: ClipRect(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, anim) {
                        final incoming = child.key == ValueKey(user.id);
                        final from = incoming
                            ? Offset(0, _direction.toDouble())
                            : Offset(0, -_direction.toDouble());
                        return SlideTransition(
                          position: Tween(begin: from, end: Offset.zero)
                              .animate(CurvedAnimation(
                                  parent: anim, curve: Curves.easeOutCubic)),
                          child: FadeTransition(opacity: anim, child: child),
                        );
                      },
                      child: ProfileImage(
                        key: ValueKey(user.id),
                        name: user.shortName,
                        radius: 18,
                        role: user.role,
                        backgroundColor: cs.tertiary,
                        profilePictureString: user.picture,
                      ),
                    ),
                  ),
                ),
                if (_switching)
                  const SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// For tests: the account after/before the selected one, wrapping around.
User? neighbourAccount(List<User> all, String? selectedId, int step) {
  if (all.length < 2) return null;
  final i = all.indexWhere((u) => u.id == selectedId);
  return all[(i + step) % all.length];
}
