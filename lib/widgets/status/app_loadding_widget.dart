import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';

class AppLoaddingWidget extends StatelessWidget {
  const AppLoaddingWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Center(
      child: MaterialRegion(
        transparent: true,
        child: reduced
            ? Text('加载中'.i18n)
            : LoadingIndicator(semanticsLabel: '加载中'.i18n),
      ),
    );
  }
}

class ImageLoadProgress extends StatelessWidget {
  const ImageLoadProgress(this.chunk, {super.key});

  final ImageChunkEvent? chunk;

  @override
  Widget build(BuildContext context) {
    final total = chunk?.expectedTotalBytes ?? 0;
    if (total <= 0) return const AppLoaddingWidget();

    final loaded = chunk!.cumulativeBytesLoaded.clamp(0, total);
    final percent = '${loaded * 100 ~/ total}%';
    return Center(
      child: MaterialRegion(
        transparent: true,
        child: Builder(builder: (context) {
          final theme = Theme.of(context);
          return Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(
              // material_ui 1.14 still defaults to the legacy track.
              // ignore: deprecated_member_use
              year2023: false,
              value: loaded / total,
              semanticsLabel: '加载中'.i18n,
              semanticsValue: percent,
            ),
            const SizedBox(height: 4),
            ExcludeSemantics(
              child: Text(percent, style: theme.textTheme.labelMedium),
            ),
          ]);
        }),
      ),
    );
  }
}
