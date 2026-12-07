import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../shared/widgets/kit.dart';

/// RN ContactUs used a WebView of fixpapa.com/contact-us; reused for terms / privacy.
class WebPageScreen extends StatefulWidget {
  const WebPageScreen({super.key, required this.url, required this.title});
  final String url, title;
  @override
  State<WebPageScreen> createState() => _WebPageScreenState();
}

class _WebPageScreenState extends State<WebPageScreen> {
  late final WebViewController c;
  int progress = 0;
  @override
  void initState() {
    super.initState();
    c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(onProgress: (p) => mounted ? setState(() => progress = p) : null))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        title: widget.title,
        body: Stack(children: [
          WebViewWidget(controller: c),
          if (progress < 100) LinearProgressIndicator(value: progress / 100, minHeight: 2, backgroundColor: Colors.transparent),
        ]),
      );
}
