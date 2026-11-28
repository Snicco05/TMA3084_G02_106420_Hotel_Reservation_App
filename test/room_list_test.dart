import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/room_list_page.dart';
import 'package:hotel_reservation_app/room_type.dart';

Future<void> pumpSummary(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RoomListPage(
        guestName: 'Ali Hassan',
        phone: '0123456789',
        preferred: RoomPreference.family,
        guests: 4,
        checkInDate: DateTime(2026, 11, 20),
        checkInTime: '3:00 PM',
        checkOutDate: DateTime(2026, 11, 22),
        checkOutTime: '12:00 PM',
        includeBreakfast: true,
        specialRequest: 'Extra towels',
      ),
    ),
  );
}

void main() {
  testWidgets('displays chosen room details, total fee, and guest info',
      (tester) async {
    await pumpSummary(tester);

    expect(find.text('Family Room'), findsOneWidget);
    expect(find.text('Name: Ali Hassan'), findsOneWidget);
    expect(find.text('RM 690'), findsOneWidget); // (320 + 25) * 2 nights
  });

  testWidgets(
      'displays 100% cancellation refund deadline 2 days before check-in',
      (tester) async {
    await pumpSummary(tester);

    expect(
      find.textContaining('100% Cancellation Fees refund before'),
      findsOneWidget,
    );
    expect(find.textContaining('will be accepted'), findsOneWidget);
  });
}