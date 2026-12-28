import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/models/comment/comment_item.dart';

class CommentComposer extends StatefulWidget {
  const CommentComposer({super.key, required this.submit, this.replyItem});
  final CommentItem? replyItem;
  final Future<bool> Function(String) submit;

  @override
  State<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<CommentComposer> {
  final _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (_sending || _text.text.trim().isEmpty) return;
    final route = ModalRoute.of(context);
    setState(() => _sending = true);
    try {
      final sent = await widget.submit(_text.text);
      if (mounted && sent && route?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reply = widget.replyItem;
    final theme = Theme.of(context);
    return Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
            top: false,
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text((reply == null ? '添加评论' : '回复评论').i18n,
                                style: theme.textTheme.titleLarge)),
                        IconButton(
                            tooltip: '关闭'.i18n,
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close))
                      ]),
                      if (reply != null)
                        Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(16)),
                            child: Text(
                                '${reply.nickname}：${reply.content}'.i18n,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium)),
                      const SizedBox(height: 12),
                      TextField(
                          controller: _text,
                          autofocus: true,
                          readOnly: _sending,
                          minLines: 3,
                          maxLines: 6,
                          maxLength: 1000,
                          decoration: InputDecoration(
                              hintText: '你想说点什么...'.i18n,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              filled: true)),
                      const SizedBox(height: 8),
                      Align(
                          alignment: Alignment.centerRight,
                          child: ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _text,
                              builder: (_, value, child) => FilledButton.icon(
                                  onPressed:
                                      _sending || value.text.trim().isEmpty
                                          ? null
                                          : _publish,
                                  icon: _sending
                                      ? const SizedBox.square(
                                          dimension: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2))
                                      : const Icon(Icons.send_outlined),
                                  label: Text('发布'.i18n))))
                    ]))));
  }
}
