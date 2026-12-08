
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const Color bookingsTeal = Color(0xFF087F8C);
const Color bookingsNavy = Color(0xFF163447);
const Color bookingsBackground = Color(0xFFF4F7F9);

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  String selectedFilter = 'All';

  final List<String> filters = [
    'All',
    'Pending',
    'Confirmed',
    'Cancelled',
  ];

  // Same format used in seat_selection.dart.
  String normalizeTime(String time) {
    return time
        .replaceAll(' ', '')
        .toUpperCase()
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toLowerCase();
  }

  String reservationDocumentId(
    String destination,
    String departureTime,
    int seatNumber,
  ) {
    final destinationNormalized = destination
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toLowerCase();

    final timeNormalized = normalizeTime(departureTime);

    return '${destinationNormalized}_${timeNormalized}_seat_$seatNumber';
  }

  Future<void> cancelBooking(
    BuildContext context,
    String bookingId,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Cancel Booking?',
          style: TextStyle(
            color: bookingsNavy,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Are you sure you want to cancel this booking? '
          'Your reserved seats will become available again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Booking'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please log in again.');
      }

      final firestore = FirebaseFirestore.instance;

      final bookingRef =
          firestore.collection('bookings').doc(bookingId);

      await firestore.runTransaction((transaction) async {
        // 1. Read booking.
        final bookingSnapshot = await transaction.get(bookingRef);

        if (!bookingSnapshot.exists) {
          throw Exception('Booking not found.');
        }

        final data = bookingSnapshot.data()
            as Map<String, dynamic>;

        if (data['userId'] != user.uid) {
          throw Exception(
            'This booking does not belong to your account.',
          );
        }

        if (data['bookingStatus'] != 'Pending' ||
            data['paymentStatus'] != 'Unpaid') {
          throw Exception(
            'Only pending and unpaid bookings can be cancelled.',
          );
        }

        final destination =
            data['destination']?.toString() ?? '';

        final departureTime =
            data['departureTime']?.toString() ?? '';

        final seats = (data['seats'] as List<dynamic>? ?? [])
            .map((seat) => int.tryParse(seat.toString()))
            .whereType<int>()
            .toList();

        if (seats.isEmpty) {
          throw Exception('No seats found in this booking.');
        }

        // 2. Prepare reservation document references.
        final reservationRefs = seats.map((seat) {
          final id = reservationDocumentId(
            destination,
            departureTime,
            seat,
          );

          return firestore
              .collection('seatReservations')
              .doc(id);
        }).toList();

        // 3. Read all reservations BEFORE writing.
        final reservationSnapshots =
            <DocumentSnapshot<Map<String, dynamic>>>[];

        for (final ref in reservationRefs) {
          final snapshot = await transaction.get(ref);
          reservationSnapshots.add(snapshot);
        }

        // 4. Validate ownership before updating anything.
        for (int i = 0; i < reservationSnapshots.length; i++) {
          final reservation = reservationSnapshots[i];

          if (!reservation.exists) {
            throw Exception(
              'Reservation document not found for seat ${seats[i]}.',
            );
          }

          final reservationData = reservation.data()!;

          if (reservationData['ownerUid'] != user.uid) {
            throw Exception(
              'Owner UID does not match for seat ${seats[i]}.',
            );
          }

          if (reservationData['status'] != 'Reserved') {
            throw Exception(
              'Seat ${seats[i]} is not currently marked Reserved.',
            );
          }
        }

        // 5. Cancel the booking.
        transaction.update(bookingRef, {
          'bookingStatus': 'Cancelled',
        });

        // 6. Release every seat.
        for (final ref in reservationRefs) {
          transaction.update(ref, {
            'status': 'Cancelled',
          });
        }
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Booking cancelled and seats released successfully!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cancellation failed: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 8),
          ),
        );
      }
    }
  }

  DateTime? getBookingDate(Map<String, dynamic> data) {
    final createdAt = data['createdAt'];

    if (createdAt is Timestamp) {
      return createdAt.toDate();
    }

    if (createdAt is DateTime) {
      return createdAt;
    }

    return null;
  }

  String formatBookingDate(Map<String, dynamic> data) {
    final date = getBookingDate(data);

    if (date == null) return 'Date not available';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return const Color(0xFF21865B);
      case 'cancelled':
        return Colors.red.shade600;
      default:
        return Colors.orange.shade700;
    }
  }

  Color paymentColor(String status) {
    return status.toLowerCase() == 'paid'
        ? const Color(0xFF21865B)
        : Colors.orange.shade700;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please log in first.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bookingsBackground,
      appBar: AppBar(
        title: const Text(
          'My Bookings',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: bookingsTeal,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Something went wrong.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: bookingsTeal,
              ),
            );
          }

          final bookings = [...(snapshot.data?.docs ?? [])];

          // Show newest bookings first.
          bookings.sort((a, b) {
            final dateA = getBookingDate(a.data());
            final dateB = getBookingDate(b.data());

            if (dateA == null && dateB == null) return 0;
            if (dateA == null) return 1;
            if (dateB == null) return -1;

            return dateB.compareTo(dateA);
          });

          final filteredBookings = bookings.where((booking) {
            final status =
                booking.data()['bookingStatus']?.toString() ?? 'Pending';

            return selectedFilter == 'All' ||
                status.toLowerCase() == selectedFilter.toLowerCase();
          }).toList();

          if (bookings.isEmpty) {
            return _emptyState();
          }

          return Column(
            children: [
              // HEADER
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: const BoxDecoration(
                  color: bookingsTeal,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your Travel Tickets',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Keep track of your van reservations.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 17),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.confirmation_number_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 9),
                          Text(
                            '${bookings.length} Total Booking${bookings.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // FILTERS
              SizedBox(
                height: 68,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Row(
                    children: filters.map((filter) {
                      final isSelected = selectedFilter == filter;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: isSelected,
                          onSelected: (_) {
                            setState(() {
                              selectedFilter = filter;
                            });
                          },
                          selectedColor: bookingsTeal,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : bookingsNavy,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          side: BorderSide(
                            color: isSelected
                                ? bookingsTeal
                                : Colors.grey.shade300,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                          showCheckmark: false,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              // BOOKING LIST
              Expanded(
                child: filteredBookings.isEmpty
                    ? _noFilteredBookings()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(
                          16, 3, 16, 24,
                        ),
                        itemCount: filteredBookings.length,
                        itemBuilder: (context, index) {
                          final booking = filteredBookings[index];

                          return _ticketCard(
                            context,
                            booking.id,
                            booking.data(),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _ticketCard(
    BuildContext context,
    String bookingId,
    Map<String, dynamic> data,
  ) {
    final destination =
        data['destination']?.toString() ?? 'Unknown';

    final departureTime =
        data['departureTime']?.toString() ?? 'Not specified';

    final seats = data['seats'] as List<dynamic>? ?? [];

    final totalFare = data['totalFare'] ?? 0;

    final bookingStatus =
        data['bookingStatus']?.toString() ?? 'Pending';

    final paymentStatus =
        data['paymentStatus']?.toString() ?? 'Unpaid';

    final canCancel = bookingStatus == 'Pending' &&
        paymentStatus == 'Unpaid';

    final isCancelled = bookingStatus == 'Cancelled';

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: bookingsNavy.withOpacity(0.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // TICKET HEADER
          Container(
            padding: const EdgeInsets.all(17),
            decoration: const BoxDecoration(
              color: bookingsNavy,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.directions_bus_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BIYAHE CATANDUANES',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'SAN ISIDRO VAN TERMINAL',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 9,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusBadge(bookingStatus),
              ],
            ),
          ),

          // ROUTE
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FROM',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'SAN ISIDRO',
                        style: TextStyle(
                          color: bookingsNavy,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Text(
                        'Van Terminal',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    const Icon(
                      Icons.directions_bus_rounded,
                      color: bookingsTeal,
                      size: 23,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 48,
                      height: 2,
                      color: bookingsTeal.withOpacity(0.35),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'DESTINATION',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        destination.toUpperCase(),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: bookingsTeal,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Text(
                        'Catanduanes',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // DASHED DIVIDER
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _ticketHole(),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: List.generate(
                      30,
                      (index) => Expanded(
                        child: Container(
                          height: 1.3,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 2,
                          ),
                          color: Colors.grey.shade300,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _ticketHole(),
              ],
            ),
          ),

          // TRIP DETAILS
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _infoItem(
                        Icons.calendar_month_rounded,
                        'BOOKING DATE',
                        formatBookingDate(data),
                      ),
                    ),
                    Expanded(
                      child: _infoItem(
                        Icons.access_time_rounded,
                        'DEPARTURE',
                        departureTime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                Align(
                  alignment: Alignment.centerLeft,
                  child: _infoItem(
                    Icons.event_seat_rounded,
                    'RESERVED SEATS',
                    seats.isEmpty ? 'None' : seats.join(', '),
                  ),
                ),

                const SizedBox(height: 18),
                Divider(color: Colors.grey.shade200),
                const SizedBox(height: 12),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'TOTAL FARE',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    Text(
                      '₱$totalFare',
                      style: const TextStyle(
                        color: bookingsTeal,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    const Text(
                      'Payment Status',
                      style: TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    _paymentBadge(paymentStatus),
                  ],
                ),

                if (canCancel) ...[
                  const SizedBox(height: 17),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        cancelBooking(context, bookingId);
                      },
                      icon: const Icon(
                        Icons.cancel_outlined,
                        size: 18,
                      ),
                      label: const Text(
                        'Cancel Booking',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade600,
                        side: BorderSide(
                          color: Colors.red.shade200,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],

                if (isCancelled) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.red,
                          size: 16,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'This booking has been cancelled.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoItem(
    IconData icon,
    String label,
    String value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 15,
              color: bookingsTeal,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.blueGrey,
                fontSize: 9,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: bookingsNavy,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(String status) {
    final color = statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _paymentBadge(String status) {
    final color = paymentColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status.toLowerCase() == 'paid'
                ? Icons.check_circle_rounded
                : Icons.pending_rounded,
            color: color,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ticketHole() {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: bookingsBackground,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: bookingsTeal.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.confirmation_number_outlined,
                size: 65,
                color: bookingsTeal,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No Bookings Yet',
              style: TextStyle(
                color: bookingsNavy,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your reserved trips will appear here '
              'once you book a van seat.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noFilteredBookings() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'No $selectedFilter bookings',
            style: const TextStyle(
              color: bookingsNavy,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Try selecting another filter.',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
