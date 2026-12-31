import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/requests/user_request.dart';
import 'package:zai_x/services/user_service.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:zai_x/app/i18n.dart';

class UserLoginController {
  final TextEditingController userNameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final UserRequest userRequest = UserRequest();
  var loadding = Signal(false);
  void dispose() {
    userNameController.dispose();
    passwordController.dispose();
  }

  Future<bool> login() async {
    if (loadding.value) return false;
    if (userNameController.text.isEmpty) {
      SmartDialog.showToast("请输入用户名".i18n);
      return false;
    }
    if (passwordController.text.isEmpty) {
      SmartDialog.showToast("请输入密码".i18n);
      return false;
    }
    try {
      loadding.value = true;
      var data = await userRequest.login(
        nickname: userNameController.text,
        password: passwordController.text,
      );
      UserService.instance.setAuthInfo(data);

      return true;
    } catch (e) {
      SmartDialog.showToast(e.toString());
      return false;
    } finally {
      loadding.value = false;
    }
  }
}
