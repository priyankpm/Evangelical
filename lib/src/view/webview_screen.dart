import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../provider.dart';
import '../styles/utils/app_styles.dart';
import '../styles/utils/common_constants.dart';
import '../widgets/common_widgets/back_button.dart';

/// A reusable webview screen that displays web content
/// Accepts title and webUrl as arguments
class WebViewScreen extends ConsumerStatefulWidget {
  const WebViewScreen({super.key});

  @override
  ConsumerState<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends ConsumerState<WebViewScreen> {
  WebViewController? _controller;
  bool _isLoading = true;
  String _title = '';
  String _webUrl = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Get arguments passed from route - can only access context here
    if (_controller == null) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      _webUrl = args?['webUrl'] as String? ?? '';
      _title = args?['title'] as String? ?? '';

      // Initialize webview controller with the provided URL
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (String url) {
              if (mounted) {
                setState(() {
                  _isLoading = true;
                });
              }
            },
            onPageFinished: (String url) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
              }
            },
            onWebResourceError: (WebResourceError error) {
              // Handle error if needed
              debugPrint('WebView error: ${error.description}');
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
              }
            },
          ),
        )
        ..loadRequest(Uri.parse(_webUrl));
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = ref.read(resourceProvider);

    // Show loading if controller not initialized yet
    if (_controller == null) {
      return Scaffold(
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(72),
          child: Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(appbarBg),
                fit: BoxFit.fill,
              ),
            ),
            child: AppBar(
              toolbarHeight: 72,
              surfaceTintColor: Colors.transparent,
              backgroundColor: Colors.transparent,
              elevation: 0,
              systemOverlayStyle: systemUiOverlayStyle,
              scrolledUnderElevation: 0,
              centerTitle: true,
              leading: commonBackButton(context),
              title: AppTextStyle().appbarText(
                _title.isEmpty ? 'Loading...' : _title,context
              ),
            ),
          ),
        ),
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(res.themes.lightOrange),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(72),
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(appbarBg),
              fit: BoxFit.fill,
            ),
          ),
          child: AppBar(
            toolbarHeight: 72,
            surfaceTintColor: Colors.transparent,
            backgroundColor: Colors.transparent,
            elevation: 0,
            systemOverlayStyle: systemUiOverlayStyle,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: commonBackButton(context),
            title: AppTextStyle().appbarText(_title,context),
          ),
        ),
      ),
      body: Stack(
        children: [
          // WebView content
          WebViewWidget(controller: _controller!),
          // Loading indicator overlay
          if (_isLoading)
            Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  res.themes.lightOrange,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
