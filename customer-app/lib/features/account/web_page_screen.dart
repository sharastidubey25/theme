import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/tokens.dart';
import '../../shared/widgets/kit.dart';

/// Terms & conditions / Privacy policy: the live fixpapa.com page, reduced to its text in the app's own type.
/// Design: design-html/35-legal-page.html (generator: _generators/gen_legal_page.py — keep its CSS in sync with [_css]).
class WebPageScreen extends StatefulWidget {
  const WebPageScreen({super.key, required this.url, required this.title});
  final String url, title;
  @override
  State<WebPageScreen> createState() => _WebPageScreenState();
}

class _WebPageScreenState extends State<WebPageScreen> {
  late final WebViewController c;
  bool ready = false, failed = false;

  static const _css = '''
*{margin:0;padding:0;box-sizing:border-box}
body{background:#fff;font-family:Inter,Roboto,-apple-system,sans-serif;font-size:14px;line-height:22px;color:#475569;padding:20px 16px 40px;overflow-wrap:anywhere}
p{margin-bottom:12px}
h1,h2,h3,p.hd{font-family:Manrope,Inter,Roboto,sans-serif;font-size:16px;line-height:22px;font-weight:800;color:#0B1220;margin:24px 0 8px}
h4{font-size:14px;line-height:20px;font-weight:600;color:#0B1220;margin:16px 0 6px}
ul,ol{padding-left:20px;margin-bottom:12px}
li{margin-bottom:6px}
a{color:#FF6A00;font-weight:600;text-decoration:none}
table{display:block;overflow-x:auto;border-collapse:collapse;margin-bottom:12px}
td,th{border:1px solid #EEF0F4;padding:8px;text-align:left}
img{max-width:100%;height:auto}
''';

  /// Keeps only the policy text (`.entry-content` on the current site, `.pl-rich` on the new one). Bold-only paragraphs
  /// are the old pages' headings. If neither block exists the page is left as it is.
  static const _clean = '''
(function(){
  var box=document.querySelector('.entry-content, .pl-rich');
  if(!box||!box.textContent.trim())return;
  var text=box.innerHTML;
  document.head.innerHTML='<meta name="viewport" content="width=device-width, initial-scale=1">'
    +'<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;600&family=Manrope:wght@800&display=swap">'
    +'<style>'+`$_css`+'</style>';
  document.body.removeAttribute('class');
  document.body.removeAttribute('style');
  document.body.innerHTML=text;
  document.querySelectorAll('p').forEach(function(p){
    var s=p.querySelector('strong'),t=p.textContent.trim();
    if(s&&t&&s.textContent.trim()===t&&t.length<=90)p.className='hd';
  });
  window.scrollTo(0,0);
})();
''';

  @override
  void initState() {
    super.initState();
    c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => _show(),
        onWebResourceError: (e) {
          if (e.isForMainFrame == true && mounted) setState(() => failed = true);
        },
        // links inside the text open in the browser / mail app, not in this page
        onNavigationRequest: (r) {
          if (!ready || !r.isMainFrame) return NavigationDecision.navigate;
          launchUrl(Uri.parse(r.url), mode: LaunchMode.externalApplication);
          return NavigationDecision.prevent;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<void> _show() async {
    if (ready || failed) return;
    try {
      await c.runJavaScript(_clean);
    } catch (_) {
      // the untouched page is still readable
    }
    if (mounted) setState(() => ready = true);
  }

  void _retry() {
    setState(() => failed = ready = false);
    c.loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Column(children: [
            Container(
              padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 18),
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: Row(children: [
                GestureDetector(
                  onTap: () => context.canPop() ? context.pop() : context.go('/account'),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h(22, color: Colors.white, height: 27))),
              ]),
            ),
            Expanded(
              child: failed
                  ? ErrorRetry(message: 'This page could not be opened. Check your internet and try again.', onRetry: _retry)
                  : Stack(children: [
                      WebViewWidget(controller: c),
                      if (!ready) const Positioned.fill(child: ColoredBox(color: Colors.white, child: Loading())),
                    ]),
            ),
          ]),
        ),
      );
}
