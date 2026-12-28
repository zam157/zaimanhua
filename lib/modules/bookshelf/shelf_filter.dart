import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';

class ShelfFilter<T extends Object> extends StatelessWidget {
  const ShelfFilter({
    super.key,
    required this.types,
    required this.value,
    required this.tooltip,
    required this.onSelected,
    this.label,
    this.active = false,
    this.loading = false,
    required this.compact,
  });

  final Map<T, String> types;
  final T value;
  final String tooltip;
  final String? label;
  final bool active;
  final bool loading;
  final bool compact;
  final ValueChanged<T> onSelected;

  Future<void> _open(BuildContext context) async {
    final T? choice;
    if (compact) {
      choice = await showModalBottomSheet<T>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        builder: (context) => SafeArea(
            top: false,
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Text(tooltip,
                        style: Theme.of(context).textTheme.titleMedium)),
                for (final entry in types.entries)
                  ListTile(
                      title: Text(entry.value.i18n),
                      selected: entry.key == value,
                      trailing:
                          entry.key == value ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(context, entry.key)),
              ],
            )),
      );
    } else {
      final box = context.findRenderObject()! as RenderBox;
      final overlay = Navigator.of(context).overlay!.context.findRenderObject()!
          as RenderBox;
      final anchor =
          box.localToGlobal(Offset(0, box.size.height), ancestor: overlay);
      choice = await showMenu<T>(
        context: context,
        position: RelativeRect.fromRect(
            anchor & Size(box.size.width, 0), Offset.zero & overlay.size),
        items: [
          for (final entry in types.entries)
            CheckedPopupMenuItem(
                value: entry.key,
                checked: entry.key == value,
                child: Text(entry.value.i18n)),
        ],
      );
    }
    if (context.mounted && choice != null && choice != value) {
      onSelected(choice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground =
        active ? colors.onPrimaryContainer : colors.onSurfaceVariant;
    return Tooltip(
      message: tooltip,
      // Keep the padded touch target outside the painted stadium and its ink.
      child: FilledButton(
        onPressed: () => _open(context),
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 32),
          padding: const EdgeInsets.all(8),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.padded,
          backgroundColor:
              active ? colors.primaryContainer : colors.surfaceContainer,
          foregroundColor: foreground,
          textStyle: Theme.of(context).textTheme.labelMedium,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
              child: Text(label ?? (types[value] ?? '').i18n,
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 2),
          if (loading)
            SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: foreground))
          else
            const Icon(Icons.expand_more, size: 16),
        ]),
      ),
    );
  }
}
