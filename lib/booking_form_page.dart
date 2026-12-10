import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'ai_concierge_service.dart';
import 'room_list_page.dart';
import 'room_type.dart';
import 'validators.dart';
import 'hotel_map_screen.dart';

class BookingFormPage extends StatefulWidget {
  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;
  final HotelAiConcierge? aiConcierge;

  const BookingFormPage({
    super.key,
    this.auth,
    this.firestore,
    this.aiConcierge,
  });

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  FirebaseAuth get _auth => widget.auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      widget.firestore ?? FirebaseFirestore.instance;
  HotelAiConcierge get _aiConcierge =>
      widget.aiConcierge ?? FirebaseHotelAiConcierge();

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _requestController = TextEditingController();

  final List<bool> _panelExpanded = [true, false, false, false, false];

  RoomPreference _selectedRoom = RoomPreference.single;
  DateTime? _checkInDate;
  TimeOfDay _checkInTime = const TimeOfDay(hour: 15, minute: 0);
  DateTime? _checkOutDate;
  TimeOfDay _checkOutTime = const TimeOfDay(hour: 12, minute: 0);

  double _guests = 2;
  bool _includeBreakfast = false;
  bool _acceptedPolicy = false;

  String? _checkInError;
  String? _checkOutError;
  String? _policyError;

  String? _aiTip;
  bool _isLoadingAi = false;

