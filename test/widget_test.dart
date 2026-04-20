import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scy_mobile/core/app_state.dart';
import 'package:scy_mobile/core/router.dart';
import 'package:scy_mobile/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const secureChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (call) async {
      if (call.method == 'readAll') return <String, String>{};
      return null;
    });
  });

  testWidgets('应用启动后进入登录页', (tester) async {
    final container = ProviderContainer();
    await container.read(appStateProvider).loadFromStorage();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ScyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('五位一体'), findsOneWidget);
    expect(find.text('登录'), findsWidgets);
    expect(find.text('记住密码'), findsOneWidget);
    expect(find.text('登录配置'), findsOneWidget);
  });

  test('路由总数 = 97(2 认证 + 3 shell + 92 模块)', () {
    // shell: /home /workbench /my = 3;auth: /login /login_set = 2
    expect(moduleRouteCount + 3 + 2, 97);
  });
}
