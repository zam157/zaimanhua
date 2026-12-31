import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/modules/common/webview/webview_controller.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewPage extends ControllerScreen<WebViewPageController> {
  final String url;

  const WebViewPage({required this.url, super.controller, super.key});

  @override
  State<WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState
    extends ScreenState<WebViewPage, WebViewPageController> {
  @override
  WebViewPageController createController() => WebViewPageController(widget.url);
  @override
  Widget build(BuildContext context) {
    final web = controller.webViewController;
    return BrowserFrame(
      title: controller.title,
      loading: controller.pageLoadding,
      back: web.goBack,
      forward: web.goForward,
      reload: web.reload,
      currentUrl: web.currentUrl,
      child: Stack(
        children: [
          WebViewWidget(controller: web),
          SignalBuilder(
            builder: (_) => controller.pageError.value
                ? AppErrorWidget(
                    errorMsg: controller.errorMsg.value,
                    onRefresh: controller.refreshWeb,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class BrowserFrame extends StatelessWidget {
  const BrowserFrame({
    super.key,
    required this.title,
    required this.loading,
    required this.back,
    required this.forward,
    required this.reload,
    required this.currentUrl,
    required this.child,
  });
  final Signal<String> title;
  final Signal<bool> loading;
  final VoidCallback back, forward, reload;
  final Future<String?> Function() currentUrl;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(PageAppBar.toolbarHeight),
        child: SignalBuilder(
          builder: (_) => PageAppBar(
            title: title.value.i18n,
            actions: [
              IconButton(
                tooltip: '分享'.i18n,
                onPressed: () async {
                  final current = await currentUrl();
                  if (context.mounted && current != null) {
                    Utils.share(current);
                  }
                },
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
        ),
      ),
      body: MaterialRegion(
        child: Stack(
          children: [
            Positioned.fill(child: child),
            SignalBuilder(
              builder: (_) => loading.value
                  ? const LinearProgressIndicator()
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MaterialRegion(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              children: [
                IconButton(
                  tooltip: "后退".i18n,
                  onPressed: back,
                  icon: const Icon(Icons.arrow_back),
                ),
                IconButton.filledTonal(
                  tooltip: "刷新".i18n,
                  onPressed: reload,
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: "前进".i18n,
                  onPressed: forward,
                  icon: const Icon(Icons.arrow_forward),
                ),
                IconButton(
                  tooltip: "在浏览器打开".i18n,
                  onPressed: () async {
                    final current = await currentUrl();
                    if (context.mounted && current != null) {
                      launchUrlString(
                        current,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  icon: const Icon(Icons.open_in_new),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
