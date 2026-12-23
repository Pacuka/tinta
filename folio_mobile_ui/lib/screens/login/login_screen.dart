/*
    Folio, the unofficial client for e-Kréta
    Copyright (C) 2025  Folio team

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as
    published by the Free Software Foundation, either version 3 of the
    License, or (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.
*/

import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';
import 'package:folio_mobile_ui/screens/onboarding/live_tour.dart';
import 'package:folio_mobile_ui/screens/onboarding/onboarding_screen.i18n.dart';
import 'package:folio/helpers/fake_kreta.dart';
import 'dart:async';
import 'dart:math' show min;
import 'dart:io' show Platform;
import 'package:folio_mobile_ui/common/widgets/app_logo.dart';
import 'package:folio/api/login.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/models/user.dart';
import 'package:folio_mobile_ui/common/custom_snack_bar.dart';
import 'package:folio_mobile_ui/common/system_chrome.dart';
import 'package:folio_mobile_ui/screens/settings/privacy_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_screen.i18n.dart';
import 'package:folio_mobile_ui/screens/login/kreten_login.dart';
import 'package:provider/provider.dart';

class _LoginSheetResult {
  final String code;
  final String codeVerifier;
  final String? idpApplication;
  final String? idpRememberBrowser;
  _LoginSheetResult(
      {required this.code,
      required this.codeVerifier,
      this.idpApplication,
      this.idpRememberBrowser});
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.back = false});

  final bool back;

  @override
  LoginScreenState createState() => LoginScreenState();
}

class LoginScreenState extends State<LoginScreen> {
  LoginState _loginState = LoginState.normal;
  bool showBack = false;
  int _demoTapCount = 0;

