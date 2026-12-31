import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_container.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/main.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/routes/app_route.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/local_storage_service.dart';

class _Storage extends LocalStorageService {
  @override
  T getValue<T>(dynamic key, T defaultValue) => defaultValue;
  @override
  Future<void> setValue<T>(dynamic key, T value) async {}
}

void main() {
  testWidgets(
    'bootstrap shares services and preserves routes across preference changes',
    (tester) async {
      final original = appContainer;
      appContainer = ProviderContainer(
        overrides: [localStorageServiceProvider.overrideWithValue(_Storage())],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        appContainer.dispose();
        appContainer = original;
        AppI18n.apply(0);
        AppRoute.reduceMotion = false;
      });
      final settings = AppSettingsService.instance;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: appContainer,
          child: const DMZJApp(home: SizedBox()),
        ),
      );
      await tester.pumpAndSettle();
      final context = AppNavigator.context!;
      expect(
        ProviderScope.containerOf(
          context,
          listen: false,
        ).read(appSettingsServiceProvider),
        same(settings),
      );
      final result = AppNavigator.push(() => const Text('detail'));
      await tester.pumpAndSettle();
      settings.setTheme(2);
      settings.setLanguage(2);
      settings.eInkMode.value = true;
      await tester.pumpAndSettle();
      expect(find.text('detail'), findsOneWidget);
      expect(AppNavigator.isDarkMode, isTrue);
      expect(AppRoute.reduceMotion, isTrue);
      expect(Localizations.localeOf(context), const Locale('zh', 'TW'));
      AppNavigator.pop();
      await tester.pumpAndSettle();
      await result;
      expect(find.text('detail'), findsNothing);
    },
  );
}
