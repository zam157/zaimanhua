import 'package:zai_x/routes/app_navigator.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/app/app_style.dart';

import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/image_viewer.dart';
import 'package:zai_x/app/i18n.dart';

class DialogUtils {
  /// 提示弹窗
  /// - `content` 内容
  /// - `title` 弹窗标题
  /// - `confirm` 确认按钮内容，留空为确定
  /// - `cancel` 取消按钮内容，留空为取消
  static Future<bool> showAlertDialog(
    String content, {
    BuildContext? context,
    String title = '',
    String confirm = '',
    String cancel = '',
    bool selectable = false,
    bool barrierDismissible = true,
    List<Widget>? actions,
  }) async {
    var result = await showDialog<bool>(
      context: context ?? AppNavigator.context!,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: title.isEmpty ? null : Text(title),
        content: selectable ? SelectableText(content) : Text(content),
        actions: [
          TextButton(
            onPressed: (() => Navigator.pop(context, false)),
            child: Text(cancel.isEmpty ? "取消".i18n : cancel),
          ),
          FilledButton(
            onPressed: (() => Navigator.pop(context, true)),
            child: Text(confirm.isEmpty ? "确定".i18n : confirm),
          ),
          ...?actions,
        ],
      ),
      barrierDismissible: barrierDismissible,
    );
    return result ?? false;
  }

  /// 提示弹窗
  /// - `content` 内容
  /// - `title` 弹窗标题
  /// - `confirm` 确认按钮内容，留空为确定
  static Future<bool> showMessageDialog(
    String content, {
    String title = '',
    String confirm = '',
    bool selectable = false,
  }) async {
    var result = await showDialog<bool>(
      context: AppNavigator.context!,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: title.isEmpty ? null : Text(title),
        content: Padding(
          padding: AppStyle.edgeInsetsV12,
          child: selectable ? SelectableText(content) : Text(content),
        ),
        actions: [
          FilledButton(
            onPressed: (() => Navigator.pop(context, true)),
            child: Text(confirm.isEmpty ? "确定".i18n : confirm),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// 文本编辑的弹窗
  /// - `content` 编辑框默认的内容
  /// - `title` 弹窗标题
  /// - `confirm` 确认按钮内容
  /// - `cancel` 取消按钮内容
  static Future<String?> showEditTextDialog(
    String content, {
    String title = '',
    String? hintText,
    String confirm = '',
    String cancel = '',
  }) async {
    var value = content;
    return showDialog<String>(
      context: AppNavigator.context!,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: title.isEmpty ? null : Text(title),
        content: TextFormField(
          initialValue: content,
          autofocus: true,
          onChanged: (text) => value = text,
          onFieldSubmitted: (text) => Navigator.pop(context, text),
          decoration: InputDecoration(hintText: hintText ?? title),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(cancel.isEmpty ? '取消'.i18n : cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, value),
            child: Text(confirm.isEmpty ? '确定'.i18n : confirm),
          ),
        ],
      ),
    );
  }

  static Future<bool> showStatement({bool firstRun = false}) async {
    final text = await rootBundle.loadString('assets/statement.txt');
    return await showDialog<bool>(
          context: AppNavigator.context!,
          barrierDismissible: !firstRun,
          builder: (context) {
            final theme = Theme.of(context);
            return Dialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 560,
                  maxHeight: 680,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.policy_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "免责声明".i18n,
                              style: theme.textTheme.headlineSmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: SelectableText(
                          text.i18n,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.65,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        children: [
                          if (firstRun)
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text("退出".i18n),
                            ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(firstRun ? "已阅读并同意".i18n : "关闭".i18n),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ) ??
        false;
  }

  static Future<T?> showMapOptionDialog<T>(
    Map<T, String> contents,
    T value, {
    String title = '',
  }) async {
    var result = await showDialog<T>(
      context: AppNavigator.context!,
      builder: (context) => SimpleDialog(
        title: title.isEmpty ? null : Text(title),
        children: [
          RadioGroup<T>(
            groupValue: value,
            onChanged: (e) {
              Navigator.pop(context, e);
            },
            child: Column(
              children: contents.keys
                  .map(
                    (e) => RadioListTile<T>(
                      title: Text((contents[e] ?? '-').i18n),
                      value: e,
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
    return result;
  }

  static Future<void> showImageViewer(
    int initIndex,
    List<String> images, {
    BuildContext? context,
  }) {
    return showDialog<void>(
      context: context ?? AppNavigator.context!,
      useSafeArea: false,
      builder: (_) => ImageViewer(initialIndex: initIndex, images: images),
    );
  }
}
