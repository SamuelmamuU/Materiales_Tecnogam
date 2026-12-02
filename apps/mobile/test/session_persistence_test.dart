import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/data/sources/api_config.dart';
import 'package:mobile/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Persistencia de Sesión Móvil', () {
    test('hasActiveSession retorna false sin credenciales guardadas', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await ApiConfig.instance.hasActiveSession(), isFalse);
    });

    test('hasActiveSession retorna true cuando hay token y usuario guardados y false tras clearAuth', () async {
      SharedPreferences.setMockInitialValues({
        'user': '{"id":"u1","nombre":"Ana Torres","rol":"supervisor"}',
      });
      await ApiConfig.instance.setTokens('access-abc', 'refresh-xyz');

      expect(await ApiConfig.instance.hasActiveSession(), isTrue);
      expect(await ApiConfig.instance.getAccessToken(), 'access-abc');
      expect(await ApiConfig.instance.getRefreshToken(), 'refresh-xyz');

      await ApiConfig.instance.clearAuth();
      expect(await ApiConfig.instance.hasActiveSession(), isFalse);
      expect(await ApiConfig.instance.getAccessToken(), isNull);
      expect(await ApiConfig.instance.getRefreshToken(), isNull);
    });

    testWidgets('MyApp abre LoginScreen cuando isAuthenticated=false y DashboardScreen cuando isAuthenticated=true', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        'accessToken': 'token-123',
        'refreshToken': 'refresh-456',
        'user': '{"id":"u1","nombre":"Ana Torres","rol":"supervisor"}',
      });

      final onError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        if (details.exception.toString().contains('overflowed')) {
          return;
        }
        onError?.call(details);
      };

      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterError.onError = onError;
      });

      await tester.pumpWidget(const MyApp(isAuthenticated: false));
      expect(find.text('Entrar'), findsOneWidget);

      await tester.pumpWidget(const MyApp(isAuthenticated: true));
      await tester.pump();
      expect(find.text('Tecnogam Móvil'), findsOneWidget);
      expect(find.text('Entrar'), findsNothing);
    });
  });
}
