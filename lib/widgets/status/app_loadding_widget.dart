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
