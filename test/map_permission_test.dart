import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hotel_reservation_app/hotel_map_screen.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockGeolocatorPlatform extends Mock
    with MockPlatformInterfaceMixin
    implements GeolocatorPlatform {}

void main() {
  testWidgets('shows that location access is off when permission is denied', (
    tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    final geolocator = MockGeolocatorPlatform();
    GeolocatorPlatform.instance = geolocator;

    when(() => geolocator.isLocationServiceEnabled())
        .thenAnswer((_) async => true);
    when(() => geolocator.checkPermission())
        .thenAnswer((_) async => LocationPermission.denied);
    when(() => geolocator.requestPermission())
        .thenAnswer((_) async => LocationPermission.denied);

    await tester.pumpWidget(
      MaterialApp(home: HotelMapScreen(firestore: firestore)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Locate Me'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Location access is off.'), findsOneWidget);
  });
}
