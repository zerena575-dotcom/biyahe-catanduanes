
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const Color vanTeal = Color(0xFF087F8C);
const Color vanNavy = Color(0xFF163447);
const Color vanBackground = Color(0xFFF4F7F9);

class SeatSelectionScreen extends StatefulWidget {
  final String destination;
  final String departureTime;
  final int fare;

  const SeatSelectionScreen({
    super.key,
    required this.destination,
    required this.departureTime,
    required this.fare,
  });

  @override
  State<SeatSelectionScreen> createState() =>
      _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  final List<int> selectedSeats = [];

  bool isBooking = false;

  String normalizeTime(String time) {
    return time.replaceAll(' ', '').toUpperCase();
  }

  String seatReservationId(int seatNumber) {
    final destination = widget.destination
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toLowerCase();

    final time = normalizeTime(widget.departureTime)
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toLowerCase();

    return '${destination}_${time}_seat_$seatNumber';
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
      get seatReservationsStream {
    return FirebaseFirestore.instance
        .collection('seatReservations')
        .where('destination', isEqualTo: widget.destination)
        .snapshots();
  }

  Set<int> getOccupiedSeats(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> reservations,
  ) {
    final Set<int> occupied = {};

    for (final reservation in reservations) {
      final data = reservation.data();

      final reservationTime =
          normalizeTime(data['departureTime']?.toString() ?? '');

      if (reservationTime != normalizeTime(widget.departureTime)) {
        continue;
      }

      if (data['status'] != 'Reserved') continue;

      final seatNumber = data['seatNumber'];

      if (seatNumber is int) {
        occupied.add(seatNumber);
      }
    }

    return occupied;
  }

  Future<void> saveBooking() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login first.')),
      );
      return;
    }

    if (selectedSeats.isEmpty || isBooking) return;

    setState(() => isBooking = true);

    try {
      final seatsToSave = List<int>.from(selectedSeats)..sort();
      final firestore = FirebaseFirestore.instance;

      final bookingRef = firestore.collection('bookings').doc();

      final reservationRefs = seatsToSave.map((seatNumber) {
        return firestore
            .collection('seatReservations')
            .doc(seatReservationId(seatNumber));
      }).toList();

      await firestore.runTransaction((transaction) async {
        // Check all seats before saving anything.
        final existingReservations = [];

        for (final reservationRef in reservationRefs) {
          existingReservations.add(
            await transaction.get(reservationRef),
          );
        }

        for (final reservation in existingReservations) {
          if (reservation.exists &&
              reservation.data()?['status'] == 'Reserved') {
            throw Exception(
              'One or more selected seats are already reserved. '
              'Please choose another seat.',
            );
          }
        }

        // Save booking.
        transaction.set(bookingRef, {
          'userId': user.uid,
          'destination': widget.destination,
          'departureTime': widget.departureTime,
          'seats': seatsToSave,
          'farePerSeat': widget.fare,
          'totalFare': widget.fare * seatsToSave.length,
          'paymentStatus': 'Unpaid',
          'bookingStatus': 'Pending',
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Save each reserved seat.
        for (int i = 0; i < seatsToSave.length; i++) {
          transaction.set(reservationRefs[i], {
            'ownerUid': user.uid,
            'destination': widget.destination,
            'departureTime': widget.departureTime,
            'seatNumber': seatsToSave[i],
            'status': 'Reserved',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      });

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            icon: const Icon(
              Icons.check_circle_rounded,
              color: vanTeal,
              size: 55,
            ),
            title: const Text(
              'Reservation Saved!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: vanNavy,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              'Destination: ${widget.destination}\n'
              'Departure: ${widget.departureTime}\n'
              'Seats: ${seatsToSave.join(', ')}\n'
              'Total: ₱${widget.fare * seatsToSave.length}\n\n'
              'Please pay at the terminal before boarding.',
              style: const TextStyle(height: 1.6),
            ),
            actions: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vanTeal,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('OK'),
                ),
              ),
            ],
          );
        },
      );

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;

      String errorMessage = e.toString();

      if (errorMessage.contains('already reserved')) {
        errorMessage = errorMessage.replaceFirst('Exception: ', '');
      } else {
        errorMessage = 'Failed to save reservation: $errorMessage';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isBooking = false);
      }
    }
  }

  Widget seat(int number, Set<int> occupiedSeats) {
    final isSelected = selectedSeats.contains(number);
    final isOccupied = occupiedSeats.contains(number);

    final Color seatColor = isOccupied
        ? Colors.grey.shade400
        : isSelected
            ? vanTeal
            : Colors.white;

    return InkWell(
      onTap: isOccupied || isBooking
          ? null
          : () {
              setState(() {
                if (isSelected) {
                  selectedSeats.remove(number);
                } else {
                  selectedSeats.add(number);
                }
              });
            },
      borderRadius: BorderRadius.circular(11),
      child: Container(
        width: 55,
        height: 59,
        decoration: BoxDecoration(
          color: seatColor,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isOccupied
                ? Colors.grey
                : isSelected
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
              color: isOccupied || isSelected
                  ? Colors.white
                  : vanTeal,
              size: 25,
            ),
            Text(
              '$number',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: isOccupied || isSelected
                    ? Colors.white
                    : vanNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget seatRow(
    int left1,
    int left2,
    int right1,
    int right2,
    Set<int> occupiedSeats,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          seat(left1, occupiedSeats),
          seat(left2, occupiedSeats),
          const SizedBox(width: 24),
          seat(right1, occupiedSeats),
          seat(right2, occupiedSeats),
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
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: vanNavy,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget driverArea(Set<int> occupiedSeats) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFB7D8DC)),
      ),
      child: Row(
        children: [
          Container(
            width: 55,
            height: 59,
            decoration: BoxDecoration(
              color: const Color(0xFFD5EAF0),
              borderRadius: BorderRadius.circular(11),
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
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                seat(1, occupiedSeats),
                seat(2, occupiedSeats),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget tripInformation() {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [vanTeal, vanNavy],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR TRIP DETAILS',
            style: TextStyle(
              color: Colors.white70,
              letterSpacing: 1.5,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Virac → ${widget.destination}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                color: Colors.white70,
                size: 18,
              ),
              const SizedBox(width: 7),
              Text(
                widget.departureTime,
                style: const TextStyle(color: Colors.white),
              ),
              const Spacer(),
              Text(
                '₱${widget.fare} / seat',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget reservationSummary(List<int> sortedSeats) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(23),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Selected seats',
                    style: TextStyle(
                      color: vanNavy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  sortedSeats.isEmpty
                      ? 'None'
                      : sortedSeats.join(', '),
                  style: const TextStyle(
                    color: vanTeal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total fare',
                    style: TextStyle(color: Colors.blueGrey),
                  ),
                ),
                Text(
                  '₱${widget.fare * selectedSeats.length}',
                  style: const TextStyle(
                    color: vanTeal,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: selectedSeats.isEmpty || isBooking
                    ? null
                    : saveBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: vanTeal,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade400,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: isBooking
                    ? const SizedBox(
                        width: 23,
                        height: 23,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Text(
                        'Continue Reservation',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedSeats = List<int>.from(selectedSeats)..sort();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: seatReservationsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: vanBackground,
            appBar: AppBar(
              title: const Text('Choose Your Seat'),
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
                      size: 45,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Unable to load seat availability.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: vanTeal),
            ),
          );
        }

        final reservations = snapshot.data?.docs ?? [];
        final occupiedSeats = getOccupiedSeats(reservations);
        final availableCount = 14 - occupiedSeats.length;

        return Scaffold(
          backgroundColor: vanBackground,
          appBar: AppBar(
            backgroundColor: vanTeal,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: const Text(
              'Choose Your Seat',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    tripInformation(),

                    const SizedBox(height: 22),

                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Select Your Seat',
                            style: TextStyle(
                              color: vanNavy,
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE4F4F3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$availableCount available',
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
                      'Tap an available seat inside the van.',
                      style: TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // VAN SEAT LAYOUT
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(
                          color: const Color(0xFFE0E8EA),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.directions_bus_rounded,
                                color: vanTeal,
                                size: 18,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'VAN SEAT LAYOUT',
                                style: TextStyle(
                                  color: vanNavy,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          driverArea(occupiedSeats),
                          const SizedBox(height: 14),
                          seatRow(3, 4, 5, 6, occupiedSeats),
                          seatRow(7, 8, 9, 10, occupiedSeats),
                          seatRow(11, 12, 13, 14, occupiedSeats),
                          const SizedBox(height: 17),
                          const Divider(),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 17,
                            runSpacing: 10,
                            children: [
                              legend(Colors.white, 'Available'),
                              legend(vanTeal, 'Selected'),
                              legend(
                                Colors.grey.shade400,
                                'Occupied',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE4F4F3),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: vanTeal,
                            size: 20,
                          ),
                          SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Gray seats are already reserved. '
                              'Choose from the available seats.',
                              style: TextStyle(
                                color: vanNavy,
                                fontSize: 11,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              reservationSummary(sortedSeats),
            ],
          ),
        );
      },
    );
  }
}
