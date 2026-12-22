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

// ignore_for_file: use_build_context_synchronously

import 'package:folio/models/kreta_auth_app.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// idp.e-kreta.hu cookies (idp.application, idp.rememberbrowser) after login.
Future<Map<String, String>> _readIdpCookies() async {
  final map = <String, String>{};
  try {
    String? cookieStr;
    if (Platform.isAndroid) {
      cookieStr = await const MethodChannel(
        'app.zan1456.folio/android_live_activity',
      ).invokeMethod<String>('getCookies', {'url': 'https://idp.e-kreta.hu'});
    } else if (Platform.isIOS) {
      cookieStr = await const MethodChannel(
        'app.zan1456.folio/liveactivity',
      ).invokeMethod<String>('getCookies', {'url': 'https://idp.e-kreta.hu'});
    }
    for (final part in (cookieStr ?? '').split(';')) {
      final idx = part.indexOf('=');
      if (idx < 0) continue;
      map[part.substring(0, idx).trim()] = part.substring(idx + 1).trim();
    }
  } catch (_) {}
  return map;
}

class KretenLoginWidget extends StatefulWidget {
  const KretenLoginWidget({
    super.key,
    required this.onLogin,
    this.onDemoMode,
    this.onUrlChanged,
    this.authApp = KretaAuthApp.student,
  });

  /// Student or parent (guardian) login.
  final KretaAuthApp authApp;

  // final String selectedSchool;
  final void Function(
    String code,
    String codeVerifier,
    String? idpApplication,
    String? idpRememberBrowser,
  ) onLogin;
  final VoidCallback? onDemoMode;

  /// Current page URL, so the parent can show where the user types.
  final ValueChanged<String>? onUrlChanged;

  @override
  State<KretenLoginWidget> createState() => _KretenLoginWidgetState();
}

