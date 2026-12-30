import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skoolzstar/data/datasources/local_json_data_source.dart';
import 'package:skoolzstar/data/repositories/chat_repository.dart';
import 'package:skoolzstar/data/repositories/mock_chat_repository.dart';
import 'package:skoolzstar/features/chat/chat_perspective.dart';
import 'package:skoolzstar/features/chat/view/direct_chat_screen.dart';
import 'package:skoolzstar/features/chat/view/feedback_chat_screen.dart';
import 'package:skoolzstar/features/chat/widgets/feedback_composer.dart';

import '../../helpers/test_fonts.dart';

/// Reads the bundled JSON straight from disk: asset-bundle futures do not
/// complete under the widget-test clock.
class _FileJsonDataSource implements JsonDataSource {
  const _FileJsonDataSource();

  @override
  Future<Map<String, dynamic>> readJsonObject(String assetPath) async =>
      jsonDecode(File(assetPath).readAsStringSync()) as Map<String, dynamic>;

  @override
  Future<List<dynamic>> readJsonArray(String assetPath) async =>
      jsonDecode(File(assetPath).readAsStringSync()) as List<dynamic>;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Widget _app(ChatPerspective perspective, Widget child) {
  return MaterialApp(
    home: RepositoryProvider<ChatRepository>(
      create: (_) => MockChatRepository(
        const _FileJsonDataSource(),
        assetPath: perspective.isParent
            ? 'assets/json/parent_chats.json'
            : 'assets/json/chats.json',
      ),
      child: ChatPerspectiveScope(perspective: perspective, child: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  group('parent perspective', () {
    testWidgets(
      'feedback thread opens, reads as a parent, hides teacher tools',
      (tester) async {
        await tester.pumpWidget(
          _app(
            ChatPerspective.parent,
            const FeedbackChatScreen(threadId: 'pfb_01'),
          ),
        );
        await _settle(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('Mr. Tahir Mughal'), findsWidgets);
        // Parents can't start threads or manage them.
        expect(find.text('New feedback'), findsNothing);
        expect(find.byIcon(Icons.more_vert_rounded), findsNothing);
        // They can answer the teacher.
        expect(find.text('English — needs attention'), findsOneWidget);
      },
    );

    testWidgets('direct thread opens and shows the conversation', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          ChatPerspective.parent,
          const DirectChatScreen(threadId: 'po2o_02'),
        ),
      );
      await _settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.textContaining('extra practice sheet'), findsOneWidget);
      expect(
        find.textContaining('Thank you, I will make sure'),
        findsOneWidget,
      );
    });

    test('replying as a parent stores a parent message', () async {
      final repo = MockChatRepository(
        const _FileJsonDataSource(),
        assetPath: 'assets/json/parent_chats.json',
      );
      final sent = await repo.sendDirectMessage(
        threadId: 'po2o_02',
        content: 'Hello',
        fromTeacher: ChatPerspective.parent.sendsAsTeacher,
      );
      expect(sent.fromTeacher, isFalse); // a parent message
      expect(
        ChatPerspective.parent.isMine(fromTeacher: sent.fromTeacher),
        isTrue,
      );
    });
  });

  group('teacher perspective is unchanged', () {
    testWidgets('reply box stays above the keyboard after sending', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(1206, 2622);
      tester.view.devicePixelRatio = 3;
      await tester.pumpWidget(
        _app(
          ChatPerspective.teacher,
          const FeedbackChatScreen(threadId: 'fb_01'),
        ),
      );
      await _settle(tester);
      final composer = find.byType(FeedbackComposer);
      if (composer.evaluate().isEmpty) {
        await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded).first);
        await _settle(tester);
      }
      final field = find.descendant(
        of: composer.first,
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(field);
      await tester.tap(field);
      tester.view.viewInsets = const FakeViewPadding(bottom: 1000);
      await _settle(tester);
      final keyboardTop =
          (tester.view.physicalSize.height - 1000) /
          tester.view.devicePixelRatio;
      for (var i = 0; i < 3; i++) {
        await tester.enterText(field, 'Line one\nline two\nline three $i');
        await _settle(tester);
        await tester.tap(
          find.descendant(
            of: composer.first,
            matching: find.byIcon(Icons.send_rounded),
          ),
        );
        await _settle(tester);
        await _settle(tester);
        expect(
          tester.getRect(composer.first).bottom,
          lessThanOrEqualTo(keyboardTop + 0.5),
        );
      }
    });

    testWidgets('feedback thread still offers New feedback', (tester) async {
      await tester.pumpWidget(
        _app(
          ChatPerspective.teacher,
          const FeedbackChatScreen(threadId: 'fb_01'),
        ),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('New feedback'), findsOneWidget);
      expect(find.byIcon(Icons.more_vert_rounded), findsWidgets);
    });

    testWidgets('New feedback hides while typing: it covered Send', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          ChatPerspective.teacher,
          const FeedbackChatScreen(threadId: 'fb_01'),
        ),
      );
      await _settle(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await _settle(tester);
      expect(find.text('New feedback'), findsNothing);
      tester.view.viewInsets = FakeViewPadding.zero;
      await _settle(tester);
      expect(find.text('New feedback'), findsOneWidget);
    });
  });

  test('perspective helpers', () {
    expect(ChatPerspective.parent.isMine(fromTeacher: false), isTrue);
    expect(ChatPerspective.parent.isMine(fromTeacher: true), isFalse);
    expect(ChatPerspective.teacher.isMine(fromTeacher: true), isTrue);
    expect(ChatPerspective.parent.canStartFeedback, isFalse);
    expect(ChatPerspective.teacher.canManageTopics, isTrue);
    expect(ChatPerspective.parent.feedbackRouteName, 'parentFeedbackChat');
    expect(ChatPerspective.teacher.directRouteName, 'directChat');
  });
}