  late final List<RoomType> _roomCatalog = buildRooms(_selectedRoom);

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _requestController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _seedHotelsIfEmpty();
  }

  RoomType get _currentRoomInfo =>
      _roomCatalog.firstWhere((r) => r.preference == _selectedRoom);

  Future<void> _seedHotelsIfEmpty() async {
    final hotelsRef = _firestore.collection('hotels');
    final existing = await hotelsRef.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    await hotelsRef.add({
      'name': 'The Pretty Resort — Bintulu Seaside',
      'location': 'Bintulu, Sarawak',
      'latitude': 3.1713,
      'longitude': 113.0419,
      'rating': 4.8,
      'startingPrice': 180,
    });

    await hotelsRef.add({
      'name': 'The Pretty Resort — Kuching Waterfront',
      'location': 'Kuching, Sarawak',
      'latitude': 1.5586,
      'longitude': 110.3440,
      'rating': 4.9,
      'startingPrice': 220,
    });
  }

  Future<void> _askAiConcierge() async {
    setState(() {
      _isLoadingAi = true;
      _aiTip = null;
    });
    try {
      final reply = await _aiConcierge.getRecommendation(
        roomType: _currentRoomInfo.name,
        guests: _guests.round(),
        includeBreakfast: _includeBreakfast,
        specialRequest: _requestController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _aiTip = reply);
    } catch (e) {
      if (!mounted) return;
      setState(() => _aiTip = 'AI Concierge unavailable: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingAi = false);
      }
    }
  }

  Future<void> _pickCheckInDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _checkInDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _checkInDate = picked;
      _checkInError = null;
      if (_checkOutDate != null && !_checkOutDate!.isAfter(picked)) {
        _checkOutDate = null;
      }
    });
  }

  Future<void> _pickCheckInTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _checkInTime,
    );
    if (!mounted || picked == null) return;
    setState(() => _checkInTime = picked);
  }

  Future<void> _pickCheckOutDate() async {
    final base = _checkInDate ?? DateTime.now();
    final earliest = base.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: _checkOutDate ?? earliest,
      firstDate: earliest,
      lastDate: base.add(const Duration(days: 366)),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _checkOutDate = picked;
      _checkOutError = null;
    });
  }

  Future<void> _pickCheckOutTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _checkOutTime,
    );
    if (!mounted || picked == null) return;
    setState(() => _checkOutTime = picked);
  }

  Future<void> _submit() async {
    final formIsValid = _formKey.currentState!.validate();
    final inErr = validateCheckIn(_checkInDate);
    final outErr = validateCheckOut(_checkInDate, _checkOutDate);
    final polErr = validateAgreement(_acceptedPolicy);

    setState(() {
      if (!formIsValid) _panelExpanded[0] = true;
      if (inErr != null) _panelExpanded[2] = true;
      if (outErr != null) _panelExpanded[3] = true;
      _checkInError = inErr;
      _checkOutError = outErr;
      _policyError = polErr;
    });

    if (!formIsValid || inErr != null || outErr != null || polErr != null) {
      return;
    }

    final guestName = _nameController.text.trim();
    final checkInTimeStr = _checkInTime.format(context);
    final checkOutTimeStr = _checkOutTime.format(context);

    final user = _auth.currentUser;
    await _firestore.collection('reservations').add({
      'userId': user?.uid,
      'userEmail': user?.email,
      'hotelName': 'The Pretty Resort — Bintulu Seaside',
      'guestName': guestName,
      'phone': _phoneController.text.trim(),
      'roomType': _currentRoomInfo.name,
      'guests': _guests.round(),
      'checkInDate': Timestamp.fromDate(_checkInDate!),
      'checkInTime': checkInTimeStr,
      'checkOutDate': Timestamp.fromDate(_checkOutDate!),
      'checkOutTime': checkOutTimeStr,
      'includeBreakfast': _includeBreakfast,
      'specialRequest': _requestController.text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 42),
          title: const Text('Reservation Confirmed'),
          content: const Text(
            'Your room reserve successfully! Please be informed that free cancellation will only be accepted 2 days before check in date!',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('View Summary'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Booking saved for $guestName at The Pretty Resort'),
        action: SnackBarAction(
          label: 'OK',
          onPressed: () {},
        ),
      ),
    );

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RoomListPage(
          guestName: guestName,
          phone: _phoneController.text.trim(),
          preferred: _selectedRoom,
          guests: _guests.round(),
          checkInDate: _checkInDate!,
          checkInTime: checkInTimeStr,
          checkOutDate: _checkOutDate!,
          checkOutTime: checkOutTimeStr,
          includeBreakfast: _includeBreakfast,
          specialRequest: _requestController.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final errorStyle = TextStyle(color: scheme.error, fontSize: 12);
    final loc = MaterialLocalizations.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'The Pretty Resort',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: scheme.primary.withValues(alpha: 0.70),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'View Resorts Map',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => HotelMapScreen(firestore: _firestore),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await _auth.signOut();
            },
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/backgroundApp.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              color: const Color(0xFFF3E8FF),
            ),
          ),
          SafeArea(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        children: [
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Expand each section below to complete your reservation',
                                  style: TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: ExpansionPanelList(
                        elevation: 3,
                        expansionCallback: (int index, bool isExpanded) {
                          setState(() => _panelExpanded[index] = isExpanded);
                        },
                        children: [
                          ExpansionPanel(
                            isExpanded: _panelExpanded[0],
                            canTapOnHeader: true,
                            headerBuilder: (_, _) => const ListTile(
                              leading: Icon(Icons.person_pin),
                              title: Text(
                                '1. Personal Details',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text('Full name & phone number'),
                            ),
                            body: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: _nameController,
                                    decoration: const InputDecoration(
                                      labelText: 'Full name',
                                      prefixIcon: Icon(Icons.person_outline),
                                    ),
                                    validator: validateName,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      labelText: 'Phone number',
                                      prefixIcon: Icon(Icons.phone_outlined),
                                    ),
                                    validator: validatePhone,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          ExpansionPanel(
                            isExpanded: _panelExpanded[1],
                            canTapOnHeader: true,
                            headerBuilder: (_, _) => ListTile(
                              leading: const Icon(Icons.king_bed_outlined),
                              title: const Text(
                                '2. Room Type',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle:
                                  Text('Selected: ${_currentRoomInfo.name}'),
                            ),
                            body: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SegmentedButton<RoomPreference>(
                                    segments: const [
                                      ButtonSegment(
                                        value: RoomPreference.single,
                                        label: Text('Single'),
                                        icon: Icon(Icons.single_bed),
                                      ),
                                      ButtonSegment(
                                        value: RoomPreference.double,
                                        label: Text('Double'),
                                        icon: Icon(Icons.bed),
                                      ),
                                      ButtonSegment(
                                        value: RoomPreference.family,
                                        label: Text('Family'),
                                        icon: Icon(Icons.family_restroom),
                                      ),
                                    ],
                                    selected: {_selectedRoom},
                                    onSelectionChanged:
                                        (Set<RoomPreference> next) =>
                                            setState(
                                                () => _selectedRoom = next.first),
                                  ),
                                  const SizedBox(height: 12),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 280),
                                    child: Container(
                                      key: ValueKey<RoomPreference>(
                                          _selectedRoom),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: scheme.primaryContainer
                                            .withValues(alpha: 0.55),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            _currentRoomInfo.icon,
                                            color: scheme.primary,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _currentRoomInfo.amenities,
                                              style:
                                                  const TextStyle(fontSize: 13),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text('Guests: ${_guests.round()}'),
                                  Slider(
                                    value: _guests,
                                    min: 1,
                                    max: 6,
                                    divisions: 5,
                                    label: _guests.round().toString(),
                                    onChanged: (v) =>
                                        setState(() => _guests = v),
                                  ),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('Include breakfast'),
                                    subtitle: const Text('+ RM 25 per night'),
                                    value: _includeBreakfast,
                                    onChanged: (v) =>
                                        setState(() => _includeBreakfast = v),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          ExpansionPanel(
                            isExpanded: _panelExpanded[2],
                            canTapOnHeader: true,
                            headerBuilder: (_, _) => ListTile(
                              leading: const Icon(Icons.login),
                              title: const Text(
                                '3. Check-in',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                _checkInDate == null
                                    ? 'Select check in date & time'
                                    : '${loc.formatShortDate(_checkInDate!)} at ${_checkInTime.format(context)}',
                              ),
                            ),
                            body: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _pickCheckInDate,
                                          icon:
                                              const Icon(Icons.calendar_month),
                                          label: Text(
                                            _checkInDate == null
                                                ? 'Choose check-in date'
                                                : loc.formatShortDate(
                                                    _checkInDate!),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _pickCheckInTime,
                                          icon: const Icon(Icons.access_time),
                                          label: Text(
                                            _checkInTime.format(context),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_checkInError != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        _checkInError!,
                                        style: errorStyle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          ExpansionPanel(
                            isExpanded: _panelExpanded[3],
                            canTapOnHeader: true,
                            headerBuilder: (_, _) => ListTile(
                              leading: const Icon(Icons.logout),
                              title: const Text(
                                '4. Check-out',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                _checkOutDate == null
                                    ? 'Select check out date & time'
                                    : '${loc.formatShortDate(_checkOutDate!)} at ${_checkOutTime.format(context)}',
                              ),
                            ),
                            body: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _pickCheckOutDate,
                                          icon:
                                              const Icon(Icons.event_available),
                                          label: Text(
                                            _checkOutDate == null
                                                ? 'Choose check-out date'
                                                : loc.formatShortDate(
                                                    _checkOutDate!),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _pickCheckOutTime,
                                          icon: const Icon(Icons.access_time),
                                          label: Text(
                                            _checkOutTime.format(context),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_checkOutError != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        _checkOutError!,
                                        style: errorStyle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          ExpansionPanel(
                            isExpanded: _panelExpanded[4],
                            canTapOnHeader: true,
                            headerBuilder: (_, _) => const ListTile(
                              leading: Icon(Icons.edit_note),
                              title: Text(
                                '5. Special Request (Optional)',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle:
                                  Text('Extra pillows, high floor or room notes'),
                            ),
                            body: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: TextField(
                                controller: _requestController,
                                minLines: 2,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                  labelText: 'Special request',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeInOut,
                      decoration: BoxDecoration(
                        color: _acceptedPolicy
                            ? Colors.limeAccent.withValues(alpha: 0.85)
                            : Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _acceptedPolicy
                              ? scheme.primary
                              : Colors.grey.shade400,
                          width: _acceptedPolicy ? 2.0 : 1.0,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        clipBehavior: Clip.antiAlias,
                        child: CheckboxListTile(
                          title: const Text(
                            'I accept the hotel policy',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Free cancellation up to 2 days before check-in',
                          ),
                          value: _acceptedPolicy,
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: (bool? value) {
                            setState(() {
                              _acceptedPolicy = value ?? false;
                              _policyError = null;
                            });
                          },
                        ),
                      ),
                    ),
                    if (_policyError != null)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(_policyError!, style: errorStyle),
                      ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.auto_awesome, color: scheme.primary),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'AI Stay Concierge (Gemini)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              OutlinedButton(
                                onPressed:
                                    _isLoadingAi ? null : _askAiConcierge,
                                child: _isLoadingAi
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Get Tips'),
                              ),
                            ],
                          ),
                          if (_aiTip != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _aiTip!,
                              style: const TextStyle(fontSize: 13, height: 1.4),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text(
                        'Reserve',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Saved Reservations (Cloud Firestore)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          StreamBuilder<QuerySnapshot>(
                            stream: _firestore
                                .collection('reservations')
                                .where(
                                  'userId',
                                  isEqualTo: _auth.currentUser?.uid,
                                )
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(12),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              final docs = snapshot.data?.docs ?? [];
                              if (docs.isEmpty) {
                                return const Text(
                                  'No reservations saved yet. Submit the form above to book!',
                                );
                              }
                              return ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: docs.length,
                                separatorBuilder: (_, _) => const Divider(),
                                itemBuilder: (context, index) {
                                  final doc = docs[index];
                                  final data =
                                      doc.data() as Map<String, dynamic>;
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.hotel),
                                    title: Text(
                                      '${data['guestName'] ?? 'Guest'} — ${data['roomType'] ?? ''}',
                                    ),
                                    subtitle: Text(
                                      '${data['hotelName'] ?? 'The Pretty Resort'} (${data['guests'] ?? 1} guests)',
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.redAccent,
                                      ),
                                      tooltip: 'Cancel Reservation',
                                      onPressed: () => doc.reference.delete(),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}