import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:ctrader_example_app/logger.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:webview_flutter/webview_flutter.dart';

class LoginWebView extends StatefulWidget {
  const LoginWebView({super.key});

  static const String ROUTE_NAME = '/login/webview';

  @override
  State<LoginWebView> createState() => _LoginWebViewState();
}

class _LoginWebViewState extends State<LoginWebView> {
  late WebViewController _controller;
  late Future<String> _base64ImageFuture;
  bool _isImageChanged = false; // متغير لتتبع حالة تغيير الصورة
  bool _isLoading = true; // متغير لتتبع حالة التحميل
  bool _hasError = false; // متغير لتتبع وجود خطأ

  // دالة لتحميل الصورة من assets وتحويلها إلى base64
  Future<String> _loadAssetImage() async {
    final ByteData bytes =
        await rootBundle.load('assets/png/logo.png'); // تأكد من مسار الصورة
    final Uint8List list = bytes.buffer.asUint8List();
    return base64Encode(list);
  }

  @override
  void initState() {
    super.initState();

    // تحميل الصورة كـ base64
    _base64ImageFuture = _loadAssetImage();

    final AppState appState = GetIt.I<AppState>();

    final Map<String, String> params = <String, String>{
      'product': 'mobile',
      'client_id': appState.clientID,
      'redirect_uri': 'https://login.confirm',
      'scope': 'trading',
    };
    final Uri url = Uri.https(
        appState.loginURL, '/my/settings/openapi/grantingaccess/', params);
    // log(url.toString());
    // log(url.data.toString());

    _controller = WebViewController()
      ..setUserAgent(
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36')
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            // إخفاء الويب فيو عند بدء التحميل
            setState(() {
              _isImageChanged = false;
              _isLoading = true;
              _hasError = false;
            });
          },
          onPageFinished: (String url) async {
            try {
              // حقن JavaScript لتغيير الصورة والنصوص بعد تحميل الصفحة
              await _changeImage();
              await _changePlaceholderText();
              await _replaceTextInElements();
              await _changeNewImage();
              await _filterNonIQFXAccounts(); // Add this line
              // إظهار الويب فيو بعد التغييرات
              setState(() {
                _isImageChanged = true;
                _isLoading = false;
              });
            } catch (e) {
              // في حالة حدوث خطأ
              setState(() {
                _hasError = true;
                _isLoading = false;
              });
            }
          },
          onWebResourceError: (WebResourceError error) {
            Logger.error(
                'onWebResourceError: ${error.errorCode}:${error.description}');
            setState(() {
              _hasError = true;
              _isLoading = false;
            });
          },
          onNavigationRequest: (NavigationRequest request) {
            final Uri url = Uri.parse(request.url);
            Logger.debug(() => url.toString());
            if (url.host == 'login.confirm') {
              final String? code = url.queryParameters['code'];
              Timer.run(() => Navigator.pop(context, code));
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..addJavaScriptChannel('Native',
          onMessageReceived: (JavaScriptMessage msg) {})
      ..loadRequest(url);
  }

  // دالة لتغيير الصورة باستخدام JavaScript
  Future<void> _changeImage() async {
    try {
      final String base64Image = await _base64ImageFuture;
      final String jsCode = '''
        var imgElement = document.querySelector('.auth-form-branding img');
        if (imgElement) {
          imgElement.src = 'data:image/png;base64,$base64Image';
          imgElement.style.width = '100px';
          imgElement.style.height = '100px';
        }
      ''';

      await _controller.runJavaScript(jsCode);
    } catch (e) {
      // في حالة حدوث خطأ
      throw Exception('Failed to change image: $e');
    }
  }

  Future<void> _changeNewImage() async {
    try {
      final String base64NewImage =
          await _base64ImageFuture; // انتظار تحميل الصورة الجديدة كـ base64
      final String jsCode = '''
        var newImgElement = document.querySelector('.app-info__img');
        if (newImgElement) {
          newImgElement.src = 'data:image/png;base64,$base64NewImage';
        }
      ''';

      await _controller.runJavaScript(jsCode);
    } catch (e) {
      // في حالة حدوث خطأ
      throw Exception('Failed to change new image: $e');
    }
  }

  // دالة لتغيير النص في placeholder
  Future<void> _changePlaceholderText() async {
    try {
      final String jsCode = '''
        var inputElement = document.querySelector('.auth-form-input');
        if (inputElement) {
          inputElement.placeholder = 'Email or MT5 ID';
        }
      ''';

      await _controller.runJavaScript(jsCode);
    } catch (e) {
      // في حالة حدوث خطأ
      throw Exception('Failed to change placeholder text: $e');
    }
  }

  // دالة لتغيير النصوص في العناصر المحددة
  Future<void> _replaceTextInElements() async {
    try {
      final String jsCode = '''
        // تغيير النص في <p class="apps-auth-warning">
        var warningElement = document.querySelector('.apps-auth-warning');
        if (warningElement) {
          warningElement.innerHTML = warningElement.innerHTML.replace(/cTrader/g, 'MT5');
        }

        // تغيير النص في <div class="app-info__name">
        var appNameElement = document.querySelector('.app-info__name');
        if (appNameElement) {
          appNameElement.innerHTML = 'MT5 Trader';
        }
      ''';

      await _controller.runJavaScript(jsCode);
    } catch (e) {
      // في حالة حدوث خطأ
      throw Exception('Failed to replace text: $e');
    }
  }

  // دالة لإعادة التحميل
  void _reload() {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    _controller.reload();
  }

  // Add this method inside _LoginWebViewState class
  Future<void> _filterNonIQFXAccounts() async {
    try {
      final String jsCode = '''
        function filterAccounts() {
          const accountItems = document.querySelectorAll('.checkbox-list__list-item');
          accountItems.forEach(item => {
            const accountText = item.querySelector('.checkbox-list__list-item-account');
            if (accountText && !accountText.textContent.toLowerCase().includes('iqfx')) {
              item.style.display = 'none';
              const checkbox = item.querySelector('input[type="checkbox"]');
              if (checkbox) {
                checkbox.checked = false;
              }
            }
          });

          // Check if any accounts are visible
          const visibleAccounts = document.querySelectorAll('.checkbox-list__list-item:not([style*="display: none"])');
          if (visibleAccounts.length === 0) {
            // If no IQFX accounts found, show message
            const listContainer = document.querySelector('.checkbox-list__list');
            if (listContainer) {
              const message = document.createElement('li');
              message.className = 'checkbox-list__list-item';
              message.innerHTML = '<div class="alert alert-warning">Only IQFX accounts are supported in this application.</div>';
              listContainer.appendChild(message);
            }
          }
        }
        
        // Run initially and set up a mutation observer to handle dynamically loaded content
        filterAccounts();
        const observer = new MutationObserver(filterAccounts);
        observer.observe(document.body, { childList: true, subtree: true });
      ''';

      await _controller.runJavaScript(jsCode);
    } catch (e) {
      throw Exception('Failed to filter accounts: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // الويب فيو
            Visibility(
              visible: _isImageChanged && !_isLoading && !_hasError,
              child: WebViewWidget(controller: _controller),
            ),

            // شريط التحميل
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(),
              ),

            // زر إعادة التحميل في حالة الخطأ
            if (_hasError)
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Failed to load. Please try again.'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _reload,
                      child: const Text('Reload'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
