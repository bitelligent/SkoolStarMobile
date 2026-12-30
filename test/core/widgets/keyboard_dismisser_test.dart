import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/core/widgets/app_form_field.dart';
import 'package:skoolzstar/core/widgets/app_sheet.dart';
import 'package:skoolzstar/core/widgets/keyboard_dismisser.dart';

void main() {
  late TextEditingController text;
  setUp(() => text = TextEditingController());
  tearDown(() => text.dispose());

  Widget app(Widget body) => MaterialApp(
    navigatorObservers: [KeyboardDismissObserver()],
    builder: (_, child) => KeyboardDismisser(child: child!),
    home: Scaffold(body: body),
  );

  testWidgets('tapping empty space closes the keyboard', (tester) async {
    await tester.pumpWidget(
      app(
        Column(
          children: [
            AppTextField(controller: text),
            const SizedBox(height: 100, child: Text('blank')),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.text('blank'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('tapping the field again keeps the keyboard', (tester) async {
    await tester.pumpWidget(app(AppTextField(controller: text)));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('buttons still get their tap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        Column(
          children: [
            AppTextField(controller: text),
            TextButton(onPressed: () => taps++, child: const Text('Go')),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.tap(find.text('Go'));
    expect(taps, 1);
  });

  testWidgets('works inside a bottom sheet, which stays open', (tester) async {
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSheet<void>(
              context,
              title: 'Sheet title',
              isScrollControlled: true,
              builder: (_) => AppTextField(controller: text),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.text('Sheet title'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('Sheet title'), findsOneWidget);
  });

  testWidgets('the keyboard stays closed after a dialog', (tester) async {
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => Column(
            children: [
              AppTextField(controller: text),
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                ),
                child: const Text('Open'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('a field that autofocuses in a sheet still does', (tester) async {
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSheet<void>(
              context,
              title: 'Sheet',
              isScrollControlled: true,
              builder: (_) => AppSearchField(
                hint: 'Find',
                autofocus: true,
                onChanged: (_) {},
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
  });
}
