import 'package:degreemate/app/app.dart';
import 'package:degreemate/core/database/app_database.dart';
import 'package:degreemate/core/providers/core_providers.dart';
import 'package:degreemate/core/services/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  testWidgets('DegreeMateApp boots cleanly and navigates from Splash to Onboarding',
      (tester) async {
    SharedPreferences.setMockInitialValues({'dm_onboarding_done': false});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final testDb = AppDatabase.forTesting(factory: databaseFactoryFfi);
    await tester.runAsync(() => testDb.database);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageServiceProvider.overrideWithValue(storage),
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: const DegreeMateApp(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('DegreeMate'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('All Degree Materials Offline'), findsOneWidget);

    await tester.runAsync(() => testDb.close());
  });

  testWidgets(
      'Get Started uses dropdown only, persists login, and restores last visited page on restart',
      (tester) async {
    SharedPreferences.setMockInitialValues({'dm_onboarding_done': true});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final testDb = AppDatabase.forTesting(factory: databaseFactoryFfi);
    await tester.runAsync(() => testDb.database);

    // 1. First launch -> Get Started page
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageServiceProvider.overrideWithValue(storage),
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: const DegreeMateApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Student Name'), findsOneWidget);
    expect(find.text('Course Name'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Email Address'), findsNothing);
    expect(find.text('Password'), findsNothing);
    expect(find.textContaining('Demo Student:'), findsNothing);

    await tester.enterText(find.byType(TextFormField).first, 'Meera Nair');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('B.Com').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Start Studying'));
    await tester.tap(find.text('Start Studying'));
    for (var i = 0; i < 8; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Hello, Meera Nair!'), findsOneWidget);
    expect(storage.savedStudentName, 'Meera Nair');
    expect(storage.savedCourseName, 'B.Com');

    // Navigate to Notes tab so lastRoute becomes /notes
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Notes'),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(storage.lastRoute, '/notes');

    // 2. Simulate closing and reopening the app with a fresh ProviderScope
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('restarted_app'),
        overrides: [
          localStorageServiceProvider.overrideWithValue(storage),
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: const DegreeMateApp(),
      ),
    );
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    await tester.pump(const Duration(milliseconds: 950));
    for (var i = 0; i < 6; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    await tester.pump(const Duration(milliseconds: 400));

    // Restored directly to Notes page without showing Get Started / Login
    expect(find.text('New Note'), findsOneWidget);
    expect(find.text('Start Studying'), findsNothing);

    // 3. System back / swipe back from Notes tab returns to Home instead of exiting
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Hello, Meera Nair!'), findsOneWidget);

    // 4. First back press on Home shows exit confirmation snackbar instead of closing
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Press back again to exit DegreeMate'), findsOneWidget);

    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(seconds: 11));
    await tester.runAsync(() => testDb.close());
  });
}
