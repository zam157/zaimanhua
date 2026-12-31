import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/modules/news/detail/news_detail_controller.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:remixicon/remixicon.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:zai_x/app/i18n.dart';

class NewsDetailPage extends ControllerScreen<NewsDetailController> {
  final String newsUrl;
  final int newsId;
  final String title;

  const NewsDetailPage({
    required this.newsUrl,
    this.title = "资讯详情",
    required this.newsId,
    super.controller,
    super.key,
  });

  @override
  State<NewsDetailPage> createState() => _NewsDetailPageState();
}

class _NewsDetailPageState
    extends ScreenState<NewsDetailPage, NewsDetailController> {
  @override
  NewsDetailController createController() => NewsDetailController(
    id: widget.newsId,
    newsUrl: widget.newsUrl,
    title: widget.title,
  );
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(PageAppBar.toolbarHeight),
        child: SignalBuilder(
          builder: (_) => PageAppBar(
            title:
                (controller.newsTitle.value.isEmpty || !controller.useWebView
                        ? "资讯详情"
                        : controller.newsTitle.value)
                    .i18n,
            actions: [
              IconButton(
                tooltip: '分享'.i18n,
                onPressed: controller.share,
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
        ),
      ),
      body: MaterialRegion(
        child: Stack(
          children: [
            controller.useWebView
                ? SignalBuilder(
                    builder: (_) => Offstage(
                      offstage: controller.pageLoadding.value,
                      child: WebViewWidget(
                        controller: controller.webViewController!,
                      ),
                    ),
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: buildHtml(context),
                    ),
                  ),
            SignalBuilder(
              builder: (_) => Visibility(
                visible: controller.pageLoadding.value,
                child: const AppLoaddingWidget(),
              ),
            ),
            SignalBuilder(
              builder: (_) => Offstage(
                offstage: !controller.pageError.value,
                child: AppErrorWidget(
                  errorMsg: controller.errorMsg.value,
                  onRefresh: controller.refershContent,
                ),
              ),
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
                SignalBuilder(
                  builder: (_) => FilledButton.tonalIcon(
                    onPressed: controller.comment,
                    icon: const Icon(Remix.chat_2_line),
                    label: Text(
                      controller.commentAmount > 0
                          ? "${'评论'.i18n} ${controller.commentAmount}"
                          : "评论".i18n,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: controller.showSettings,
                  icon: const Icon(Remix.settings_line),
                  label: Text("设置".i18n),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildHtml(BuildContext context) {
    return SignalBuilder(
      builder: (_) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            controller.newsTitle.value.i18n,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if ([
            controller.author.value,
            controller.src.value,
            controller.time.value,
          ].any((value) => value.isNotEmpty)) ...[
            AppStyle.vGap4,
            Text(
              "${controller.author.value}    ${controller.src.value}    ${controller.time.value}"
                  .i18n,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          AppStyle.vGap12,
          HtmlWidget(
            controller.htmlContent.value.i18n,
            textStyle: TextStyle(
              fontSize: controller.settings.newsFontSize.value.toDouble(),
            ),
            customWidgetBuilder: (e) {
              if (e.localName == "img") {
                final imgSrc =
                    e.attributes["src"] ?? e.attributes["data-original"];
                if (imgSrc == null || imgSrc.isEmpty) return null;
                return GestureDetector(
                  child: NetImage(imgSrc, borderRadius: 12),
                  onTap: () {
                    controller.showImageView(imgSrc);
                  },
                );
              }

              return null;
            },
            onTapUrl: controller.onTapUrl,
          ),
        ],
      ),
    );
  }
}
