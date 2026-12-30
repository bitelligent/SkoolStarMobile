import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/features/auth/cubit/code_login_cubit.dart';
import 'package:skoolzstar/features/auth/view/login_screen.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  late FakeAuthRepository repo;
  setUp(() => repo = FakeAuthRepository());

  group('cubit', () {
    late DateTime now;
    late CodeLoginCubit cubit;

    setUp(() {
      now = DateTime(2026);
      cubit = CodeLoginCubit(repo, now: () => now);
      addTearDown(cubit.close);
    });

    test('resend waits 30 s by the clock, then sends again', () async {
      await cubit.requestCode(' a@b.com ');
      expect(cubit.state.email, 'a@b.com');
      expect(cubit.state.resendIn, 30);

      now = now.add(const Duration(seconds: 29));
      await cubit.resend();
      expect(repo.codeRequests, hasLength(1));

      now = now.add(const Duration(seconds: 1));
      await cubit.resend();
      expect(repo.codeRequests, ['a@b.com', 'a@b.com']);
      expect(cubit.state.codesSent, 2);
      expect(cubit.state.resendIn, 30);
    });

    test('going back and asking again reuses the recent code', () async {
      await cubit.requestCode('a@b.com');
      cubit.back();
      expect(cubit.state.email, isNull);

      await cubit.requestCode('A@b.com');
      expect(cubit.state.email, isNotNull);
      expect(repo.codeRequests, hasLength(1));

      cubit.back();
      await cubit.requestCode('other@b.com');
      expect(repo.codeRequests, ['a@b.com', 'other@b.com']);
    });

    const requestErrors = <(ApiException, String)>[
      (UnauthorizedException(), 'locked'),
      (UnknownApiException('x', statusCode: 429), 'Too many code requests'),
      (ServerException('x', 502), "couldn't send"),
      (ForbiddenException('x', 'EMAIL_NOT_VERIFIED'), 'verified'),
      (ForbiddenException('x', 'CLIENT_INACTIVE'), 'inactive'),
      (ForbiddenException('x', 'INSTITUTE_INACTIVE'), 'inactive'),
      (ValidationException('Invalid email', statusCode: 400), 'Invalid email'),
    ];
    for (final (error, text) in requestErrors) {
      test('request failure ${error.statusCode} says "$text"', () async {
        repo.codeError = error;
        await cubit.requestCode('a@b.com');
        expect(cubit.state.email, isNull);
        expect(cubit.state.isBusy, isFalse);
        expect(cubit.state.error, contains(text));
      });
    }

    const verifyErrors = <(ApiException, String)>[
      (UnauthorizedException(), 'incorrect or has expired'),
      (UnknownApiException('x', statusCode: 429), 'request a new code'),
    ];
    for (final (error, text) in verifyErrors) {
      test('verify failure ${error.statusCode} says "$text"', () async {
        await cubit.requestCode('a@b.com');
        repo.codeError = error;
        await cubit.verify('123456');
        expect(cubit.state.email, 'a@b.com');
        expect(cubit.state.isBusy, isFalse);
        expect(cubit.state.error, contains(text));
      });
    }
  });

  group('screen', () {
    Future<void> open(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        RepositoryProvider<AuthRepository>.value(
          value: repo,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> tap(WidgetTester tester, String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pump();
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('email only, then code, signs in', (tester) async {
      await open(tester);

      await tap(tester, 'Email me a sign-in code');
      expect(find.text('Enter your email'), findsOneWidget);
      expect(find.text('Enter your password'), findsNothing);
      expect(repo.codeRequests, isEmpty);

      await tester.enterText(find.byType(TextFormField).first, 'a@b.com');
      await tap(tester, 'Email me a sign-in code');
      expect(repo.codeRequests, ['a@b.com']);
      expect(find.textContaining('Resend code in'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '12345');
      await tap(tester, 'Sign in');
      expect(find.text('Enter the 6-digit code'), findsOneWidget);
      expect(repo.codeLogins, isEmpty);

      // Pasted with a space, as some mail apps copy it.
      await tester.enterText(find.byType(TextFormField), '123 456');
      await tap(tester, 'Sign in');
      expect(repo.codeLogins, ['a@b.com:123456']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('system back returns to the password form', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextFormField).first, 'a@b.com');
      await tap(tester, 'Email me a sign-in code');
      expect(find.text('Password'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('a@b.com'), findsOneWidget);
    });

    testWidgets('a wrong code shows an error and stays put', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextFormField).first, 'a@b.com');
      await tap(tester, 'Email me a sign-in code');
      repo.codeError = const UnauthorizedException();
      await tester.enterText(find.byType(TextFormField), '000000');
      await tap(tester, 'Sign in');
      expect(find.textContaining('incorrect or has expired'), findsOneWidget);
      expect(find.text('Sign-in code'), findsOneWidget);
    });
  });
}
