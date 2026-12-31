import 'package:material_ui/material_ui.dart';
import 'package:zai_x/widgets/discovery_list.dart';
import 'package:zai_x/modules/novel/home/latest/novel_latest_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:get/get.dart';

class NovelLatestView extends StatelessWidget {
  final NovelLatestController controller;
  NovelLatestView({super.key}) : controller = Get.put(NovelLatestController());

  @override
  Widget build(BuildContext context) => DiscoveryList(
        controller: controller,
        itemBuilder: (context, i) {
          final item = controller.list[i];
          return DiscoveryBook(
            id: item.id,
            novel: true,
            cover: item.cover ?? '',
            title: item.title,
            author: item.authors ?? '',
            tags: item.types ?? '',
            chapter: item.lastName ?? '',
            caption: item.status ?? '',
            onOpen: () => AppNavigator.toNovelDetail(item.id),
          );
        },
      );
}
