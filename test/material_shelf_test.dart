import 'package:zai_x/app/material_region.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:extended_image/extended_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:zai_x/app/getx_host.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/models/db/comic_history.dart';
import 'package:zai_x/models/user/subscribe_comic_model.dart';
import 'package:zai_x/modules/bookshelf/bookshelf_page.dart';
import 'package:zai_x/modules/bookshelf/comic_shelf_layout.dart';
import 'package:zai_x/modules/user/subscribe/comic/comic_subscribe_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/comic_completion_service.dart';
import 'package:zai_x/services/db_service.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/services/local_storage_service.dart';
import 'package:zai_x/widgets/net_image.dart';

class _Settings extends AppSettingsService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _User extends UserService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _Shelf extends ComicSubscribeController {
  @override
  // ignore: must_call_super
  void onInit() {}
  @override
  void onReady() {}
  @override
  ComicUpdateState stateOf(UserSubscribeComicItemModel item) =>
      ComicUpdateState.values[item.id % 3];
  @override
  void setType(int value) {
    type.value = value;
  }

  @override
  void cancelEdit() {
    for (final book in list) {
      book.isChecked.value = false;
    }
    editMode.value = false;
  }
}

const _titles = [
  '月下的旅人',
  '风的来信',
  '海边的漫长夏日',
  '钢铁与星辰',
  '四月的约定',
  '漫游者',
  '山海之间',
  '明日的图书馆',
  '夜色列车',
  '重逢在雨季',
  '落日飞行',
  '魔法研究社',
  '猫与咖啡馆',
  '没有名字的冒险故事',
];
const _preview = bool.fromEnvironment('SHELF_PREVIEW');
const _key = ValueKey('shelf-shot');

