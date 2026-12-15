import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:flutter/material.dart';
import 'package:folio_mobile_ui/common/ink_motion.dart';
import 'package:folio_mobile_ui/common/ink_stroke.dart';

/// Header with back button + title, like the other Több pages.
class RecordPageScaffold extends StatelessWidget {
  const RecordPageScaffold({
    super.key,
    required this.title,
    required this.onRefresh,
    required this.children,
  });

  final String title;
  final Future<void> Function() onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 0.0),
              child: Row(children: [
                Transform.translate(
                  offset: const Offset(-5.0, 0),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Padding(
                      // 44pt tap target (Apple HIG)
                      padding: const EdgeInsets.all(5.0),
                      child: Container(
                        padding: const EdgeInsets.all(8.0),
                        decoration: BoxDecoration(
                          color:
                              scheme.onPrimaryContainer.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: Icon(Icons.arrow_back_ios_new_rounded,
                            size: 18.0, color: scheme.onPrimaryContainer),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2.0),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onPrimaryContainer,
                      fontSize: 28.0,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
              ]),
            ),
          ),
          const InkStroke(style: InkStyle.drop),
          Expanded(
            child: TintaRefresh(
              color: scheme.secondary,
              onRefresh: onRefresh,
              child: ListView(
                physics: const TintaScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 100.0),
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget recordSectionHeader(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.only(top: 18.0, bottom: 8.0, left: 4.0),
      child: Text(text,
          style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6))),
    );
