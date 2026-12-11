import 'dart:math' as math;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:free_map/free_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';
import 'package:hotel_reservation_app/hotel.dart';
import 'package:hotel_reservation_app/hotel_map_screen.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockGeolocatorPlatform extends Mock
    with MockPlatformInterfaceMixin
    implements GeolocatorPlatform {}

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late MockGeolocatorPlatform mockGeolocator;

  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    await fakeFirestore.collection('hotels').add({
      'name': 'The Pretty Resort — Bintulu Seaside',
      'location': 'Bintulu, Sarawak',
      'latitude': 3.1713,
      'longitude': 113.0419,
      'rating': 4.8,
      'startingPrice': 180,
    });
    await fakeFirestore.collection('hotels').add({
      'name': 'The Pretty Resort — Kuching Waterfront',
      'location': 'Kuching, Sarawak',
      'latitude': 1.5586,
      'longitude': 110.3440,
      'rating': 4.9,
      'startingPrice': 220,
    });

    mockGeolocator = MockGeolocatorPlatform();
    GeolocatorPlatform.instance = mockGeolocator;

    when(() => mockGeolocator.distanceBetween(
          any(),
          any(),
          any(),
          any(),
        )).thenAnswer((invocation) {
      final startLat = invocation.positionalArguments[0] as double;
      final startLng = invocation.positionalArguments[1] as double;
      final endLat = invocation.positionalArguments[2] as double;
      final endLng = invocation.positionalArguments[3] as double;

      const earthRadius = 6371000.0;
      final dLat = (endLat - startLat) * math.pi / 180.0;
      final dLng = (endLng - startLng) * math.pi / 180.0;
      final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
          math.cos(startLat * math.pi / 180.0) *
              math.cos(endLat * math.pi / 180.0) *
              math.sin(dLng / 2) *
              math.sin(dLng / 2);
      return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    });
  });

  group('Hotel Model Unit Tests', () {
    test('parses complete Firestore document accurately', () {
      final hotel = Hotel.fromFirestore('h1', {
        'name': 'The Pretty Resort — Kuching Waterfront',
        'location': 'Kuching, Sarawak',
        'latitude': 1.5586,
        'longitude': 110.3440,
        'rating': 4.9,
        'startingPrice': 220,
      });

      expect(hotel.id, 'h1');
      expect(hotel.name, 'The Pretty Resort — Kuching Waterfront');
      expect(hotel.latitude, 1.5586);
      expect(hotel.longitude, 110.3440);
      expect(hotel.rating, 4.9);
      expect(hotel.startingPrice, 220.0);
    });

    test('applies default FCSIT fallback values when fields are missing', () {
      final hotel = Hotel.fromFirestore('h2', {});

      expect(hotel.name, 'The Pretty Resort');
      expect(hotel.latitude, 1.46829);
      expect(hotel.longitude, 110.42905);
      expect(hotel.rating, 4.5);
      expect(hotel.startingPrice, 150.0);
    });
  });

  group('HotelMapScreen Widget & Location Tests', () {
    testWidgets('renders map centered on FCSIT UNIMAS and loads Firestore markers',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HotelMapScreen(firestore: fakeFirestore),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resort Locations Map'), findsOneWidget);
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.text('FCSIT UNIMAS'), findsOneWidget);
      expect(find.byTooltip('Zoom in'), findsOneWidget);
      expect(find.byTooltip('Zoom out'), findsOneWidget);
      expect(find.byTooltip('Locate me and find nearest hotel'), findsOneWidget);
      expect(find.byTooltip('Center on FCSIT, UNIMAS'), findsOneWidget);
    });

    testWidgets('zoom in, zoom out, and recenter controls work without error',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HotelMapScreen(firestore: fakeFirestore),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.pump();
      await tester.tap(find.byTooltip('Center on FCSIT, UNIMAS'));
      await tester.pump();

      expect(find.text('FCSIT UNIMAS'), findsOneWidget);
    });

    testWidgets('displays error banner when location permission is denied',
        (tester) async {
      when(() => mockGeolocator.isLocationServiceEnabled())
          .thenAnswer((_) async => true);
      when(() => mockGeolocator.checkPermission())
          .thenAnswer((_) async => LocationPermission.denied);
      when(() => mockGeolocator.requestPermission())
          .thenAnswer((_) async => LocationPermission.denied);

      await tester.pumpWidget(
        MaterialApp(
          home: HotelMapScreen(firestore: fakeFirestore),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Locate Me'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Location permission denied.'),
        findsOneWidget,
      );
    });

    testWidgets('calculates nearest hotel when user location is granted',
        (tester) async {
      when(() => mockGeolocator.isLocationServiceEnabled())
          .thenAnswer((_) async => true);
      when(() => mockGeolocator.checkPermission())
          .thenAnswer((_) async => LocationPermission.whileInUse);
      when(() => mockGeolocator.getCurrentPosition(
            locationSettings: any(named: 'locationSettings'),
          )).thenAnswer(
        (_) async => Position(
          latitude: 1.46829,
          longitude: 110.42905,
          timestamp: DateTime(2026, 12, 11),
          accuracy: 5.0,
          altitude: 0.0,
          altitudeAccuracy: 0.0,
          heading: 0.0,
          headingAccuracy: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HotelMapScreen(firestore: fakeFirestore),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Locate Me'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Nearest hotel: The Pretty Resort — Kuching Waterfront'),
        findsOneWidget,
      );
      expect(find.text('You'), findsOneWidget);
    });

    testWidgets('navigates from BookingFormPage AppBar map button to HotelMapScreen',
        (tester) async {
      final mockAuth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'u1', email: 'sng@prettyresort.com'),
        signedIn: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BookingFormPage(
            auth: mockAuth,
            firestore: fakeFirestore,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('View Resorts Map'));
      await tester.pumpAndSettle();

      expect(find.text('Resort Locations Map'), findsOneWidget);
    });
  });
}