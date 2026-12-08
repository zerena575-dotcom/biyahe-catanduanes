
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'passenger_list.dart';

const Color vanTeal = Color(0xFF087F8C);
const Color vanNavy = Color(0xFF163447);
const Color vanBackground = Color(0xFFF3F7F8);

class DispatcherDashboard extends StatefulWidget {
  const DispatcherDashboard({super.key});

  @override
  State<DispatcherDashboard> createState() =>
      _DispatcherDashboardState();
}

class _DispatcherDashboardState extends State<DispatcherDashboard> {
  String municipality = '';
  String dispatcherName = 'Dispatcher';
  bool isLoading = true;
  String? errorMessage;

  final List<Map<String, String>> schedules = const [
    {
      'id': 'Van 1',
      'departure': '7:00 AM',
    },
    {
      'id': 'Van 2',
      'departure': '2:00 PM',
    },
  ];

  @override
  void initState() {
    super.initState();
    loadDispatcherData();
  }

  Future<void> loadDispatcherData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('No logged-in account found.');
      }

      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!document.exists) {
        throw Exception('Dispatcher account was not found.');
      }

      final data = document.data()!;

      if (data['role'] != 'Dispatcher') {
        throw Exception(
          'This account is not authorized as Dispatcher.',
        );
      }

      final assignedMunicipality =
          data['municipality']?.toString().trim() ?? '';

      if (assignedMunicipality.isEmpty) {
        throw Exception(
          'No municipality assigned to this Dispatcher.',
        );
      }

      if (!mounted) return;

      setState(() {
        municipality = assignedMunicipality;
        dispatcherName =
            data['fullName']?.toString().trim().isNotEmpty == true
                ? data['fullName'].toString().trim()
                : 'Dispatcher';
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  String normalizeTime(String value) {
    return value.trim().toUpperCase().replaceAll(' ', '');
  }

  Set<int> getReservedSeats(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> bookings,
    String departure,
  ) {
    final Set<int> reserved = {};

    for (final booking in bookings) {
      final data = booking.data();

      final savedTime =
          data['departureTime']?.toString() ?? '';

      if (normalizeTime(savedTime) !=
          normalizeTime(departure)) {
        continue;
      }

      if (data['bookingStatus'] == 'Cancelled') {
        continue;
      }

      final seats = data['seats'];

      if (seats is List) {
        for (final item in seats) {
          final number = int.tryParse(item.toString());

          if (number != null && number >= 1 && number <= 14) {
            reserved.add(number);
          }
        }
      }
    }

    return reserved;
  }

  Future<void> logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text('Log Out'),
        content: const Text(
          'Are you sure you want to log out of your dispatcher account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: vanTeal,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void openPassengerList() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PassengerListScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: vanBackground,
        body: Center(
          child: CircularProgressIndicator(color: vanTeal),
        ),
      );
    }

    if (errorMessage != null) {
      return Scaffold(
        backgroundColor: vanBackground,
        appBar: AppBar(
          title: const Text('Dispatcher Dashboard'),
          backgroundColor: vanTeal,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 50,
                ),
                const SizedBox(height: 12),
                Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: loadDispatcherData,
                  child: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: vanBackground,
      appBar: AppBar(
        backgroundColor: vanTeal,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Row(
          children: [
            Icon(
              Icons.directions_bus_rounded,
              color: Colors.white,
              size: 27,
            ),
            SizedBox(width: 9),
            Text(
              'Biyahe Catanduanes',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Log Out',
            onPressed: () => logout(context),
            icon: const Icon(
              Icons.logout_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('destination', isEqualTo: municipality)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load van records.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: vanTeal),
            );
          }

          final allBookings = snapshot.data?.docs ?? [];

          final bookings = allBookings.where((booking) {
            return booking.data()['bookingStatus'] != 'Cancelled';
          }).toList();

          final reservedBySchedule = <String, Set<int>>{};

          for (final schedule in schedules) {
            final departure = schedule['departure']!;

            reservedBySchedule[departure] =
                getReservedSeats(bookings, departure);
          }

          final totalReserved = reservedBySchedule.values.fold<int>(
            0,
            (total, seats) => total + seats.length,
          );

          final totalSeats = schedules.length * 14;
          final totalVacant =
              (totalSeats - totalReserved).clamp(0, totalSeats);

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 25),
            children: [
              // WELCOME HEADER
              Container(
                padding: const EdgeInsets.all(21),
                decoration: BoxDecoration(
                  color: vanNavy,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: vanNavy.withOpacity(0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'DISPATCHER DASHBOARD',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 10,
                                  letterSpacing: 1.8,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Text(
                                'Hello, $dispatcherName!',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                'Manage your van operations and passenger reservations.',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          height: 58,
                          width: 58,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.13),
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: const Icon(
                            Icons.directions_bus_filled_rounded,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                          const SizedBox(width: 9),
                          const Text(
                            'Assigned Municipality:',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              municipality,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // SUMMARY
              const Text(
                'Operations Overview',
                style: TextStyle(
                  color: vanNavy,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 13),

              Row(
                children: [
                  Expanded(
                    child: summaryCard(
                      'Total Vans',
                      '${schedules.length}',
                      Icons.directions_bus_rounded,
                      vanTeal,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: summaryCard(
                      'Reserved',
                      '$totalReserved',
                      Icons.event_seat_rounded,
                      Colors.orange.shade700,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: summaryCard(
                      'Vacant',
                      '$totalVacant',
                      Icons.check_circle_outline_rounded,
                      Colors.green.shade700,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 23),

              // PASSENGER LIST SHORTCUT
              Material(
                color: vanTeal,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: openPassengerList,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 17,
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: 45,
                          width: 45,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.17),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.people_alt_rounded,
                            color: Colors.white,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 13),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Passenger List',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'View passenger bookings and payments',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // VAN SCHEDULES
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Van Management',
                      style: TextStyle(
                        color: vanNavy,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCEFF0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${schedules.length} Vans',
                      style: const TextStyle(
                        color: vanTeal,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              const Text(
                'Monitor seat availability for each departure.',
                style: TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 15),

              ...schedules.map((schedule) {
                final vanName = schedule['id']!;
                final departure = schedule['departure']!;

                final reserved =
                    reservedBySchedule[departure] ?? <int>{};

                final reservedCount = reserved.length;
                final vacant =
                    (14 - reservedCount).clamp(0, 14);

                final isFull = vacant == 0;

                return vanCard(
                  vanName: vanName,
                  departure: departure,
                  reserved: reserved,
                  vacant: vacant,
                  isFull: isFull,
                );
              }),

              const SizedBox(height: 15),

              // FOOTER
              const Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.directions_bus_outlined,
                      color: vanTeal,
                      size: 28,
                    ),
                    SizedBox(height: 7),
                    Text(
                      'SAN ISIDRO VAN TERMINAL',
                      style: TextStyle(
                        color: vanNavy,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'CATANDUANES',
                      style: TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 10,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 11),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget vanCard({
    required String vanName,
    required String departure,
    required Set<int> reserved,
    required int vacant,
    required bool isFull,
  }) {
    final reservedCount = reserved.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 51,
                width: 51,
                decoration: BoxDecoration(
                  color: const Color(0xFFE4F4F3),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.directions_bus_filled_rounded,
                  color: vanTeal,
                  size: 28,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vanName,
                      style: const TextStyle(
                        color: vanNavy,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Virac → $municipality',
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: vanTeal,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          departure,
                          style: const TextStyle(
                            color: vanTeal,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isFull
                      ? Colors.red.shade50
                      : Colors.green.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isFull ? 'FULL' : 'AVAILABLE',
                  style: TextStyle(
                    color: isFull
                        ? Colors.red.shade700
                        : Colors.green.shade700,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 19),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // SEAT COUNTS
          Row(
            children: [
              Expanded(
                child: seatCount(
                  'Reserved Seats',
                  '$reservedCount',
                  vanTeal,
                  Icons.event_seat_rounded,
                ),
              ),
              Expanded(
                child: seatCount(
                  'Vacant Seats',
                  '$vacant',
                  Colors.green.shade700,
                  Icons.check_circle_outline_rounded,
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          // PROGRESS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Seat Occupancy',
                style: TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 11,
                ),
              ),
              Text(
                '$reservedCount / 14 seats',
                style: const TextStyle(
                  color: vanNavy,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: reservedCount / 14,
              minHeight: 8,
              backgroundColor: const Color(0xFFE8EFF1),
              color: isFull ? Colors.red : vanTeal,
            ),
          ),

          const SizedBox(height: 17),

          SizedBox(
            width: double.infinity,
            height: 45,
            child: ElevatedButton.icon(
              onPressed: () {
                final sortedSeats = reserved.toList()..sort();

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => VanSeatDetailsScreen(
                      vanName: vanName,
                      destination: municipality,
                      departure: departure,
                      reservedSeats: sortedSeats,
                    ),
                  ),
                );
              },
              icon: const Icon(
                Icons.event_seat_rounded,
                size: 19,
              ),
              label: const Text(
                'View Seat Layout',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: vanTeal,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget seatCount(
    String title,
    String value,
    Color color,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(icon, color: color, size: 21),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// VAN SEAT DETAILS SCREEN

class VanSeatDetailsScreen extends StatelessWidget {
  final String vanName;
  final String destination;
  final String departure;
  final List<int> reservedSeats;

  const VanSeatDetailsScreen({
    super.key,
    required this.vanName,
    required this.destination,
    required this.departure,
    required this.reservedSeats,
  });

  Widget seat(int number) {
    final isReserved = reservedSeats.contains(number);

    return Container(
      width: 55,
      height: 57,
      decoration: BoxDecoration(
        color: isReserved ? vanTeal : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isReserved
              ? vanTeal
              : const Color(0xFFB7D8DC),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_seat_rounded,
            color: isReserved ? Colors.white : vanTeal,
            size: 25,
          ),
          Text(
            '$number',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: isReserved ? Colors.white : vanNavy,
            ),
          ),
        ],
      ),
    );
  }

  Widget seatRow(int a, int b, int c, int d) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          seat(a),
          seat(b),
          const SizedBox(width: 24),
          seat(c),
          seat(d),
        ],
      ),
    );
  }

  Widget legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 17,
          height: 17,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: Colors.grey.shade400),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: vanNavy,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vacant = (14 - reservedSeats.length).clamp(0, 14);

    return Scaffold(
      backgroundColor: vanBackground,
      appBar: AppBar(
        title: Text(
          '$vanName Seat Layout',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: vanTeal,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(17),
        children: [
          // TRIP DETAILS
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: vanNavy,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TRIP INFORMATION',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 10,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  'Virac → $destination',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      color: Colors.white70,
                      size: 16,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      departure,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    Expanded(
                      child: tripCount(
                        'Reserved',
                        '${reservedSeats.length}',
                        Colors.white,
                      ),
                    ),
                    Expanded(
                      child: tripCount(
                        'Vacant',
                        '$vacant',
                        const Color(0xFF9BE0BD),
                      ),
                    ),
                    Expanded(
                      child: tripCount(
                        'Capacity',
                        '14',
                        Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 19),

          // SEAT LAYOUT
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Text(
                  'Van Seat Layout',
                  style: TextStyle(
                    color: vanNavy,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  '14 Passenger Seats',
                  style: TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 20),

                // DRIVER AREA
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F7F8),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: const Color(0xFFB7D8DC),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 55,
                        height: 57,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD5EAF0),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: vanTeal),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.airline_seat_recline_extra,
                              color: vanNavy,
                              size: 25,
                            ),
                            Text(
                              'DRIVER',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: vanNavy,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      seat(1),
                      const SizedBox(width: 10),
                      seat(2),
                    ],
                  ),
                ),

                const SizedBox(height: 19),

                seatRow(3, 4, 5, 6),
                seatRow(7, 8, 9, 10),
                seatRow(11, 12, 13, 14),

                const SizedBox(height: 22),

                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 17,
                  runSpacing: 12,
                  children: [
                    legend(Colors.white, 'Vacant'),
                    legend(vanTeal, 'Reserved'),
                    legend(
                      const Color(0xFFD5EAF0),
                      'Driver',
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          const Center(
            child: Text(
              'Seat availability updates based on passenger bookings.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.blueGrey,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget tripCount(String title, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
