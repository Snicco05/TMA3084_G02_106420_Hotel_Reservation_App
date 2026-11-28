## The Pretty Resort — Hotel Reservation App v0.2.0-prototype

### What works
- Rebranded **The Pretty Resort** UI with a purple/pink Material 3 theme and full-screen resort background image
- 5-section `ExpansionPanelList` booking layout (`1. Personal Details`, `2. Room Type`, `3. Check-in`, `4. Check-out`, `5. Special Request`)
- Form and field validation for guest full name (minimum 3 characters), 10–11 digit phone number, check-in date, check-out date strictly after check-in, and hotel policy acceptance
- `SegmentedButton` room selector (Single RM 80, Double RM 120, Family RM 320) with `AnimatedSwitcher` amenities card, guest count `Slider`, optional breakfast `SwitchListTile` (+RM 25/night), and `AnimatedContainer` policy card
- Reservation confirmation `AlertDialog` displaying the 2-day free cancellation policy, followed by a floating confirmation `SnackBar` and navigation to **The Pretty Resort Summary** receipt screen showing calculated total fee and 100% refund deadline

### Quality
- 15 automated unit and widget tests passing (`validators_test.dart`, `booking_form_test.dart`, `room_list_test.dart`) with **93.1%** line coverage (`324 / 348` lines)
- GitHub Actions CI runs `flutter analyze` (0 issues), `flutter test --coverage`, enforces the `>= 60%` line coverage gate, and uploads the `coverage-report` artifact