
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'available_trips.dart';
import 'my_bookings.dart';

const Color dashboardTeal = Color(0xFF087F8C);
const Color dashboardNavy = Color(0xFF163447);
const Color dashboardBackground = Color(0xFFF4F7F9);

class PassengerDashboard extends StatelessWidget {
  const PassengerDashboard({super.key});

  Future<void> logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text(
          'Are you sure you want to log out?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: dashboardTeal,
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: dashboardBackground,
      appBar: AppBar(
        backgroundColor: dashboardTeal,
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
                fontWeight: FontWeight.bold,
                fontSize: 18,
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
      body: user == null
          ? const Center(
              child: Text('Please log in first.'),
            )
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, userSnapshot) {
                final userData = userSnapshot.data?.data();

                final fullName =
                    userData?['fullName']?.toString().trim() ?? '';

                final firstName = fullName.isEmpty
                    ? 'Passenger'
                    : fullName.split(' ').first;

                return StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('bookings')
                      .where('userId', isEqualTo: user.uid)
                      .snapshots(),
                  builder: (context, bookingSnapshot) {
                    final allBookings =
                        bookingSnapshot.data?.docs ?? [];

                    final activeBookings =
                        allBookings.where((booking) {
                      final status =
                          booking.data()['bookingStatus']
                              ?.toString()
                              .toLowerCase();

                      return status != 'cancelled';
                    }).length;

                    final pendingBookings =
                        allBookings.where((booking) {
                      final data = booking.data();

                      return (data['bookingStatus'] ?? '')
                                  .toString()
                                  .toLowerCase() ==
                              'pending' &&
                          (data['paymentStatus'] ?? '')
                                  .toString()
                                  .toLowerCase() ==
                              'unpaid';
                    }).length;

                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          // WELCOME HEADER
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(
                              22, 24, 22, 28,
                            ),
                            decoration: const BoxDecoration(
                              color: dashboardTeal,
                              borderRadius: BorderRadius.only(
                                bottomLeft: Radius.circular(28),
                                bottomRight: Radius.circular(28),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'WELCOME BACK,',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    letterSpacing: 2,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '$firstName!',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 29,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding:
                                          const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withOpacity(0.16),
                                        borderRadius:
                                            BorderRadius.circular(16),
                                      ),
                                      child: const Icon(
                                        Icons.person_rounded,
                                        color: Colors.white,
                                        size: 29,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  user.email ??
                                      'Passenger account',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 22),

                                // TRIP BOOKING BANNER
                                Container(
                                  width: double.infinity,
                                  padding:
                                      const EdgeInsets.all(19),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Ready for your next trip?',
                                              style: TextStyle(
                                                color: dashboardNavy,
                                                fontSize: 18,
                                                fontWeight:
                                                    FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 7),
                                            const Text(
                                              'Choose your destination and reserve your van seat.',
                                              style: TextStyle(
                                                color: Colors.blueGrey,
                                                fontSize: 12,
                                                height: 1.5,
                                              ),
                                            ),
                                            const SizedBox(height: 15),
                                            ElevatedButton(
                                              onPressed: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        const AvailableTripsScreen(),
                                                  ),
                                                );
                                              },
                                              style: ElevatedButton
                                                  .styleFrom(
                                                backgroundColor:
                                                    dashboardTeal,
                                                foregroundColor:
                                                    Colors.white,
                                                elevation: 0,
                                                padding:
                                                    const EdgeInsets
                                                        .symmetric(
                                                  horizontal: 16,
                                                  vertical: 11,
                                                ),
                                                shape:
                                                    RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius
                                                          .circular(10),
                                                ),
                                              ),
                                              child: const Text(
                                                'Book a Trip',
                                                style: TextStyle(
                                                  fontWeight:
                                                      FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.directions_bus_filled,
                                        color: dashboardTeal,
                                        size: 65,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              20, 23, 20, 20,
                            ),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                // BOOKING SUMMARY
                                const Text(
                                  'My Trip Summary',
                                  style: TextStyle(
                                    color: dashboardNavy,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 13),
                                Row(
                                  children: [
                                    Expanded(
                                      child: summaryCard(
                                        title: 'Active Bookings',
                                        value: bookingSnapshot.hasData
                                            ? '$activeBookings'
                                            : '--',
                                        icon: Icons.confirmation_number,
                                        color: dashboardTeal,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: summaryCard(
                                        title: 'Pending Payment',
                                        value: bookingSnapshot.hasData
                                            ? '$pendingBookings'
                                            : '--',
                                        icon: Icons.pending_actions,
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 26),

                                // SERVICES
                                const Text(
                                  'Passenger Services',
                                  style: TextStyle(
                                    color: dashboardNavy,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const Text(
                                  'Everything you need for your journey.',
                                  style: TextStyle(
                                    color: Colors.blueGrey,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 15),

                                serviceCard(
                                  icon: Icons.directions_bus_rounded,
                                  title: 'Available Van Trips',
                                  description:
                                      'View destinations, schedules and fares.',
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const AvailableTripsScreen(),
                                      ),
                                    );
                                  },
                                ),

                                const SizedBox(height: 12),

                                serviceCard(
                                  icon: Icons.confirmation_number_rounded,
                                  title: 'My Bookings',
                                  description:
                                      'Check your reservations and payment status.',
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const MyBookingsScreen(),
                                      ),
                                    );
                                  },
                                ),

                                const SizedBox(height: 12),

                                serviceCard(
                                  icon: Icons.person_rounded,
                                  title: 'My Profile',
                                  description:
                                      'Manage your personal information.',
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const PassengerProfileScreen(),
                                      ),
                                    );
                                  },
                                ),

                                const SizedBox(height: 28),

                                // FOOTER
                                Center(
                                  child: Column(
                                    children: const [
                                      Icon(
                                        Icons.directions_bus_outlined,
                                        color: dashboardTeal,
                                        size: 29,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'SAN ISIDRO VAN TERMINAL',
                                        style: TextStyle(
                                          color: dashboardNavy,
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
                                const SizedBox(height: 12),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 17,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget serviceCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                height: 51,
                width: 51,
                decoration: BoxDecoration(
                  color: const Color(0xFFE4F4F3),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: dashboardTeal,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: dashboardNavy,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: dashboardTeal,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// PASSENGER PROFILE SCREEN

class PassengerProfileScreen extends StatefulWidget {
  const PassengerProfileScreen({super.key});

  @override
  State<PassengerProfileScreen> createState() =>
      _PassengerProfileScreenState();
}

class _PassengerProfileScreenState
    extends State<PassengerProfileScreen> {
  final user = FirebaseAuth.instance.currentUser;

  final nameController = TextEditingController();
  final contactController = TextEditingController();

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    if (user == null) {
      if (mounted) {
        setState(() => isLoading = false);
      }
      return;
    }

    try {
      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .get();

      final data = document.data();

      nameController.text =
          data?['fullName']?.toString() ?? '';
      contactController.text =
          data?['contactNumber']?.toString() ?? '';
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to load profile: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> saveProfile() async {
    if (user == null) return;

    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your full name.'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .set({
        'fullName': nameController.text.trim(),
        'email': user!.email ?? '',
        'role': 'Passenger',
        'contactNumber': contactController.text.trim(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: dashboardTeal,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update profile: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text(
          'Are you sure you want to log out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: dashboardTeal,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  void dispose() {
    nameController.dispose();
    contactController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in first.')),
      );
    }

    return Scaffold(
      backgroundColor: dashboardBackground,
      appBar: AppBar(
        backgroundColor: dashboardTeal,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: dashboardTeal,
              ),
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(
                      20, 20, 20, 35,
                    ),
                    decoration: const BoxDecoration(
                      color: dashboardTeal,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(30),
                        bottomRight: Radius.circular(30),
                      ),
                    ),
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 47,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.person_rounded,
                            size: 58,
                            color: dashboardTeal,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          nameController.text.trim().isEmpty
                              ? 'Passenger'
                              : nameController.text.trim(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          user!.email ?? '',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'PASSENGER ACCOUNT',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Personal Information',
                          style: TextStyle(
                            color: dashboardNavy,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              profileField(
                                label: 'Full Name',
                                icon: Icons.person_outline,
                                controller: nameController,
                              ),
                              const SizedBox(height: 18),
                              profileField(
                                label: 'Email Address',
                                icon: Icons.email_outlined,
                                initialValue: user!.email ?? '',
                                readOnly: true,
                              ),
                              const SizedBox(height: 18),
                              profileField(
                                label: 'Contact Number',
                                icon: Icons.phone_outlined,
                                controller: contactController,
                                keyboardType: TextInputType.phone,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: isSaving ? null : saveProfile,
                            icon: isSaving
                                ? const SizedBox(
                                    height: 19,
                                    width: 19,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: Text(
                              isSaving
                                  ? 'Saving...'
                                  : 'Save Changes',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: dashboardTeal,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 13),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: logout,
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text('Log Out'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(
                                color: Color(0xFFFFCDD2),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget profileField({
    required String label,
    required IconData icon,
    TextEditingController? controller,
    String? initialValue,
    bool readOnly = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      initialValue: controller == null ? initialValue : null,
      readOnly: readOnly,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          icon,
          color: dashboardTeal,
        ),
        filled: true,
        fillColor: const Color(0xFFF7FAFB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFE5ECEF),
          ),
        ),
      ),
    );
  }
}
