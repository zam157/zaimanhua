import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/user/login/user_login_controller.dart';

class UserLoginDialog extends StatefulWidget {
  const UserLoginDialog({super.key});
  @override
  State<UserLoginDialog> createState() => _UserLoginDialogState();
}

class _UserLoginDialogState extends State<UserLoginDialog> {
  final controller = UserLoginController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final success = await controller.login();
    if (mounted && success && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, true);
    }
  }

  final _visible = false.obs;

  @override
  Widget build(BuildContext context) => MaterialRegion(
      transparent: true,
      child: Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: AutofillGroup(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    Row(children: [
                      Expanded(
                          child: Builder(
                              builder: (context) => Text('登录'.i18n,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall))),
                      IconButton(
                          tooltip: '关闭'.i18n,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close))
                    ]),
                    const SizedBox(height: 20),
                    TextField(
                        controller: controller.userNameController,
                        autofocus: true,
                        autofillHints: const [AutofillHints.username],
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                            labelText: '用户名/手机号'.i18n,
                            filled: true,
                            prefixIcon: const Icon(Icons.person_outline))),
                    const SizedBox(height: 16),
                    Obx(() => TextField(
                        controller: controller.passwordController,
                        obscureText: !_visible.value,
                        autofillHints: const [AutofillHints.password],
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                            labelText: '密码'.i18n,
                            filled: true,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                                tooltip:
                                    (_visible.value ? '隐藏密码' : '显示密码').i18n,
                                onPressed: _visible.toggle,
                                icon: Icon(_visible.value
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined))),
                        onSubmitted: (_) => _login())),
                    const SizedBox(height: 24),
                    Obx(() => FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 52)),
                        onPressed: controller.loadding.value ? null : _login,
                        child: controller.loadding.value
                            ? const SizedBox.square(
                                dimension: 22,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : Text('登录'.i18n)))
                  ])))));
}
