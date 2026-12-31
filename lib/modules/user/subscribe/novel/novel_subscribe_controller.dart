import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/app/controller/base_controller.dart';
import 'package:zai_x/models/user/subscribe_novel_model.dart';
import 'package:zai_x/requests/user_request.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/app/i18n.dart';

class NovelSubscribeController
    extends BasePageController<UserSubscribeNovelModel> {
  NovelSubscribeController() {
    for (var item in List.generate(
      26,
      (index) => String.fromCharCode(index + 65).toLowerCase(),
    )) {
      letters.addAll({item: "${item.toUpperCase()}开头".i18n});
    }
  }
  final UserRequest request = UserRequest();

  var letter = Signal("");

  Map<String, String> letters = {"": "全部".i18n, "number": "数字开头".i18n};

  Map<int, String> types = {0: "全部订阅".i18n, 2: "已读".i18n, 1: "未读".i18n};
  var type = Signal(0);

  /// 排序方式
  /// * [0] 订阅时间（接口默认顺序，新到旧）
  /// * [1] 订阅时间（旧到新）
  /// * [2] 更新时间（新到旧）
  /// * [3] 更新时间（旧到新）
  Map<int, String> sorts = {
    0: "订阅时间 ↓".i18n,
    1: "订阅时间 ↑".i18n,
    2: "更新时间 ↓".i18n,
    3: "更新时间 ↑".i18n,
  };
  late var sort = Signal(AppSettingsService.instance.subscribeSort.value);

  void setSort(int value) {
    if (sort.value == value) {
      return;
    }
    sort.value = value;
    AppSettingsService.instance.setSubscribeSort(value);
    refreshData();
  }

  @override
  Future loadData() async {
    if (isClosed || loadding) return;
    final request = generation;
    await super.loadData();
    if (request != generation || isClosed || sort.value == 0) {
      return;
    }
    var guard = 0;
    while (canLoadMore.value && list.length < 500 && guard++ < 25) {
      await super.loadData();
      if (request != generation || isClosed) return;
    }
    canLoadMore.value = false;
    applySort();
  }

  void applySort() {
    switch (sort.value) {
      case 1:
        // 介面預設是新到舊，反轉即為舊到新
        list.value = list.reversed.toList();
        return;
      case 2:
        list.sort(
          (a, b) => (b.lastUpdateChapterId ?? 0).compareTo(
            a.lastUpdateChapterId ?? 0,
          ),
        );
        break;
      case 3:
        list.sort(
          (a, b) => (a.lastUpdateChapterId ?? 0).compareTo(
            b.lastUpdateChapterId ?? 0,
          ),
        );
        break;
      default:
        return;
    }
    list.set(list.peek(), force: true);
  }

  @override
  Future<List<UserSubscribeNovelModel>> getData(int page, int pageSize) async {
    var ls = await request.novelSubscribes(
      subType: type.value,
      letter: letter.value,
      page: page - 1,
    );
    UserService.instance.subscribedNovelIds.addAll(ls.map((e) => e.id));
    return ls;
  }

  var editMode = Signal(false);
  void cancelEdit() {
    for (var item in list) {
      item.isChecked.value = false;
    }
    editMode.value = false;
  }

  void cancelSub() async {
    var ids = list.where((x) => x.isChecked.value).map((e) => e.id).toList();
    if (ids.isEmpty) {
      cancelEdit();
      return;
    }
    if (await UserService.instance.cancelSubscribe(
          ids,
          AppConstant.kTypeNovel,
        ) &&
        !isClosed) {
      cancelEdit();
      easyRefreshController.callRefresh();
    }
  }
}
