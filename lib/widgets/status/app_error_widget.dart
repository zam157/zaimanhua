import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/utils.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';

class AppErrorWidget extends StatelessWidget {
  final VoidCallback? onRefresh;
  final String errorMsg;
  final Error? error;
  const AppErrorWidget(
      {this.errorMsg = "", this.onRefresh, this.error, super.key});

  @override
  Widget build(BuildContext context) {
    final retry = onRefresh;
    return AppEmptyWidget(
      icon: Icons.error_outline,
      title: '加载失败'.i18n,
      description: errorMsg.isEmpty ? null : errorMsg.i18n,
      action: error == null && retry == null
          ? null
          : Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (retry != null)
                  FilledButton.tonalIcon(
                      onPressed: retry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text('重试'.i18n)),
                if (error != null)
                  TextButton.icon(
                      icon: const Icon(Icons.copy_outlined),
                      label: Text('复制详细信息'.i18n),
                      onPressed: () => Utils.copyText([
                            errorMsg,
                            if (error.toString() != errorMsg) error.toString(),
                            if (error?.stackTrace != null)
                              error!.stackTrace.toString()
                          ].join('\n'))),
              ],
            ),
    );
  }
}
