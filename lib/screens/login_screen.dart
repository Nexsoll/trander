import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/services/login_manager.dart';
import 'package:ctrader_example_app/screens/home/home.dart';
import 'package:ctrader_example_app/screens/login_webview.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/block_login_ui.dart';
import 'package:ctrader_example_app/widgets/buttons/button_primary.dart';
import 'package:ctrader_example_app/widgets/side_menu.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  static const String ROUTE_NAME = '/login';

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isBlocked = false;
  String _blockUiLabel = 'Wait please';
  final LoginManager _loginManager = LoginManager();

  @override
  void initState() {
    super.initState();

    // Only set up stream listener in initState
    _loginManager.loginStateStream.listen((state) {
      setState(() {
        _isBlocked = state.isBlocked;
        _blockUiLabel = state.blockUiLabel;

        if (state.isCompleted) {
          Navigator.pushReplacementNamed(context, Home.ROUTE_NAME);
        }
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Move auto-login check to didChangeDependencies
    if (!GetIt.I<UserState>().isLogining &&
        GetIt.I<UserState>().atJSONString != null) {
      _autoLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return Scaffold(
      drawer: const SideMenu(),
      backgroundColor: THEME_LOGIN.background,
      body: Stack(
        children: <Widget>[
          Container(
            height: MediaQuery.of(context).size.height,
            child: Image.asset(
              'assets/png/background.gif',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(l10n.loginSignInLable,
                        style: THEME_LOGIN.texts.headingStrong,
                        textAlign: TextAlign.center),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: ButtonPrimary(
                        label: l10n.loginSignInButton,
                        onTap: _onClickLoginButton),
                  ),
                  const SizedBox(height: 26),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          if (_isBlocked)
            Positioned.fill(child: BlockLoginUI(label: _blockUiLabel)),
        ],
      ),
    );
  }

  // Auto-login method
  Future<void> _autoLogin() async {
    await _loginManager.autoLogin(context);
  }

  // Manual login button click handler
  Future<void> _onClickLoginButton() async {
    // Get auth code from web view
    final String? authCode =
        await Navigator.pushNamed(context, LoginWebView.ROUTE_NAME) as String?;

    // If auth code is received, perform login
    if (authCode != null && authCode.isNotEmpty) {
      await _loginManager.performLogin(context, authCode: authCode);
    }
  }
}
