import 'package:signals_flutter/signals_flutter.dart';
import 'package:zai_x/app/controller/base_controller.dart';

/// Use the same keys as the queue so identical chapter IDs in different
/// novel volumes stay independent.
abstract class ChapterSelection<V, C> extends BaseController {
  final volumes = ListSignal<V>([]);
  final _selected = Signal<Set<String>>({});

  String get title;
  Set<String> get downloadIds;
  String volumeName(V volume);
  List<C> chapters(V volume);
  String chapterName(C chapter);
  String taskId(V volume, C chapter);
  bool locked(C chapter) => false;
  void enqueue(V volume, C chapter);
  void toDownloadManage();
  Future<void> loadDetail({bool refreshing = false});

  @override
  void onInit() {
    super.onInit();
    loadDetail();
  }

  bool existing(V volume, C chapter) =>
      downloadIds.contains(taskId(volume, chapter));
  bool available(V volume, C chapter) =>
      !locked(chapter) && !existing(volume, chapter);
  bool selected(V volume, C chapter) =>
      _selected.value.contains(taskId(volume, chapter)) &&
      available(volume, chapter);

  Iterable<String> availableIds(V volume) =>
      chapters(volume)
          .where((chapter) => available(volume, chapter))
          .map((chapter) => taskId(volume, chapter));

  Set<String> get allIds => volumes.expand(availableIds).toSet();
  int countSelected(Iterable<String> ids) =>
      ids.where(_selected.value.contains).length;

  void updateSelection(Iterable<String> ids, bool select) {
    final next = _selected.value.toSet();
    if (select) {
      next.addAll(ids);
    } else {
      next.removeAll(ids);
    }
    _selected.value = next;
  }

  void replaceVolumes(List<V> items) {
    volumes.value = items;
    _selected.value = _selected.value.intersection(allIds);
  }

  void toggle(V volume, C chapter) {
    if (!available(volume, chapter)) return;
    updateSelection([taskId(volume, chapter)], !selected(volume, chapter));
  }

  int startDownload() {
    final pending = <String, (V, C)>{};
    for (final volume in volumes) {
      for (final chapter in chapters(volume)) {
        if (selected(volume, chapter)) {
          pending.putIfAbsent(taskId(volume, chapter), () => (volume, chapter));
        }
      }
    }
    for (final id in _selected.value) {
      final item = pending[id];
      if (item != null) enqueue(item.$1, item.$2);
    }
    _selected.value = {};
    return pending.length;
  }
}
