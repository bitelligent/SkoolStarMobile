import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/data/repositories/chat_repository.dart';
import 'package:skoolzstar/features/chat/view/direct_chat_screen.dart';
import 'package:skoolzstar/features/chat/widgets/feedback_composer.dart';

import 'chat_fakes.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(402, 874)
      ..devicePixelRatio = 1
      ..padding = const FakeViewPadding(top: 62, bottom: 34)
      ..viewPadding = const FakeViewPadding(top: 62, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepositoryProvider<ChatRepository>.value(
        value: FakeChatRepository(
          messages: [for (var i = 0; i < 30; i++) dm('$i', 'message $i')],
        ),
        child: const MaterialApp(home: DirectChatScreen(threadId: 'dm_1')),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the composer stays above the home indicator', (tester) async {
    await open(tester);
    expect(
      tester.getRect(find.byType(FeedbackComposer)).bottom,
      lessThanOrEqualTo(874 - 34),
    );
  });

  testWidgets('the newest message stays visible as the keyboard opens', (
    tester,
  ) async {
    await open(tester);
    for (final inset in [60.0, 160.0, 260.0, 336.0]) {
      tester.view
        ..padding = const FakeViewPadding(top: 62)
        ..viewInsets = FakeViewPadding(bottom: inset);
      await tester.pump();
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final composer = tester.getRect(find.byType(FeedbackComposer));
    expect(composer.bottom, lessThanOrEqualTo(874 - 336));
    expect(
      tester.getRect(find.text('message 29')).bottom,
      lessThanOrEqualTo(composer.top),
    );
  });
}