  @override
  void initState() {
    super.initState();
    showBack = widget.back;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness:
          brightness == Brightness.light ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Theme.of(context).scaffoldBackgroundColor,
      systemNavigationBarIconBrightness:
          brightness == Brightness.light ? Brightness.dark : Brightness.light,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final topPadding = Platform.isAndroid ? 20.0 : 0.0;
    final size = MediaQuery.of(context).size;

    final circle = min(size.width, 640.0);

    return Scaffold(
      backgroundColor: cs.surface,
      body: Stack(
        children: [
          // Subtle background accent
          Positioned(
            top: -circle * 0.4,
            right: -circle * 0.3,
            child: Container(
              width: circle * 1.2,
              height: circle * 1.2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cs.primary.withValues(alpha: 0.06),
              ),
            ),
          ),
          // Tablet: the background spans the screen, the content does not.
          PhoneColumn(
              maxWidth: 560,
              color: Colors.transparent,
              child: SafeArea(
                child: Column(
                  children: [
                    if (showBack)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(left: 8.0, top: topPadding),
                          child: BackButton(color: cs.onSurface),
                        ),
                      )
                    else
                      SizedBox(height: topPadding + 8.0),

                    // Center content
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Spacer(),

                          // App icon
                          GestureDetector(
                            onTap: () {
                              setState(() => _demoTapCount++);
                              if (_demoTapCount >= 10) {
                                _demoTapCount = 0;
                                final userProvider = Provider.of<UserProvider>(
                                    context,
                                    listen: false);
                                final demoUser = User.demo();
                                userProvider.addUser(demoUser);
                                userProvider.setUser(demoUser.id);
                                setSystemChrome(context);
                                _openNavigation(context);
                              }
                            },
                            child: Container(
                              width: 108.0,
                              height: 108.0,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28.0),
                                boxShadow: [
                                  BoxShadow(
                                    color: cs.primary.withValues(alpha: 0.22),
                                    blurRadius: 40.0,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: AppLogo(size: 108.0),
                            ),
                          ),

                          const SizedBox(height: 20.0),

                          Text(
                            'Tinta',
                            style: tt.headlineLarge!.copyWith(
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                              letterSpacing: -0.5,
                              fontSize: 36.0,
                            ),
                          ),

                          const SizedBox(height: 6.0),

                          Text(
                            'login_w_kreten'.i18n,
                            style: tt.bodyMedium!.copyWith(
                              color: cs.onSurface.withValues(alpha: 0.5),
                              fontWeight: FontWeight.w400,
                            ),
                            textAlign: TextAlign.center,
                          ),

                          const Spacer(),

                          // Feature highlights
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 28.0),
                            child: Column(
                              children: [
                                _FeatureRow(
                                  icon: Icons.calendar_today_rounded,
                                  label: 'welcome_title_1'.i18n,
                                ),
                                const SizedBox(height: 10.0),
                                _FeatureRow(
                                  icon: Icons.bar_chart_rounded,
                                  label: 'welcome_title_2'.i18n,
                                ),
                                const SizedBox(height: 10.0),
                                _FeatureRow(
                                  icon: Icons.flag_rounded,
                                  label: 'welcome_title_3'.i18n,
                                ),
                                const SizedBox(height: 10.0),
                                _FeatureRow(
                                  icon: Icons.family_restroom_rounded,
                                  label: 'welcome_parents'.i18n,
                                ),
                              ],
                            ),
                          ),

                          const Spacer(),

                          if (_loginState == LoginState.failed)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                  28.0, 0, 28.0, 12.0),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14.0, vertical: 10.0),
                                decoration: BoxDecoration(
                                  color: cs.errorContainer,
                                  borderRadius: BorderRadius.circular(12.0),
                                ),
                                child: Text(
                                  "error".i18n,
                                  style: tt.bodySmall!.copyWith(
                                    color: cs.onErrorContainer,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Bottom actions
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24.0, 0, 24.0, 12.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 54.0,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18.0),
                                ),
                                elevation: 0,
                              ),
                              onPressed: _loginState == LoginState.inProgress
                                  ? null
                                  : _openLoginSheet,
                              child: _loginState == LoginState.inProgress
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator.adaptive(
                                          strokeWidth: 2.5,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.white)),
                                    )
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'login_w_kreta_acc'.i18n,
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontSize: 16.0,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 6.0),
                          // Live tour on the demo account, no login needed (1.9)
                          SizedBox(
                            width: double.infinity,
                            height: 48.0,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor:
                                    cs.onSurface.withValues(alpha: 0.75),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18.0),
                                ),
                              ),
                              onPressed: _loginState == LoginState.inProgress
                                  ? null
                                  : _startDemoTour,
                              child: Text(
                                'tour_try'.obI18n,
                                style: const TextStyle(
                                    fontSize: 15.0,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8.0),
                          // Test builds: switch to the fake KRÉTA server
                          if (FakeKreta.available)
                            SwitchListTile.adaptive(
                              dense: true,
                              title: const Text('Kamu KRÉTA (fejlesztői)'),
                              subtitle:
                                  const Text('adb reverse tcp:8765 tcp:8765'),
                              value: FakeKreta.enabled,
                              onChanged: (v) async {
                                await FakeKreta.setEnabled(v);
                                if (mounted) setState(() {});
                              },
                            ),
                          GestureDetector(
                            onTap: () => PrivacyView.show(context),
                            child: Text(
                              'privacy'.i18n,
                              style: tt.bodySmall!.copyWith(
                                color: cs.onSurface.withValues(alpha: 0.38),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8.0),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  /// "Nézd meg bejelentkezés nélkül": the demo account with the live tour
  /// on top; the tour's last button comes back here.
  void _startDemoTour() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final demoUser = User.demo();
    userProvider.addUser(demoUser);
    userProvider.setUser(demoUser.id);
    LiveTour.start(demo: true);
    setSystemChrome(context);
    _openNavigation(context);
  }

  /// Login on the official KRÉTA page (idp.e-kreta.hu) shown in-app, so
  /// the password is visibly typed into KRÉTA itself, not into Tinta.
  Future<void> _openLoginSheet() async {
    final result = await Navigator.of(context).push<_LoginSheetResult>(
      MaterialPageRoute(
        builder: (pageContext) => _OfficialLoginPage(
          onDemoMode: () {
            Navigator.of(pageContext).pop();
            final userProvider =
                Provider.of<UserProvider>(context, listen: false);
            final demoUser = User.demo();
            userProvider.addUser(demoUser);
            userProvider.setUser(demoUser.id);
            setSystemChrome(context);
            _openNavigation(context);
          },
        ),
      ),
    );
    if (result != null && mounted) _processLogin(result);
  }

  void _processLogin(_LoginSheetResult result) {
    setState(() => _loginState = LoginState.inProgress);
    newLoginAPI(
      code: result.code,
      codeVerifier: result.codeVerifier,
      idpApplication: result.idpApplication,
      idpRememberBrowser: result.idpRememberBrowser,
      context: context,
      onLogin: (user) {
        ScaffoldMessenger.of(context).showSnackBar(CustomSnackBar(
          context: context,
          brightness: Brightness.light,
          content: Text("welcome".i18n.fill([user.name]),
              overflow: TextOverflow.ellipsis),
        ));
      },
      onSuccess: () {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        setSystemChrome(context);
        _openNavigation(context);
      },
    ).then((res) {
      if (mounted) {
        setState(() => _loginState = res ?? LoginState.failed);
      }
    });
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 36.0,
          height: 36.0,
          decoration: BoxDecoration(
            color: cs.primaryContainer.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(10.0),
          ),
          child: Icon(icon, size: 18.0, color: cs.onPrimaryContainer),
        ),
        const SizedBox(width: 12.0),
        Expanded(
          child: Text(
            label,
            style: tt.bodyMedium!.copyWith(
              fontWeight: FontWeight.w500,
              color: cs.onSurface.withValues(alpha: 0.75),
            ),
          ),
        ),
      ],
    );
  }
}

