import 'package:signals_flutter/signals_flutter.dart';
import 'package:hive/hive.dart';
part 'local_favorite_adapter.dart';

class LocalFavorite {
  LocalFavorite({
    required this.id,
    required this.objId,
    required this.title,
    required this.cover,
    required this.type,
    required this.updateTime,
  });

  String id;

  String get hiveId => "${type}_$objId";

  int objId;

  String title;

  String cover;

  /// 类型，对应app_constant，漫画或小说
  int type;

  DateTime updateTime;

  //是否被选中
  Signal<bool> isChecked = Signal(false);
}
