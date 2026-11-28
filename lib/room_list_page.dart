import 'package:flutter/material.dart';
import 'room_type.dart';

class RoomListPage extends StatelessWidget {
  const RoomListPage({
    super.key,
    required this.guestName,
    required this.phone,
    required this.preferred,
    required this.guests,
    required this.checkInDate,
    required this.checkInTime,
    required this.checkOutDate,
    required this.checkOutTime,
    this.includeBreakfast = false,
    this.specialRequest = '',
  });

  final String guestName;
  final String phone;
  final RoomPreference preferred;
  final int guests;
  final DateTime checkInDate;
  final String checkInTime;
  final DateTime checkOutDate;
  final String checkOutTime;
  final bool includeBreakfast;
  final String specialRequest;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final loc = MaterialLocalizations.of(context);

    final selectedRoom =
        buildRooms(preferred).firstWhere((r) => r.preference == preferred);

    final nights = checkOutDate.difference(checkInDate).inDays.clamp(1, 365);
    final nightlyRate =
        selectedRoom.ratePerNight + (includeBreakfast ? 25 : 0);
    final totalFee = nightlyRate * nights;

    final refundDeadline = checkInDate.subtract(const Duration(days: 2));
    final refundDeadlineStr = loc.formatShortDate(refundDeadline);
    final checkInStr = loc.formatShortDate(checkInDate);
    final checkOutStr = loc.formatShortDate(checkOutDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('The Pretty Resort Summary'),
        backgroundColor: Colors.purpleAccent.withValues(alpha: 0.65),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/backgroundApp.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              color: const Color(0xFFF0FDFA),
            ),
          ),
          Container(color: Colors.black.withValues(alpha: 0.30)),
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // guest details card
                Card(
                  color: Colors.white.withValues(alpha: 0.65),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: scheme.primaryContainer,
                              child: Icon(
                                selectedRoom.icon,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selectedRoom.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  Text(
                                    'RM $nightlyRate / night • $nights ${nights == 1 ? "night" : "nights"}',
                                    style: TextStyle(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          selectedRoom.amenities,
                          style: const TextStyle(fontSize: 13),
                        ),
                        const Divider(height: 24),
                        const Text(
                          'Guest Details',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('Name: $guestName'),
                        Text('Phone: $phone'),
                        Text('Guests: $guests pax'),
                        Text(
                          'Breakfast: ${includeBreakfast ? "Included (+RM 25/night)" : "Not included"}',
                        ),
                        if (specialRequest.isNotEmpty)
                          Text('Special Request: $specialRequest'),
                        const Divider(height: 24),
                        const Text(
                          'Schedule',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('Check-in: $checkInStr at $checkInTime'),
                        Text('Check-out: $checkOutStr at $checkOutTime'),
                        const Divider(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Fee',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            Text(
                              'RM $totalFee',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                                color: scheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // cancellation notice box
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.amberAccent.withValues(alpha: 0.70),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Colors.red,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '100% Cancellation Fees refund before $refundDeadlineStr will be accepted',
                          style: const TextStyle(
                            color: Color(0xFF78350F),
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}