
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const Color passengerTeal = Color(0xFF087F8C);
const Color passengerNavy = Color(0xFF163447);

class PassengerListScreen extends StatefulWidget {
  const PassengerListScreen({super.key});

  @override
  State<PassengerListScreen> createState() =>
      _PassengerListScreenState();
}

class _PassengerListScreenState extends State<PassengerListScreen> {
  final TextEditingController searchController =
      TextEditingController();

  String selectedFilter = 'All';

  // Fixed schedules
  final List<String> departureTimes = const [
    '7:00 AM',
    '2:00 PM',
  ];

  // Normalize time so spaces and capitalization
  // will not affect matching.
  String normalizeTime(String value) {
    return value
        .trim()
        .toUpperCase()
        .replaceAll(' ', '');
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> filterBookings(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> bookings,
  ) {
    final search = searchController.text.trim().toLowerCase();

    return bookings.where((booking) {
      final data = booking.data();

      final destination =
          (data['destination'] ?? '').toString();

      final departure =
          (data['departureTime'] ?? '').toString();

      final seats = data['seats'] ?? [];

      final payment =
          (data['paymentStatus'] ?? 'Unpaid').toString();

      final seatText = seats is List
          ? seats.join(', ')
          : seats.toString();

      final matchesSearch =
          destination.toLowerCase().contains(search) ||
          departure.toLowerCase().contains(search) ||
          seatText.toLowerCase().contains(search);

      final matchesFilter =
          selectedFilter == 'All' ||
          payment.toLowerCase() == selectedFilter.toLowerCase();

      return matchesSearch && matchesFilter;
    }).toList();
  }

  Future<void> markAsPaid(
    BuildContext context,
    String bookingId,
    String passengerName,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .update({
        'paymentStatus': 'Paid',
        'bookingStatus': 'Confirmed',
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$passengerName marked as Paid.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update payment: $e'),
        ),
      );
    }
  }

  Widget scheduleSection(
    String departure,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> bookings,
  ) {
    // Match schedule even if Firestore has extra spaces
    // or different capitalization.
    final departureBookings = bookings.where((booking) {
      final savedTime =
          (booking.data()['departureTime'] ?? '').toString();

      return normalizeTime(savedTime) ==
          normalizeTime(departure);
    }).toList();

    final filteredBookings =
        filterBookings(departureBookings);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          color: Colors.white,
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time,
                  color: passengerTeal,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    departure,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: passengerNavy,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5EAF0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${departureBookings.length} Passengers',
                    style: const TextStyle(
                      color: passengerNavy,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (filteredBookings.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              departureBookings.isEmpty
                  ? 'No passengers booked for $departure yet.'
                  : 'No matching passengers found.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ),

        ...filteredBookings.map((booking) {
          return bookingCard(booking);
        }),

        const SizedBox(height: 10),
      ],
    );
  }

