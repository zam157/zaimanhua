import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const upstreamRepo = 'funkeyyou/zaimanhua';

void registerUpstreamLicense() {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('LICENSE');
    yield LicenseEntryWithLineBreaks(const [upstreamRepo],
        '再漫画X is a fork of https://github.com/$upstreamRepo\n\n$license');
  });
}
