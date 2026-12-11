import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/main.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('The Pretty Resort End-to-End Integration Tests', () {
    testWidgets(
      'authenticated user views booking screen, opens Resorts Map, and interacts with map controls',
      (tester) async {
        final fakeFirestore = FakeFirebaseFirestore();
        await fakeFirestore.collection('hotels').add({
          'name': 'The Pretty Resort — Kuching Waterfront',
          'location': 'Kuching, Sarawak',
          'latitude': 1.5586,
          'longitude': 110.3440,
          'rating': 4.9,
          'startingPrice': 220,
        });
        await fakeFirestore.collection('hotels').add({
          'name': 'The Pretty Resort — Bintulu Seaside',
          'location': 'Bintulu, Sarawak',
          'latitude': 3.1713,
          'longitude': 113.0419,
          'rating': 4.8,
          'startingPrice': 180,
        });

        final mockAuth = MockFirebaseAuth(
          mockUser: MockUser(
            uid: 'user_106420',
            email: 'sng@prettyresort.com',
            displayName: 'Sng Nic Co',
          ),
          signedIn: true,
        );

        await tester.pumpWidget(
          PrettyResortApp(
            auth: mockAuth,
            firestore: fakeFirestore,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verify BookingFormPage loads for signed-in user
        expect(find.byTooltip('View Resorts Map'), findsOneWidget);

        // 2. Navigate to HotelMapScreen via AppBar button
        await tester.tap(find.byTooltip('View Resorts Map'));
        await tester.pumpAndSettle();

        // 3. Verify map screen and FCSIT UNIMAS anchor marker render
        expect(find.text('Resort Locations Map'), findsOneWidget);
        expect(find.text('FCSIT UNIMAS'), findsOneWidget);

        // 4. Test zoom in, zoom out, and recenter controls on device
        await tester.tap(find.byTooltip('Zoom in'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Zoom out'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Center on FCSIT, UNIMAS'));
        await tester.pumpAndSettle();

        expect(find.text('FCSIT UNIMAS'), findsOneWidget);
      },
    );
  });
}