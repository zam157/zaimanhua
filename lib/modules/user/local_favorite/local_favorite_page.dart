import 'package:zai_x/app/controller/screen_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/modules/user/local_favorite/local_favorite_controller.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/app/i18n.dart';

import 'package:zai_x/widgets/library_grid.dart';
import 'package:zai_x/widgets/page_app_bar.dart';

class LocalFavoritePage extends ControllerScreen<LocalFavoriteController> {
  const LocalFavoritePage({super.controller, super.key});

  @override
  State<LocalFavoritePage> createState() => _LocalFavoritePageState();
}

class _LocalFavoritePageState
    extends ScreenState<LocalFavoritePage, LocalFavoriteController> {
  @override
  LocalFavoriteController createController() => LocalFavoriteController();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageAppBar(title: '本机收藏'.i18n),
    body: EditableLibrary(
      controller: controller,
      editing: controller.editMode,
      checked: (item) => item.isChecked,
      title: (item) => item.title,
      cover: (item) => item.cover,
      open: (item) => AppNavigator.toComicDetail(item.objId),
      remove: controller.cancelFavorite,
      removeLabel: '取消收藏'.i18n,
      cancel: controller.cancelEdit,
    ),
  );
}
