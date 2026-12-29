import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/models/db/download_status.dart';
import 'package:zai_x/widgets/reading_record.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';

class DownloadQueue extends StatelessWidget {
  const DownloadQueue(
      {super.key,
      required this.count,
      required this.itemBuilder,
      required this.pauseAll,
      required this.resumeAll});
  final int count;
  final IndexedWidgetBuilder itemBuilder;
  final VoidCallback pauseAll, resumeAll;
  @override
  Widget build(BuildContext context) {
    if (count == 0) {
      return AppEmptyWidget(
          icon: Icons.downloading_outlined, title: '暂无下载任务'.i18n);
    }
    return MaterialRegion(
        child: Column(children: [
      Expanded(child: OfflineRows(count: count, itemBuilder: itemBuilder)),
      SafeArea(
          top: false,
          child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                        onPressed: pauseAll,
                        icon: const Icon(Icons.pause),
                        label: Text('暂停全部'.i18n)),
                    FilledButton.icon(
                        onPressed: resumeAll,
                        icon: const Icon(Icons.play_arrow),
                        label: Text('开始全部'.i18n))
                  ])))
    ]));
  }
}

class DownloadTaskCard extends StatelessWidget {
  const DownloadTaskCard(
      {super.key,
      required this.title,
      required this.chapter,
      required this.status,
      required this.retry,
      required this.start,
      required this.resume,
      required this.pause,
      required this.cancel,
      this.total = 0,
      this.current = 0});
  final String title, chapter;
  final DownloadStatus status;
  final VoidCallback retry, start, resume, pause, cancel;
  final int total, current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final failed =
        status == DownloadStatus.error || status == DownloadStatus.errorLoad;
    final label = switch (status) {
      DownloadStatus.cancel => '已取消',
      DownloadStatus.complete => '已完成',
      DownloadStatus.downloading => '下载中',
      DownloadStatus.error => '下载失败',
      DownloadStatus.errorLoad => '无法读取信息',
      DownloadStatus.loadding => '读取信息中',
      DownloadStatus.pause => '暂停中',
      DownloadStatus.pauseCellular => '等待Wi-Fi',
      DownloadStatus.wait => '等待下载',
      DownloadStatus.waitNetwork => '等待网络连接',
    };
    final action = switch (status) {
      DownloadStatus.error || DownloadStatus.errorLoad => (
          Icons.refresh,
          '重试',
          retry
        ),
      DownloadStatus.wait || DownloadStatus.pauseCellular => (
          Icons.play_arrow,
          '开始',
          start
        ),
      DownloadStatus.pause => (Icons.play_arrow, '继续', resume),
      DownloadStatus.downloading => (Icons.pause, '暂停', pause),
      _ => null,
    };
    return Card.filled(
        margin: const EdgeInsets.all(6),
        child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(chapter, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              if (total > 0) ...[
                LinearProgressIndicator(
                    value: (current / total).clamp(0, 1),
                    borderRadius: BorderRadius.circular(8)),
                const SizedBox(height: 8)
              ],
              Text([label.i18n, if (total > 0) '$current / $total'].join(' · '),
                  style: theme.textTheme.labelLarge?.copyWith(
                      color: failed ? colors.error : colors.primary)),
              const SizedBox(height: 8),
              Align(
                  alignment: Alignment.centerRight,
                  child:
                      Wrap(spacing: 8, alignment: WrapAlignment.end, children: [
                    TextButton(onPressed: cancel, child: Text('取消'.i18n)),
                    if (action != null)
                      FilledButton.tonalIcon(
                          onPressed: action.$3,
                          icon: Icon(action.$1),
                          label: Text(action.$2.i18n)),
                  ]))
            ])));
  }
}