class _KretenLoginWidgetState extends State<KretenLoginWidget>
    with TickerProviderStateMixin {
  late final WebViewController controller;
  late AnimationController _animationController;
  var loadingPercentage = 0;
  var currentUrl = '';
  bool _initialPageLoaded = false;
  bool _hasFadedIn = false;
  bool _hasError = false;
  bool _hasTimedOut = false;
  Timer? _timeoutTimer;
  int _autoRetryCount = 0;
  static const int _maxAutoRetries = 3;
  bool _hasLoadedOnce = false;
  bool _loginDone = false;

  /// Fresh PKCE pair + state for this login page.
  late final KretaLoginAttempt _attempt = KretaLoginAttempt(widget.authApp);

  String get _loginUrl => _attempt.authorizeUrl;

  Uri get _redirectUri => Uri.parse(widget.authApp.redirectUri);

  bool _isRedirectUri(Uri uri) {
    return uri.scheme == _redirectUri.scheme &&
        uri.host == _redirectUri.host &&
        uri.path == _redirectUri.path;
  }

  bool _shouldIgnoreError(WebResourceError error) {
    if (error.isForMainFrame == false) {
      return true;
    }

    final String description = error.description.toLowerCase();
    return error.errorCode == -999 ||
        description.contains('cancelled') ||
        description.contains('canceled') ||
        description.contains('frame load interrupted');
  }

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this, // Use the TickerProviderStateMixin
      duration: const Duration(milliseconds: 350),
    );

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (n) async {
            final Uri? uri = Uri.tryParse(n.url);
            if (uri != null && _isRedirectUri(uri)) {
              final String? code = uri.queryParameters['code'];
              if (code != null &&
                  code.isNotEmpty &&
                  _attempt.isOwnRedirect(uri) &&
                  !_loginDone) {
                _loginDone = true;
                _timeoutTimer?.cancel();
                final cookies = await _readIdpCookies();
                widget.onLogin(
                  code,
                  _attempt.codeVerifier,
                  cookies['idp.application'],
                  cookies['idp.rememberbrowser'],
                );
                return NavigationDecision.prevent;
              }
            }

            return NavigationDecision.navigate;
          },
          onPageStarted: (url) async {
            if (!mounted) return;

            widget.onUrlChanged?.call(url);
            setState(() {
              currentUrl = url;
              _hasError = false;

              _hasTimedOut = false;

              if (!_initialPageLoaded) {
                loadingPercentage = 0;
              }
            });
          },
          onProgress: (progress) {
            if (!mounted) return;

            setState(() {
              loadingPercentage = progress;
            });
          },
          onPageFinished: (url) {
            _timeoutTimer?.cancel();

            if (!mounted) return;

            _autoRetryCount = 0;
            _hasLoadedOnce = true;
            setState(() {
              currentUrl = url;
              _initialPageLoaded = true;
              _hasError = false;
              _hasTimedOut = false;
              loadingPercentage = 100;
            });
          },
          onWebResourceError: (error) {
            if (_shouldIgnoreError(error)) {
              return;
            }

            _timeoutTimer?.cancel();

            if (!mounted) return;

            // Auto-retry on first errors before showing the error UI,
            // to handle transient network issues on initial load.
            if (!_hasLoadedOnce && _autoRetryCount < _maxAutoRetries) {
              _autoRetryCount++;
              Future.delayed(Duration(seconds: _autoRetryCount), () {
                if (mounted) _retryLoad();
              });
              return;
            }

            // Show the error screen (retry / demo / back). Never enter demo
            // mode on its own: a slow school Wi-Fi would silently log the
            // user into fake data.
            setState(() {
              _hasError = true;
            });
          },
        ),
      )
      ..loadRequest(
        Uri.parse(_loginUrl), // &institute_code=${widget.selectedSchool}
      );

    _startTimeoutTimer();
  }

  void _startTimeoutTimer() {
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(const Duration(seconds: 15), () {
      if (mounted && !_initialPageLoaded && !_hasError) {
        setState(() {
          _hasTimedOut = true;
        });
      }
    });
  }

  void _retryLoad() {
    setState(() {
      _hasError = false;
      _hasTimedOut = false;
      _initialPageLoaded = false;
      loadingPercentage = 0;
    });
    controller.loadRequest(Uri.parse(_loginUrl));
    _startTimeoutTimer();
  }

  void _retry() {
    setState(() {
      _hasError = false;
      _hasTimedOut = false;
      _initialPageLoaded = false;
      loadingPercentage = 0;
      _hasFadedIn = false;
    });
    _autoRetryCount = 0;
    _hasLoadedOnce = false;
    _animationController.reset();
    controller.loadRequest(Uri.parse(_loginUrl));
    _startTimeoutTimer();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    // Step 3: Dispose of the animation controller
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show error UI if there was a web resource error or a timeout
    if (_hasError || _hasTimedOut) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'A bejelentkezési oldal nem érhető el',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Az e-KRÉTA bejelentkezés csak magyarországi hálózatról érhető el. Kérjük, ellenőrizd az internetkapcsolatod.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Próbáld újra'),
              ),
              if (widget.onDemoMode != null) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: widget.onDemoMode,
                  child: const Text('Kipróbálom fiók nélkül'),
                ),
              ],
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Vissza'),
              ),
            ],
          ),
        ),
      );
    }

    // Trigger the fade-in animation only once when loading reaches 100%
    if (_initialPageLoaded && !_hasFadedIn) {
      _animationController.forward(); // Play the animation
      _hasFadedIn =
          true; // Set the flag to true, so the animation is not replayed
    }

    return Stack(
      children: [
        Positioned.fill(
          child: FadeTransition(
            opacity: Tween<double>(begin: 0, end: 1).animate(
              CurvedAnimation(
                parent: _animationController,
                curve: Curves.easeIn,
              ),
            ),
            child: WebViewWidget(controller: controller),
          ),
        ),
        if (!_initialPageLoaded)
          Positioned.fill(
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: Center(
                child: TweenAnimationBuilder(
                  tween: Tween<double>(
                    begin: 0,
                    end: loadingPercentage / 100.0,
                  ),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, double value, child) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator.adaptive(
                          value: value == 0 ? null : value,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}
