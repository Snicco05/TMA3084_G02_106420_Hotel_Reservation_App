## The Pretty Resort — Hotel Reservation App v1.0.0

### What's New & What Works
- **Authentication & Cloud Persistence (Firebase):** User registration, login, and sign-out via Firebase Authentication, with reservations saved to and retrieved from Cloud Firestore
- **Interactive Resort Map & Geolocation:** Google Maps integration displaying resort markers, custom camera/zoom controls, real-time GPS location ("Locate me"), nearest resort distance calculation, and explicit permission-denied handling
- **Reservation Workflow & Theme:** Purple/pink Material 3 UI with a 5-section `ExpansionPanelList` booking form (`Personal Details`, `Room Type`, `Check-in`, `Check-out`, `Special Request`), room `SegmentedButton` (Single RM 80, Double RM 120, Family RM 320), guest `Slider`, breakfast `SwitchListTile` (+RM 25/night), input validation, and booking receipt summary with 2-day free cancellation policy

### Quality & Verification
- **Automated Testing:** Unit and widget test suites passing across validators, booking form, room list, authentication, Firestore service, and map screen (`flutter analyze` 0 issues; line coverage above the `>= 60%` CI gate)
- **Usability Verification:** Validated with 2 target testers (100% task completion rate across authentication, reservation creation, and map/location controls)

### Release Artifacts
- Signed Android release **APK** (`app-release.apk`) and **Android App Bundle** (`app-release.aab`) built and published via GitHub Actions CI/CD