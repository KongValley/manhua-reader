import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manhua_reader/app.dart';
import 'package:manhua_reader/screens/about_screen.dart';
import 'package:manhua_reader/services/app_paths.dart';
import 'package:manhua_reader/services/library_repository.dart';
import 'package:manhua_reader/theme/app_theme.dart';
import 'package:manhua_reader/widgets/book_cover.dart';

Future<LibraryRepository> _createEmptyRepository(WidgetTester tester) async {
  late Directory temp;
  late LibraryRepository repository;
  await tester.runAsync(() async {
    temp = await Directory.systemTemp.createTemp('manhua_about_ui_');
    final paths = await AppPaths.create(temp);
    await paths.libraryFile.writeAsString(
      jsonEncode({
        'version': 5,
        'settings': <String, Object?>{},
        'library': {'view': 'grid', 'sort': 'recentRead'},
        'books': <Object?>[],
      }),
    );
    repository = LibraryRepository(paths);
    await repository.load();
  });
  addTearDown(() async {
    await tester.runAsync(() async {
      await repository.flush();
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });
  });
  return repository;
}

void main() {
  testWidgets(
    'opens AboutScreen from library menu, copies links, and handles Esc/back',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              final args = call.arguments as Map<dynamic, dynamic>;
              copiedText = args['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final repository = await _createEmptyRepository(tester);
      await tester.pumpWidget(ManhuaApp(repository: repository));
      await tester.pumpAndSettle();

      // Open About page from the header menu.
      await tester.tap(find.byTooltip('更多'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('关于漫阅'));
      await tester.pumpAndSettle();

      expect(find.text('关于漫阅'), findsOneWidget);
      expect(find.byKey(const Key('img_github_avatar')), findsOneWidget);
      expect(find.text('大鹏'), findsOneWidget);
      expect(find.text('@KongValley'), findsOneWidget);
      expect(find.text("console.log('Hello World!');"), findsOneWidget);
      expect(find.text('Ningbo, Zhejiang, China'), findsOneWidget);
      expect(find.text('64 个公开仓库'), findsOneWidget);
      expect(find.text('https://github.com/KongValley'), findsWidgets);
      expect(
        find.text('https://github.com/KongValley/manhua-reader'),
        findsOneWidget,
      );
      expect(find.text('漫阅 · Manhua Reader'), findsOneWidget);
      expect(find.text('当前版本 v1.10.0'), findsOneWidget);
      expect(find.byType(AppLogo), findsOneWidget);

      // Copying GitHub profile URL shows SnackBar; first Esc clears it, second Esc pops.
      await tester.tap(find.byKey(const Key('btn_copy_github_profile')));
      await tester.pumpAndSettle();
      expect(copiedText, 'https://github.com/KongValley');
      expect(find.byType(SnackBar), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('@KongValley'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('@KongValley'), findsNothing);
      expect(find.byTooltip('更多'), findsOneWidget);

      // Re-open AboutScreen and verify Android back closes SnackBar before popping.
      await tester.tap(find.byTooltip('更多'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('关于漫阅'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_copy_repo_link')));
      await tester.tap(find.byKey(const Key('btn_copy_repo_link')));
      await tester.pumpAndSettle();
      expect(copiedText, 'https://github.com/KongValley/manhua-reader');
      expect(find.byType(SnackBar), findsOneWidget);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('@KongValley'), findsOneWidget);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('@KongValley'), findsNothing);
      expect(find.byTooltip('更多'), findsOneWidget);
    },
  );

  testWidgets(
    'AboutScreen launches external URLs and falls back to clipboard copy on failure',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              final args = call.arguments as Map<dynamic, dynamic>;
              copiedText = args['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      Uri? launchedUri;
      var shouldSucceed = true;
      var shouldThrow = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: AboutScreen(
            onOpenUrl: (uri) async {
              launchedUri = uri;
              if (shouldThrow) throw StateError('launch failed');
              return shouldSucceed;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_open_github_profile')));
      await tester.pumpAndSettle();
      expect(launchedUri.toString(), 'https://github.com/KongValley');
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(find.byKey(const Key('tile_open_repo')));
      await tester.pumpAndSettle();
      expect(
        launchedUri.toString(),
        'https://github.com/KongValley/manhua-reader',
      );
      expect(find.byType(SnackBar), findsNothing);

      shouldSucceed = false;
      copiedText = null;
      await tester.tap(find.byKey(const Key('btn_open_github_profile')));
      await tester.pumpAndSettle();
      expect(copiedText, 'https://github.com/KongValley');
      expect(find.byType(SnackBar), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      shouldThrow = true;
      copiedText = null;
      await tester.tap(find.byKey(const Key('tile_open_repo')));
      await tester.pumpAndSettle();
      expect(copiedText, 'https://github.com/KongValley/manhua-reader');
      expect(find.byType(SnackBar), findsOneWidget);
    },
  );
}
