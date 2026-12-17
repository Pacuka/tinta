import 'package:folio/theme/colors/colors.dart';
import 'package:flutter/material.dart';

class TickTile extends StatefulWidget {
  const TickTile({
    super.key,
    this.onTap,
    this.onOpen,
    this.isTicked = false,
    required this.title,
    this.description,
    this.padding,
  });

  final Function(bool)? onTap;

  /// When given, tapping the row calls this and only the circle ticks.
  /// Without it, tapping anywhere on the row ticks (old behaviour).
  final VoidCallback? onOpen;
  final bool isTicked;
  final String title;
  final String? description;
  final EdgeInsetsGeometry? padding;

  @override
  TickTileState createState() => TickTileState();
}

class TickTileState extends State<TickTile> {
  late bool isTicked;

  @override
  void initState() {
    isTicked = widget.isTicked;
    super.initState();
  }

  @override
  void didUpdateWidget(covariant TickTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The list is rebuilt from shared state: follow it.
    if (oldWidget.isTicked != widget.isTicked) isTicked = widget.isTicked;
  }

  void _toggle() {
    widget.onTap?.call(!isTicked);
    setState(() => isTicked = !isTicked);
  }

  @override
  Widget build(BuildContext context) {
    final opens = widget.onOpen != null;

    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 8.0),
        child: ListTile(
          onTap: widget.onOpen ?? _toggle,
          visualDensity: VisualDensity.compact,
          // With onOpen the circle gets its own bigger tap area. The padding
          // moves into that area, so the circle and the text stay in place.
          contentPadding: EdgeInsets.only(left: opens ? 0.0 : 8.0, right: 4.0),
          horizontalTitleGap: opens ? 8.0 : null,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
          leading: opens
              ? Semantics(
                  button: true,
                  checked: isTicked,
                  child: InkResponse(
                    key: const ValueKey('tick_tile_circle'),
                    onTap: _toggle,
                    radius: 22.0,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: _circle(context),
                    ),
                  ),
                )
              : _circle(context),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    decoration: isTicked ? TextDecoration.lineThrough : null,
                    color: isTicked
                        ? AppColors.of(context).text.withValues(alpha: 0.5)
                        : null,
                  ),
                ),
              ),
            ],
          ),
          subtitle: widget.description != null
              ? Text(
                  widget.description!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 12.0,
                    color: isTicked
                        ? AppColors.of(context).text.withValues(alpha: 0.5)
                        : null,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _circle(BuildContext context) => !isTicked
      ? Padding(
          padding: const EdgeInsets.only(top: 2.0, left: 0.8),
          child: Container(
            width: 20.5,
            height: 20.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.secondary,
                width: 2.0,
              ),
            ),
          ),
        )
      : Icon(
          Icons.check_circle_outline_rounded,
          size: 22.0,
          color: Theme.of(context).colorScheme.secondary,
        );
}
