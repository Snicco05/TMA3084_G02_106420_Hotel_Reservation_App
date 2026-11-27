## Hotel Reservation App v0.1.0-prototype


### What works
- Two-tab booking layout (Guest & Stay, Room & Add-ons) with a pinned live price-summary bottom bar
- Guest form validation for name, phone number, check-in date, and hotel policy
- Side-by-side Date Picker and Arrival Time Picker, Guest Slider, Nightly Budget RangeSlider, SegmentedButton suite selector, Breakfast Switch, and Special Request Modal Bottom Sheet
- Reset confirmation CupertinoAlertDialog with floating Undo SnackBar
- Room list screen with horizontal summary chips, nightly pricing badges, and expansion panels

### Quality
- 22 automated unit and widget tests passing with >= 60% line coverage
- GitHub Actions CI runs `flutter analyze`, `flutter test --coverage`, enforces the 60% coverage gate, and uploads `coverage-report`