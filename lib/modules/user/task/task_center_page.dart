import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_app_bar.dart';
import 'package:zai_x/widgets/app_refresh.dart';
import 'package:get/get.dart';

import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/models/user/task_model.dart';
import 'package:zai_x/modules/user/task/task_center_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/status/app_error_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';

/// 任务中心：显示官方任务进度，可手动或自动领取奖励
class TaskCenterPage extends StatelessWidget {
  TaskCenterPage({super.key, TaskCenterController? controller})
      : controller = controller ??
            Get.put(
              TaskCenterController(),
              tag: DateTime.now().millisecondsSinceEpoch.toString(),
            );

  final TaskCenterController controller;

  @override
  Widget build(BuildContext context) {
    return host.Scaffold(
        appBar: PageAppBar(
          title: "任务中心".i18n,
          actions: [
            IconButton(
              tooltip: "复制原始资料".i18n,
              onPressed: controller.copyRaw,
              icon: const Icon(Icons.copy_all, size: 20),
            ),
          ],
        ),
        body: MaterialRegion(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Obx(() {
                      if (controller.pageLoadding.value) {
                        return const AppLoaddingWidget();
                      }
                      if (controller.pageError.value) {
                        return AppErrorWidget(
                          errorMsg: controller.errorMsg.value,
                          onRefresh: controller.loadTasks,
                        );
                      }
                      return AppRefresh(
                          onRefresh: controller.loadTasks,
                          child: ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                Card.filled(
                                    margin: EdgeInsets.zero,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primaryContainer,
                                    child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Wrap(
                                            alignment:
                                                WrapAlignment.spaceBetween,
                                            spacing: 12,
                                            runSpacing: 12,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              _buildSummary(context),
                                              FilledButton.icon(
                                                  onPressed:
                                                      controller.claimAll,
                                                  icon:
                                                      const Icon(Icons.redeem),
                                                  label: Text('全部领取'.i18n))
                                            ]))),
                                SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text("任务达成后自动领取".i18n),
                                    subtitle: Text("启动 App 并登录后会自动领一次".i18n),
                                    value: AppSettingsService
                                        .instance.autoClaimTask.value,
                                    onChanged: AppSettingsService
                                        .instance.setAutoClaimTask),
                                if (controller.groups.isEmpty)
                                  Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Text("没有取得任务列表".i18n,
                                          textAlign: TextAlign.center))
                                else
                                  for (final group in controller.groups)
                                    _buildGroup(context, group)
                              ]));
                    })))));
  }

  Widget _buildSummary(BuildContext context) {
    var credits = controller.credits.value;
    var sign = controller.signSummary.value;
    if (credits == null && sign.isEmpty) {
      return const SizedBox.shrink();
    }
    var lines = <String>[];
    if (credits != null) {
      lines.add('${"当前积分".i18n}：$credits');
    }
    if (!sign.isEmpty) {
      lines.add(
        '${"连续签到".i18n} ${sign.continuousDays} ${"天".i18n}'
        '  ${"累计".i18n} ${sign.totalDays} ${"天".i18n}',
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final line in lines)
        Text(line,
            style: line == lines.first
                ? Theme.of(context).textTheme.titleLarge
                : null)
    ]);
  }

  Widget _buildGroup(BuildContext context, UserTaskGroup group) {
    final expanded = controller.isExpanded(group);
    final canCollapse = group.tasks.every((e) => e.received);
    final theme = Theme.of(context);
    return Card.filled(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(top: 12),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ListTile(
              title: Text(group.title.i18n, style: theme.textTheme.titleMedium),
              subtitle: expanded
                  ? null
                  : Text('${group.tasks.length} ${"项全部已领取".i18n}'),
              trailing: canCollapse
                  ? Icon(expanded ? Icons.expand_less : Icons.expand_more)
                  : null,
              onTap: canCollapse ? () => controller.toggleGroup(group) : null),
          if (expanded)
            for (final task in group.tasks) ...[
              const Divider(indent: 16, endIndent: 16, height: 1),
              InkWell(
                  onLongPress: () => controller.showRaw(task),
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(task.title.i18n,
                                      style: theme.textTheme.titleSmall),
                                  if (task.claimable && !task.received)
                                    FilledButton.tonal(
                                        onPressed: () => controller.claim(task),
                                        child: Text('领取'.i18n))
                                  else
                                    Text(
                                        task.received ? '已领取'.i18n : '进行中'.i18n,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                                color:
                                                    theme.colorScheme.primary))
                                ]),
                            if (_subtitle(task).isNotEmpty)
                              Text(_subtitle(task),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                      color:
                                          theme.colorScheme.onSurfaceVariant)),
                            if (!task.received && task.target > 0)
                              Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: LinearProgressIndicator(
                                      value: (task.progress / task.target)
                                          .clamp(0.0, 1.0)))
                          ])))
            ]
        ]));
  }

  String _subtitle(UserTaskModel task) {
    var parts = <String>[];
    if (task.description.isNotEmpty) {
      parts.add(task.description.i18n);
    }
    if (task.credits > 0) {
      parts.add('+${task.credits} ${"积分".i18n}');
    }
    if (task.target > 0 && !task.received) {
      parts.add('${task.progress}/${task.target}');
    }
    return parts.join('  ');
  }
}