class _OfficialLoginPage extends StatefulWidget {
  const _OfficialLoginPage({this.onDemoMode});

  final VoidCallback? onDemoMode;

  @override
  State<_OfficialLoginPage> createState() => _OfficialLoginPageState();
}

class _OfficialLoginPageState extends State<_OfficialLoginPage> {
  String _host = 'idp.e-kreta.hu';
  bool _secure = true;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bejelentkezés a KRÉTA oldalán',
              style: TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface),
            ),
            const SizedBox(height: 2.0),
            // Like a browser address bar: shows who receives the password.
            Row(
              children: [
                Icon(
                  _secure ? Icons.lock_rounded : Icons.lock_open_rounded,
                  size: 13.0,
                  color: _secure ? Colors.green.shade600 : cs.error,
                ),
                const SizedBox(width: 4.0),
                Text(
                  _host,
                  style: TextStyle(
                      fontSize: 13.0,
                      color: cs.onSurface.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ],
        ),
      ),
      body: KretenLoginWidget(
        onDemoMode: widget.onDemoMode,
        onUrlChanged: (url) {
          final uri = Uri.tryParse(url);
          if (uri == null || !mounted) return;
          setState(() {
            _host = uri.host;
            _secure = uri.scheme == 'https';
          });
        },
        onLogin: (code, verifier, app, rem) {
          if (!mounted) return;
          Navigator.of(context).pop(_LoginSheetResult(
            code: code,
            codeVerifier: verifier,
            idpApplication: app,
            idpRememberBrowser: rem,
          ));
        },
      ),
    );
  }
}

/// Opens the main screen and drops every route below it, so adding an account
/// from the profile doesn't stack a second NavigationScreen on the old one.
void _openNavigation(BuildContext context) => Navigator.of(context)
    .pushNamedAndRemoveUntil('login_to_navigation', (_) => false);