  Widget bookingCard(
    QueryDocumentSnapshot<Map<String, dynamic>> booking,
  ) {
    final data = booking.data();

    final userId = (data['userId'] ?? '').toString();

    final destination =
        (data['destination'] ?? 'Unknown').toString();

    final departure =
        (data['departureTime'] ?? 'Not specified').toString();

    final seats = data['seats'] ?? [];

    final totalFare = data['totalFare'] ?? 0;

    final payment =
        (data['paymentStatus'] ?? 'Unpaid').toString();

    final bookingStatus =
        (data['bookingStatus'] ?? 'Pending').toString();

    final isPaid = payment.toLowerCase() == 'paid';

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get(),
      builder: (context, userSnapshot) {
        String passengerName = 'Unknown Passenger';

        if (userSnapshot.hasData &&
            userSnapshot.data!.exists) {
          final userData = userSnapshot.data!.data();

          passengerName =
              (userData?['fullName'] ?? 'Unknown Passenger')
                  .toString();
        }

        return Card(
          color: Colors.white,
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFFD5EAF0),
                      child: Icon(
                        Icons.person,
                        color: passengerTeal,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        passengerName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: passengerNavy,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isPaid
                            ? Colors.green.shade100
                            : Colors.orange.shade100,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        payment,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isPaid
                              ? Colors.green.shade800
                              : Colors.orange.shade800,
                        ),
                      ),
                    ),
                  ],
                ),

                const Divider(height: 24),

                detailRow(
                  Icons.location_on,
                  'Route',
                  'Virac → $destination',
                ),

                detailRow(
                  Icons.directions_bus,
                  'Van',
                  'Not assigned',
                ),

                detailRow(
                  Icons.access_time,
                  'Departure',
                  departure,
                ),

                detailRow(
                  Icons.event_seat,
                  'Seat Number',
                  seats is List
                      ? seats.join(', ')
                      : seats.toString(),
                ),

                detailRow(
                  Icons.payments,
                  'Total Fare',
                  '₱$totalFare',
                ),

                detailRow(
                  Icons.receipt_long,
                  'Booking Status',
                  bookingStatus,
                ),

                const SizedBox(height: 10),

                if (!isPaid)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        markAsPaid(
                          context,
                          booking.id,
                          passengerName,
                        );
                      },
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Mark as Paid'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: passengerTeal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 10,
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget detailRow(
    IconData icon,
    String title,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 19, color: passengerTeal),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: Text(
              title,
              style: const TextStyle(color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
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
      backgroundColor: const Color(0xFFF3F7F8),
      appBar: AppBar(
        title: const Text(
          'Passenger List',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: passengerTeal,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, dispatcherSnapshot) {
          if (dispatcherSnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!dispatcherSnapshot.hasData ||
              !dispatcherSnapshot.data!.exists) {
            return const Center(
              child: Text('Dispatcher account not found.'),
            );
          }

          final dispatcherData =
              dispatcherSnapshot.data!.data();

          final role = dispatcherData?['role'];

          final municipality =
              dispatcherData?['municipality']?.toString().trim();

          if (role != 'Dispatcher' ||
              municipality == null ||
              municipality.isEmpty) {
            return const Center(
              child: Text(
                'Invalid dispatcher account or municipality.',
              ),
            );
          }

          return StreamBuilder<
              QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('bookings')
                .where(
                  'destination',
                  isEqualTo: municipality,
                )
                .snapshots(),
            builder: (context, bookingSnapshot) {
              if (bookingSnapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Unable to load passenger records.\n${bookingSnapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (bookingSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final allBookings =
                  bookingSnapshot.data?.docs ?? [];

              final bookings = allBookings.where((booking) {
                return booking.data()['bookingStatus'] !=
                    'Cancelled';
              }).toList();

              final paidCount = bookings.where((booking) {
                return (booking.data()['paymentStatus'] ?? '')
                        .toString()
                        .toLowerCase() ==
                    'paid';
              }).length;

              final unpaidCount = bookings.where((booking) {
                return (booking.data()['paymentStatus'] ?? 'Unpaid')
                        .toString()
                        .toLowerCase() ==
                    'unpaid';
              }).length;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    '$municipality Passenger Records',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: passengerNavy,
                    ),
                  ),

                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: summaryCard(
                          'Passengers',
                          '${bookings.length}',
                          Icons.people,
                          passengerNavy,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: summaryCard(
                          'Paid',
                          '$paidCount',
                          Icons.check_circle,
                          Colors.green,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: summaryCard(
                          'Unpaid',
                          '$unpaidCount',
                          Icons.pending_actions,
                          Colors.orange,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  TextField(
                    controller: searchController,
                    onChanged: (value) {
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText:
                          'Search destination, departure, or seat',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Wrap(
                    spacing: 8,
                    children: ['All', 'Paid', 'Unpaid'].map((filter) {
                      return ChoiceChip(
                        label: Text(filter),
                        selected: selectedFilter == filter,
                        selectedColor: const Color(0xFFD5EAF0),
                        onSelected: (selected) {
                          setState(() {
                            selectedFilter = filter;
                          });
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Scheduled Departures',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: passengerNavy,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Always display both schedules.
                  for (final departure in departureTimes)
                    scheduleSection(departure, bookings),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
