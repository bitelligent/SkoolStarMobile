import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/utils/validators.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/data/models/user_model.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/data/repositories/user_repository.dart';
import 'package:skoolzstar/features/profile/cubit/profile_cubit.dart';
import 'package:skoolzstar/features/profile/cubit/profile_state.dart';
import 'package:skoolzstar/features/profile/view/profile_screen.dart';

import '../../helpers/fakes.dart';

class _Users implements UserRepository {
  Object? refusal;
  int saves = 0;

  static const user = UserModel(
    id: '3',
    firstName: 'Tahir',
    lastName: 'Mughal',
    email: 't@example.com',
  );

  @override
  Future<UserModel> getCurrentUser() async => user;

  @override
  Future<UserModel> updateProfile({
    required String firstName,
    required String lastName,
    String? currentPassword,
    String? newPassword,
  }) async {
    saves++;
    if (refusal case final e?) throw e;
    return user.copyWith(firstName: firstName, lastName: lastName);
  }
}

void main() {
  group('server refusals', () {
    Future<ProfileLoaded> refusedWith(Object refusal) async {
      final cubit = ProfileCubit(_Users()..refusal = refusal);
      addTearDown(cubit.close);
      await cubit.load();
      cubit
        ..toggleChangePassword(true)
        ..setCurrentPassword('oldpass1')
        ..setNewPassword('newpass1')
        ..setConfirmPassword('newpass1');
      expect(await cubit.save(), isFalse);
      return cubit.state as ProfileLoaded;
    }

    test('a wrong current password is flagged at its field', () async {
      for (final e in const [
        ValidationException(
          'Incorrect password.',
          fieldErrors: {
            'PasswordMismatch': ['Incorrect password.'],
          },
        ),
        ValidationException('Incorrect password.'),
      ]) {
        final s = await refusedWith(e);
        expect(
          s.errorOf(ProfileField.currentPassword),
          'Your current password is incorrect.',
        );
        expect(s.errorMessage, isNull);
      }
    });

    test('every broken password rule is listed at the new password', () async {
      final s = await refusedWith(
        const ValidationException(
          'Needs a digit.',
          fieldErrors: {
            'PasswordRequiresDigit': ['Needs a digit.'],
            'PasswordRequiresUpper': ['Needs an uppercase letter.'],
          },
        ),
      );
      expect(
        s.errorOf(ProfileField.newPassword),
        'Needs a digit.\nNeeds an uppercase letter.',
      );
    });

    test('other failures are shown as a general message', () async {
      final s = await refusedWith(const NetworkException());
      expect(s.serverErrors, isEmpty);
      expect(s.errorMessage, isNotEmpty);
    });

    test('typing in the field clears what the server said', () async {
      final cubit = ProfileCubit(
        _Users()
          ..refusal = const ValidationException(
            'Too long.',
            fieldErrors: {
              'FirstName': ['Too long.'],
            },
          ),
      );
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.save();
      String? error() =>
          (cubit.state as ProfileLoaded).errorOf(ProfileField.firstName);
      expect(error(), 'Too long.');
      cubit.setFirstName('Tah');
      expect(error(), isNull);
    });
  });

  test('email check', () {
    expect(Validators.email(' '), 'Enter your email');
    for (final bad in ['a', 'a@', '@b.com', 'a@b', 'a b@c.com', 'a@b..com']) {
      expect(Validators.email(bad), isNotNull, reason: bad);
    }
    for (final ok in [' a@b.com ', 'x.y+z@mail.school.edu.pk']) {
      expect(Validators.email(ok), isNull, reason: ok);
    }
  });

  testWidgets('Save explains each problem; the version is at the bottom', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'SkoolzStar',
      packageName: 'x',
      version: '1.2.3',
      buildNumber: '4',
      buildSignature: '',
    );
    tester.view
      ..physicalSize = const Size(400, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final users = _Users();
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: FakeAuthRepository()),
          RepositoryProvider<UserRepository>.value(value: users),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Version 1.2.3'), findsOneWidget);
    expect(find.text('About'), findsNothing);
    expect(find.text('Help centre'), findsNothing);
    // At the end of the 1400 px screen, not right under Log out.
    expect(
      tester.getBottomLeft(find.text('Version 1.2.3')).dy,
      greaterThan(1370),
    );

    await tester.tap(find.byIcon(Icons.edit_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Version 1.2.3'), findsNothing);
    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your first name.'), findsOneWidget);
    expect(find.text('Enter your current password.'), findsOneWidget);
    expect(find.text('Enter a new password.'), findsOneWidget);
    expect(find.text('Enter the new password again.'), findsOneWidget);
    expect(users.saves, 0);
  });
}
