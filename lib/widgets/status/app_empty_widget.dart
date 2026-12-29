import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';

class AppEmptyWidget extends StatelessWidget {
  const AppEmptyWidget({
    super.key,
    this.icon = Icons.inbox_outlined,
    this.title,
    this.description,
    this.onRefresh,
    this.action,
  }) : assert(onRefresh == null || action == null);

  final IconData icon;
  final String? title;
  final String? description;
  final VoidCallback? onRefresh;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: MaterialRegion(
          transparent: true,
          child: Builder(builder: _content),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final button = onRefresh == null
        ? action
        : FilledButton.tonalIcon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded),
            label: Text('刷新'.i18n),
          );
    return SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: colors.surfaceContainerHigh,
          foregroundColor: colors.primary,
          child: Icon(icon, size: 32),
        ),
        const SizedBox(height: 16),
        Text(title ?? '暂无内容'.i18n,
            textAlign: TextAlign.center,
            style:
                theme.textTheme.titleMedium?.copyWith(color: colors.onSurface)),
        if (description != null) ...[
          const SizedBox(height: 6),
          Text(description!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant)),
        ],
        if (button != null) ...[const SizedBox(height: 16), button],
      ]),
    );
  }
}
