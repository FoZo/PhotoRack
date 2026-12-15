import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/features/shell.dart';

/// Two tabs like the app: home (0) and More (1) with a list and a detail page.
GoRouter _router() => GoRouter(
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => TabBackScope(
        shell: shell,
        homeBranch: 0,
        child: Scaffold(
          body: shell,
          bottomNavigationBar: Row(
            children: [
              TextButton(onPressed: () => shell.goBranch(0), child: const Text('tab-home')),
              TextButton(onPressed: () => shell.goBranch(1), child: const Text('tab-more')),
            ],
          ),
        ),
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (c, _) => TextButton(onPressed: () => c.push('/home/detail'), child: const Text('home')),
              routes: [GoRoute(path: 'detail', builder: (_, _) => const Text('home detail'))],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/more',
              builder: (c, _) => TextButton(onPressed: () => c.push('/more/people'), child: const Text('more')),
              routes: [
                GoRoute(
                  path: 'people',
                  builder: (c, _) => TextButton(onPressed: () => c.push('/more/people/1'), child: const Text('people')),
                  routes: [
                    GoRoute(
                      path: ':id',
                      // Like a photo opened from a person: the viewer is pushed above the tabs.
                      builder: (c, _) => TextButton(
                        onPressed: () => Navigator.of(c, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => const Text('viewer'))),
                        child: const Text('person'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);

void main() {
  late List<MethodCall> calls;
  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      calls.add(c);
      return null;
    });
  });

  bool exited() => calls.any((c) => c.method == 'SystemNavigator.pop');
  bool? handlesBack() =>
      calls.lastWhere((c) => c.method == 'SystemNavigator.setFrameworkHandlesBack', orElse: () => const MethodCall('none')).arguments as bool?;

  Future<void> back(WidgetTester t) async {
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
  }

  testWidgets('back closes screens of the current tab, then goes home, then leaves', (t) async {
    // Flutter only tells Android whether it wants back while the app is running.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpWidget(
      MaterialApp.router(
        routerConfig: _router(),
        theme: ThemeData(pageTransitionsTheme: appPageTransitions),
      ),
    );
    await t.tap(find.text('tab-more'));
    await t.pumpAndSettle();
    await t.tap(find.text('more'));
    await t.pumpAndSettle();
    await t.tap(find.text('people'));
    await t.pumpAndSettle();
    expect(find.text('person'), findsOneWidget);

    // Switch tabs away and back: Android must still send back to the app.
    await t.tap(find.text('tab-home'));
    await t.pumpAndSettle();
    expect(handlesBack(), isTrue);
    await t.tap(find.text('tab-more'));
    await t.pumpAndSettle();
    expect(handlesBack(), isTrue);

    // Open and close a photo: the root navigator then reports that it has nothing left to close,
    // and before the fix Android closed the app on the next back.
    await t.tap(find.text('person'));
    await t.pumpAndSettle();
    expect(find.text('viewer'), findsOneWidget);
    await back(t);
    expect(find.text('person'), findsOneWidget);
    expect(handlesBack(), isTrue);

    await back(t);
    expect(find.text('people'), findsOneWidget);
    await back(t);
    expect(find.text('more'), findsOneWidget);
    await back(t);
    expect(find.text('home'), findsOneWidget);
    expect(exited(), isFalse);
    expect(handlesBack(), isTrue);
    await back(t);
    expect(exited(), isTrue);
  });

  testWidgets('a back swipe closes only the screen of the visible tab', (t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpWidget(
      MaterialApp.router(
        routerConfig: _router(),
        theme: ThemeData(pageTransitionsTheme: appPageTransitions),
      ),
    );
    // A screen stays open in the home tab while the user goes to a person in More.
    await t.tap(find.text('home'));
    await t.pumpAndSettle();
    expect(find.text('home detail'), findsOneWidget);
    await t.tap(find.text('tab-more'));
    await t.pumpAndSettle();
    await t.tap(find.text('more'));
    await t.pumpAndSettle();
    await t.tap(find.text('people'));
    await t.pumpAndSettle();
    expect(find.text('person'), findsOneWidget);

    Future<void> gesture(String method, [Object? args]) async {
      await t.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.backGesture.name,
        SystemChannels.backGesture.codec.encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );
    }

    await gesture('startBackGesture', <String, Object?>{
      'touchOffset': <double>[5, 300],
      'progress': 0.0,
      'swipeEdge': 0,
    });
    await gesture('updateBackGestureProgress', <String, Object?>{
      'touchOffset': <double>[200, 300],
      'progress': 0.6,
      'swipeEdge': 0,
    });
    await gesture('commitBackGesture');
    await t.pumpAndSettle();
    expect(find.text('people'), findsOneWidget);

    await t.tap(find.text('tab-home'));
    await t.pumpAndSettle();
    expect(find.text('home detail'), findsOneWidget, reason: 'the hidden tab must keep its screen');
  });
}
