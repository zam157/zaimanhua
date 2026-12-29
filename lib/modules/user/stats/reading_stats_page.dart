import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:get/get.dart';

import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/services/reading_stats_service.dart';

/// 阅读统计：全部在本机累计，不上传
class ReadingStatsPage extends StatelessWidget {
  const ReadingStatsPage({super.key});

  ReadingStatsService get stats => ReadingStatsService.instance;

  @override
  Widget build(BuildContext context) {
    return host.Scaffold(
        appBar: PageAppBar(
          title: "阅读统计".i18n,
          actions: [
            IconButton(
              tooltip: "清除".i18n,
              onPressed: () async {
                if (await DialogUtils.showAlertDialog(
                  "清空后无法恢复，确定要清除吗？".i18n,
                  title: "清除阅读统计".i18n,
                )) {
                  await stats.clear();
                }
              },
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: MaterialRegion(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Obx(() {
                      // 读一下 revision，看完漫画回到这页就会自动更新
                      stats.revision.value;
                      var today = stats.today;
                      var week = stats.recentDays(7);
                      var total = stats.total;
                      final peak = week.fold<int>(
                          1, (v, e) => e.chapters > v ? e.chapters : v);
                      var weekChapters = week.fold<int>(
                          0, (value, item) => value + item.chapters);
                      var weekSeconds = week.fold<int>(
                          0, (value, item) => value + item.seconds);
                      final theme = Theme.of(context);
                      final colors = theme.colorScheme;
                      final metrics = [
                        (
                          "今天".i18n,
                          _chapterText(today.chapters),
                          _durationText(today.seconds)
                        ),
                        (
                          "最近 7 天".i18n,
                          _chapterText(weekChapters),
                          _durationText(weekSeconds)
                        ),
                        (
                          "总计".i18n,
                          _chapterText(total.chapters),
                          _durationText(total.seconds)
                        ),
                        ("连续阅读".i18n, _dayText(stats.streak), "今天没看不会中断".i18n)
                      ];
                      return ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            LayoutBuilder(builder: (context, c) {
                              final min =
                                  MediaQuery.textScalerOf(context).scale(14) *
                                      9;
                              final count = c.maxWidth >= 4 * min + 36
                                  ? 4
                                  : c.maxWidth >= 2 * min + 12
                                      ? 2
                                      : 1;
                              return Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    for (final (title, value, caption)
                                        in metrics)
                                      SizedBox(
                                          width: (c.maxWidth + 12) / count - 12,
                                          child: Card.filled(
                                              margin: EdgeInsets.zero,
                                              color: title == metrics.first.$1
                                                  ? colors.primaryContainer
                                                  : null,
                                              child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(16),
                                                  child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(title,
                                                            style: theme
                                                                .textTheme
                                                                .labelLarge),
                                                        const SizedBox(
                                                            height: 8),
                                                        Text(value,
                                                            style: theme
                                                                .textTheme
                                                                .headlineSmall),
                                                        Text(caption,
                                                            style: theme
                                                                .textTheme
                                                                .bodySmall)
                                                      ]))))
                                  ]);
                            }),
                            const SizedBox(height: 24),
                            Text("最近 7 天".i18n,
                                style: theme.textTheme.titleMedium),
                            const SizedBox(height: 12),
                            Card.outlined(
                                margin: EdgeInsets.zero,
                                child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16, horizontal: 8),
                                    child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          for (final day in week)
                                            Expanded(
                                                child: Column(children: [
                                              FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                      day.chapters.toString(),
                                                      style: theme.textTheme
                                                          .labelMedium)),
                                              const SizedBox(height: 6),
                                              Container(
                                                  width: 28,
                                                  height: 4 +
                                                      96 * day.chapters / peak,
                                                  decoration: BoxDecoration(
                                                      color: day.chapters == 0
                                                          ? colors
                                                              .outlineVariant
                                                          : colors.primary,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12))),
                                              const SizedBox(height: 8),
                                              Text(_weekdayText(day.day),
                                                  style: theme
                                                      .textTheme.labelMedium)
                                            ]))
                                        ]))),
                            const SizedBox(height: 24),
                            Text("分类".i18n, style: theme.textTheme.titleMedium),
                            const SizedBox(height: 12),
                            Card.filled(
                                margin: EdgeInsets.zero,
                                child: Column(children: [
                                  for (final (name, value) in [
                                    (
                                      "漫画".i18n,
                                      _chapterText(total.comicChapters)
                                    ),
                                    (
                                      "小说".i18n,
                                      _chapterText(total.novelChapters)
                                    ),
                                    ("有阅读的天数".i18n, _dayText(stats.activeDays))
                                  ])
                                    Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Row(children: [
                                          Expanded(child: Text(name)),
                                          Flexible(
                                              child: Align(
                                                  alignment:
                                                      Alignment.centerRight,
                                                  child: Text(value,
                                                      style: theme.textTheme
                                                          .titleMedium)))
                                        ]))
                                ]))
                          ]);
                    })))));
  }

  String _chapterText(int chapters) => '$chapters ${"话".i18n}';

  String _dayText(int days) => '$days ${"天".i18n}';

  String _durationText(int seconds) {
    if (seconds < 60) {
      return '$seconds ${"秒".i18n}';
    }
    var minutes = seconds ~/ 60;
    if (minutes < 60) {
      return '$minutes ${"分钟".i18n}';
    }
    var hours = minutes ~/ 60;
    var rest = minutes % 60;
    return '$hours ${"小时".i18n} $rest ${"分钟".i18n}';
  }

  String _weekdayText(DateTime day) {
    const names = ["一", "二", "三", "四", "五", "六", "日"];
    return names[(day.weekday - 1).clamp(0, 6)].i18n;
  }
}
