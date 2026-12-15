import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/status_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/models/settings.dart';
import 'package:folio_mobile_ui/common/tinta_confirm.dart';
import 'status_bar.i18n.dart';

class StatusBar extends StatefulWidget {
  const StatusBar({super.key});

  @override
  StatusBarState createState() => StatusBarState();
}

class StatusBarState extends State<StatusBar> {
  late StatusProvider statusProvider;

  @override
  Widget build(BuildContext context) {
    statusProvider = Provider.of<StatusProvider>(context);
    final colorScheme = Theme.of(context).colorScheme;

    final String? userId = Provider.of<UserProvider>(context).id;
    Status? currentStatus = statusProvider.getStatus();
    // KRÉTA rejected this account's login: say so (unless offline), instead
    // of silently showing empty or stale data.
    if (currentStatus != Status.network &&
        userId != null &&
        statusProvider.expiredUserId == userId) {
      currentStatus = Status.sessionExpired;
    }
    final bool visible = currentStatus != null;

    Color barColor;
    Color textColor;
    Color progressColor;

    switch (currentStatus) {
      case Status.maintenance:
      case Status.apiError:
      case Status.sessionExpired:
        barColor = colorScheme.errorContainer;
        textColor = colorScheme.onErrorContainer;
        progressColor = colorScheme.error;
        break;
      case Status.network:
        barColor = colorScheme.surfaceContainerHigh;
        textColor = colorScheme.onSurface.withValues(alpha: 0.7);
        progressColor = colorScheme.outline;
        break;
      case Status.syncing:
      default:
        barColor = colorScheme.surfaceContainerHigh;
        textColor = colorScheme.onSurface.withValues(alpha: 0.7);
        progressColor = colorScheme.secondary;
        break;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      height: visible ? 40.0 : 0.0,
      margin: const EdgeInsets.fromLTRB(20.0, 0, 20.0, 4.0),
      child: visible
          ? GestureDetector(
              onTap: currentStatus == Status.sessionExpired
                  ? () => _askToLogInAgain(context)
                  : (currentStatus == Status.apiError ||
                          currentStatus == Status.maintenance)
                      ? () => _explainKretaError(context, currentStatus!)
                      : null,
              child: Container(
              decoration: BoxDecoration(
                color: barColor,
                borderRadius: BorderRadius.circular(36.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  // Progress fill
                  if (currentStatus == Status.syncing)
                    LayoutBuilder(
                      builder: (context, constraints) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        width: constraints.maxWidth * statusProvider.progress,
                        decoration: BoxDecoration(
                          color: progressColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(36.0),
                        ),
                      ),
                    ),

                  // Status text + icon
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (currentStatus == Status.syncing) ...[
                          RepaintBoundary(
                            child: SizedBox(
                              width: 12.0,
                              height: 12.0,
                              child: CircularProgressIndicator.adaptive(
                                strokeWidth: 1.5,
                                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8.0),
                        ] else if (currentStatus == Status.maintenance ||
                            currentStatus == Status.apiError) ...[
                          Icon(Icons.warning_rounded,
                              size: 14.0, color: textColor),
                          const SizedBox(width: 6.0),
                        ] else if (currentStatus == Status.sessionExpired) ...[
                          Icon(Icons.lock_clock_rounded,
                              size: 14.0, color: textColor),
                          const SizedBox(width: 6.0),
                        ] else if (currentStatus == Status.network) ...[
                          Icon(Icons.wifi_off_rounded,
                              size: 14.0, color: textColor),
                          const SizedBox(width: 6.0),
                        ],
                        Text(
                          _statusString(currentStatus),
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.0,
                          ),
                        ),
                        if (currentStatus == Status.syncing) ...[
                          const SizedBox(width: 8.0),
                          Text(
                            '${(statusProvider.progress * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: textColor.withValues(alpha: 0.6),
                              fontWeight: FontWeight.w500,
                              fontSize: 12.0,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ))
          : null,
    );
  }

  /// Opens the login screen. With "keep my data" on (default) the account
  /// stays and the new login takes over its id; otherwise it is removed
  /// first, as on the profile screen.
  /// KRÉTA errors are on KRÉTA's side; say so, and that it passes.
  Future<void> _explainKretaError(BuildContext context, Status status) async {
    final title = (status == Status.maintenance
            ? "KRETA Maintenance title"
            : "KRETA API error title")
        .i18n;
    final body = (status == Status.maintenance
            ? "KRETA Maintenance body"
            : "KRETA API error body")
        .i18n;
    await showTintaConfirm(
      context,
      title: title,
      message: body,
      confirmLabel: "OK",
      fallback: (dialogContext) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  Future<void> _askToLogInAgain(BuildContext context) async {
    final ok = await showTintaConfirm(
      context,
      title: "Session expired title".i18n,
      message: "Session expired body".i18n,
      confirmLabel: "Log in".i18n,
      cancelLabel: "Cancel".i18n,
      fallback: (dialogContext) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        title: Text("Session expired title".i18n),
        content: Text("Session expired body".i18n),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text("Cancel".i18n),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text("Log in".i18n),
          ),
        ],
      ),
    );
    if (!ok || !context.mounted) return;
    // Keep the account: the new login replaces its tokens (same id).
    if (Provider.of<SettingsProvider>(context, listen: false)
        .keepDataOnRelogin) {
      Navigator.of(context).pushNamed("login_back");
      return;
    }
    final user = Provider.of<UserProvider>(context, listen: false);
    final String? userId = user.id;
    if (userId == null) return;
    user.removeUser(userId);
    await Provider.of<DatabaseProvider>(context, listen: false)
        .store
        .removeUser(userId);
    if (!context.mounted) return;
    if (user.getUsers().isNotEmpty) {
      Navigator.of(context).pushNamed("login_back");
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil("login", (_) => false);
    }
  }

  String _statusString(Status? status) {
    switch (status) {
      case Status.syncing:
        return "Syncing data".i18n;
      case Status.maintenance:
        return "KRETA Maintenance".i18n;
      case Status.apiError:
        return "KRETA API error".i18n;
      case Status.network:
        return "No connection".i18n;
      case Status.sessionExpired:
        return "Session expired".i18n;
      default:
        return "";
    }
  }

}