Future<void> _capture(WidgetTester tester, String name) async {
  if (!_preview) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_key));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: name == 'wide' ? 0.45 : 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('build/shelf-$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets(
    'GetX shelf supports modern filters, selection, theme and locale changes',
    (tester) async {
      Get.testMode = true;
      tester.view.devicePixelRatio = 1;
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(ComicHistoryAdapter());
      }
      final db = Get.put(DBService());
      final shelf = _Shelf();
      Get.put<AppSettingsService>(_Settings());
      Get.put(LocalStorageService());
      Get.put<UserService>(_User()..logined.value = true);
      final page = BookshelfPage();
      Get.put<ComicSubscribeController>(shelf, tag: page.controllerTag);
      late Directory temp;
      final covers = <ui.Image>[];
      await tester.runAsync(() async {
        temp = await Directory.systemTemp.createTemp('zai-shelf-');
        db.comicHistoryBox = await Hive.openBox<ComicHistory>(
          'history',
          path: temp.path,
        );
        if (_preview) {
          for (final font in {
            'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
            AppStyle.appFontFamily: 'assets/fonts/SourceHanSansSC-Medium.otf',
          }.entries) {
            await (FontLoader(
              font.key,
            )..addFont(rootBundle.load(font.value))).load();
          }
          final files =
              Directory('assets/category')
                  .listSync()
                  .whereType<File>()
                  .where((f) => f.path.endsWith('.webp'))
                  .toList()
                ..sort((a, b) => a.path.compareTo(b.path));
          for (final file in files) {
            final codec = await ui.instantiateImageCodec(
              await file.readAsBytes(),
            );
            covers.add((await codec.getNextFrame()).image);
            codec.dispose();
          }
        }
        for (var i = 0; i < 28; i++) {
          final title = _titles[i % _titles.length];
          final url = _preview && i != 17
              ? 'https://example.invalid/$i.webp'
              : '';
          shelf.list.add(
            UserSubscribeComicItemModel.fromJson({
              'id': i,
              'title': title,
              'cover': url,
              'sub_readed': 0,
              'last_update_chapter_id': i + 1,
              'last_update_chapter_name': '第${i * 3 + 9}话',
              'last_updatetime':
                  DateTime.now().millisecondsSinceEpoch ~/ 1000 -
                  3600 * (i + 1),
              'comic_py': '',
              'status': i % 4 == 1 ? '已完结' : '连载中',
            }),
          );
          await db.comicHistoryBox.put(
            i,
            ComicHistory(
              comicId: i,
              chapterId: i + 1,
              comicName: title,
              comicCover: url,
              chapterName: '第${i + 2}话',
              page: i + 3,
              updateTime: DateTime(2026, 1, i + 1),
            ),
          );
        }
      });
      addTearDown(() async {
        AppI18n.useTraditional = false;
        Get.reset();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        for (final image in covers) {
          image.dispose();
        }
        await db.comicHistoryBox.close();
        await temp.delete(recursive: true);
      });

      Future<void> render(
        int width,
        int height, {
        bool dark = false,
        bool traditional = false,
        double scale = 1,
      }) async {
        AppI18n.useTraditional = traditional;
        tester.view.physicalSize = Size(width.toDouble(), height.toDouble());
        final rail = width >= 840 ? 85.0 : 0.0;
        if (_preview) {
          final available = width - rail - 2 * AppStyle.pageInset(width - rail);
          final count = ComicShelfLayout.countFor(available, scale);
          for (final cacheWidth in {
            thumbnailDecodeWidth((available + 12) / count - 12, 1),
            thumbnailDecodeWidth(
              (available - 2 * AppStyle.panelInset + 12) / count - 12,
              1,
            ),
            thumbnailDecodeWidth(84, 1),
          }) {
            for (final item in shelf.list) {
              if (item.cover.isEmpty) continue;
              final provider = ExtendedImage.network(
                item.cover,
                cache: true,
                headers: const {'Referer': 'http://www.zaimanhua.com/'},
                cacheWidth: cacheWidth,
              ).image;
              final key = await provider.obtainKey(ImageConfiguration.empty);
              imageCache.putIfAbsent(
                key,
                () => OneFrameImageStreamCompleter(
                  Future.value(
                    ImageInfo(image: covers[item.id % covers.length].clone()),
                  ),
                ),
              );
            }
          }
        }
        await tester.pumpWidget(
          GetMaterialApp(
            theme: dark ? GetxHost.dark : GetxHost.light,
            locale: Locale('zh', traditional ? 'TW' : 'CN'),
            supportedLocales: const [Locale('zh', 'CN'), Locale('zh', 'TW')],
            localizationsDelegates: GetxHost.delegates,
            navigatorObservers: [FlutterSmartDialog.observer],
            builder: FlutterSmartDialog.init(
              builder: (context, child) => MaterialUiTheme(
                brightness: GetxHost.brightness(context),
                child: child!,
              ),
            ),
            home: MediaQuery(
              data: MediaQueryData(
                size: tester.view.physicalSize,
                textScaler: TextScaler.linear(scale),
              ),
              child: Padding(
                padding: EdgeInsets.only(left: rail),
                child: RepaintBoundary(key: _key, child: page),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await render(360, 800);
      await _capture(tester, 'phone');

      Future<void> checkManageLayout() async {
        final filter = find.text('状态');
        final firstCard = find.byKey(const ValueKey(0));
        final filterPosition = tester.getTopLeft(filter);
        final cardPosition = tester.getTopLeft(firstCard);
        await tester.tap(find.text('管理'));
        await tester.pumpAndSettle();
        expect(shelf.editMode.value, isTrue);
        expect(find.text('管理').hitTestable(), findsNothing);
        expect(tester.getTopLeft(filter), filterPosition);
        expect(tester.getTopLeft(firstCard), cardPosition);
        await tester.tap(find.text('完成'));
        await tester.pumpAndSettle();
        expect(shelf.editMode.value, isFalse);
        expect(tester.getTopLeft(filter), filterPosition);
        expect(tester.getTopLeft(firstCard), cardPosition);
      }

      await checkManageLayout();
      SmartDialog.show(builder: (_) => const Center(child: Text('书架弹窗')));
      await tester.pumpAndSettle();
      expect(find.text('书架弹窗'), findsOneWidget);
      SmartDialog.dismiss();
      await tester.pumpAndSettle();
      expect(find.text('书架弹窗'), findsNothing);
      Get.to(() => const Scaffold(body: Text('详情占位')));
      await tester.pumpAndSettle();
      expect(find.text('详情占位'), findsOneWidget);
      Get.back();
      await tester.pumpAndSettle();
      expect(find.text('最近阅读'), findsOneWidget);
      await tester.tap(find.text('状态'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('已完结'),
        ),
      );
      await tester.pumpAndSettle();
      expect(shelf.type.value, 3);
      shelf.type.value = 1;
      await tester.longPress(find.byKey(const ValueKey(0)));
      await tester.pumpAndSettle();
      expect(shelf.editMode.value, isTrue);
      expect(shelf.list.first.isChecked.value, isTrue);
      await tester.tap(find.byKey(const ValueKey(1)));
      await tester.pumpAndSettle();
      expect(shelf.list[1].isChecked.value, isTrue);
      expect(find.text('已选 2 部'), findsOneWidget);
      expect(find.text('完成'), findsOneWidget);
      await _capture(tester, 'edit');
      await tester.tap(find.text('完成').last);
      await tester.pumpAndSettle();
      expect(shelf.editMode.value, isFalse);
      await render(2560, 1392, dark: true);
      await checkManageLayout();
      await _capture(tester, 'desktop');
      await _capture(tester, 'wide');
      expect(
        Theme.of(tester.element(find.text('管理'))).brightness,
        Brightness.dark,
      );
      await tester.tap(find.text('状态'));
      await tester.pumpAndSettle();
      expect(find.byType(CheckedPopupMenuItem<int>), findsNWidgets(3));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(CheckedPopupMenuItem<int>), findsNothing);
      await render(840, 900, traditional: true);
      expect(find.text('訂閱作品'), findsOneWidget);
      await _capture(tester, 'tablet');
      await render(320, 800, scale: 1.8);
      await _capture(tester, 'large-text');
      shelf.list.clear();
      await render(360, 800);
      expect(find.text('这里还没有作品'), findsOneWidget);
      await _capture(tester, 'empty');
      shelf.type.value = 3;
      await tester.pumpAndSettle();
      expect(find.text('没有符合条件的作品'), findsOneWidget);
      await tester.tap(find.text('清除筛选'));
      await tester.pumpAndSettle();
      expect(shelf.type.value, 1);
      expect(find.text('这里还没有作品'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
