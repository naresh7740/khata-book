
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bizkhata/main.dart';
import 'package:bizkhata/providers/app_provider.dart';
import 'package:bizkhata/ui/screens/splash_screen.dart';
import 'package:bizkhata/ui/screens/login_screen.dart';

class TestAppProvider extends AppProvider {
  @override
  Future<void> initialize() async {}
}

void main() {
  testWidgets('BizKhata startup and login screen test',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>(
        create: (_) => TestAppProvider(),
        child: const BizKhataApp(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
