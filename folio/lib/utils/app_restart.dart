import 'package:flutter/widgets.dart';

/// Rebuilds the whole app from scratch without killing the process: after a
/// backup restore the settings/users are read again from the database and
/// every provider is created anew.
class AppRestart extends StatefulWidget {
  const AppRestart({super.key, required this.reload, required this.builder});

  /// Re-reads whatever [builder] needs (settings, users) before the rebuild.
  final Future<void> Function() reload;
  final WidgetBuilder builder;

  /// Restarts the app around [context]. No-op outside an [AppRestart].
  static Future<void> restart(BuildContext context) async =>
      restarter(context)();

  /// The restart callback, looked up now: use it when [context] may be gone
  /// by the time of the restart (e.g. after popping its route).
  static Future<void> Function() restarter(BuildContext context) {
    final state = context.findAncestorStateOfType<_AppRestartState>();
    return () async => state?._restart();
  }

  @override
  State<AppRestart> createState() => _AppRestartState();
}

class _AppRestartState extends State<AppRestart> {
  Key _key = UniqueKey();

  Future<void> _restart() async {
    await widget.reload();
    if (mounted) setState(() => _key = UniqueKey());
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: Builder(builder: widget.builder));
}
