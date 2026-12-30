import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/data/models/chat_thread.dart';
import 'package:skoolzstar/features/chat/widgets/chat_thread_tile.dart';

void main() {
  testWidgets('the preview shows the text after a line break', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatThreadTile(
            thread: ChatThread(
              id: '1',
              name: 'Tahir',
              role: 'Teacher',
              lastMessage: 'How the session went:\nVery well\n',
              category: ChatCategory.feedback,
              lastMessageAt: DateTime(2026, 12, 29),
            ),
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text('How the session went: Very well'), findsOneWidget);
  });
}
