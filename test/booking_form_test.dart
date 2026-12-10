import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';

Future<void> pumpForm(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final mockAuth = MockFirebaseAuth(
    mockUser: MockUser(uid: 'test-uid', email: 'test@prettyresort.com'),
    signedIn: true,
  );
  final fakeFirestore = FakeFirebaseFirestore();

  await tester.pumpWidget(
    MaterialApp(
      home: BookingFormPage(
        auth: mockAuth,
        firestore: fakeFirestore,
      ),
    ),
  );
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('AC1: empty form shows errors for required fields',
      (tester) async {
    await pumpForm(tester);

    await tester.tap(find.text('Reserve'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please enter your phone number'), findsOneWidget);
    expect(find.text('Choose a check-in date'), findsOneWidget);
    expect(find.text('Choose a check-out date'), findsOneWidget);
    expect(find.text('Please accept the hotel policy'), findsOneWidget);
  });

  testWidgets('AC2: phone number with fewer than 10 digits is rejected',
      (tester) async {
    await pumpForm(tester);

    await tester.enterText(field('Phone number'), '12345');
    await tester.tap(find.text('Reserve'));
    await tester.pump();

    expect(find.text('Use 10 or 11 digits, numbers only'), findsOneWidget);
  });

  testWidgets('AC3: name shorter than 3 characters is rejected',
      (tester) async {
    await pumpForm(tester);

    await tester.enterText(field('Full name'), 'Al');
    await tester.tap(find.text('Reserve'));
    await tester.pump();

    expect(find.text('Name must have at least 3 characters'), findsOneWidget);
  });

  testWidgets(
      'AC4: valid booking shows cancellation alert and opens summary',
      (tester) async {
    await pumpForm(tester);

    await tester.enterText(field('Full name'), 'Ali Hassan');
    await tester.enterText(field('Phone number'), '0123456789');

    // Expand Check-in panel & pick date
    await tester.tap(find.text('3. Check-in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose check-in date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Expand Check-out panel & pick date
    await tester.tap(find.text('4. Check-out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose check-out date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Accept policy & submit
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Reserve'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Your room reserve successfully!'),
      findsOneWidget,
    );

    await tester.tap(find.text('View Summary'));
    await tester.pumpAndSettle();

    expect(find.text('The Pretty Resort Summary'), findsOneWidget);
  });

  testWidgets('AC5: typing a valid name removes the name error',
      (tester) async {
    await pumpForm(tester);

    await tester.tap(find.text('Reserve'));
    await tester.pump();
    expect(find.text('Please enter your full name'), findsOneWidget);

    await tester.enterText(field('Full name'), 'Ali Hassan');
    await tester.pump();

    expect(find.text('Please enter your full name'), findsNothing);
  });
}