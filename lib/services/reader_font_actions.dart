import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/novel_font_service.dart';

extension ReaderFontActions on AppSettingsService {
  Future<void> pickNovelReaderFont() async {
    try {
      final path = await NovelFontService.instance.pickAndInstallFont(
        existingFontPaths: novelReaderFontPaths,
      );
      if (path != null) {
        await addNovelReaderFontPath(path);
      }
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  Future<void> deleteNovelReaderFont(String path) async {
    final fontName = NovelFontService.instance.getFontName(path);
    final result = await DialogUtils.showAlertDialog(
      "删除后需要重新导入才能再次使用。".i18n,
      title: "删除字体「$fontName」？".i18n,
      confirm: "删除".i18n,
    );
    if (!result) {
      return;
    }
    try {
      await deleteNovelReaderFontPath(path);
      SmartDialog.showToast("删除成功".i18n);
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }
}
