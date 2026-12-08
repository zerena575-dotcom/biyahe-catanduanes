
import 'package:flutter/material.dart';
import 'seat_selection.dart';

const Color tripsTeal = Color(0xFF087F8C);
const Color tripsNavy = Color(0xFF163447);
const Color tripsBackground = Color(0xFFF4F7F9);

class AvailableTripsScreen extends StatefulWidget {
  const AvailableTripsScreen({super.key});

  @override
  State<AvailableTripsScreen> createState() =>
      _AvailableTripsScreenState();
}

class _AvailableTripsScreenState extends State<AvailableTripsScreen> {
  final PageController _pageController =
      PageController(viewportFraction: 0.90);

  int currentPage = 0;

  final List<Map<String, dynamic>> destinations = const [
    {
      'name': 'Viga',
      'fare': 150,
      'image': 'assets/municipalities/viga.png',
      'isAsset': true,
    },
   {
  'name': 'Pandan',
  'fare': 180,
  'image': 'assets/municipalities/pandan.jpg',
  'isAsset': true,
},
    {
      'name': 'Bagamanoc',
      'fare': 150,
      'image': 'assets/municipalities/bagamanoc.jpg',
      'isAsset': true,
    },
    {
      'name': 'Caramoran',
      'fare': 180,
      'image': 'assets/municipalities/caramoran.jpg',
      'isAsset': true,
    },
    {
      'name': 'Baras',
      'fare': 100,
      'image': 'assets/municipalities/baras.jpg',
      'isAsset': true,
    },
    {
      'name': 'Gigmoto',
      'fare': 150,
      'image': 'assets/municipalities/gigmoto.jpg',
      'isAsset': true,
    },
    {
      'name': 'San Andres',
      'fare': 50,
      'image': 'assets/municipalities/san_andres.jpg',
      'isAsset': true,
    
    }
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void changePage(int index) {
    if (index < 0 || index >= destinations.length) return;

    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tripsBackground,
      appBar: AppBar(
        backgroundColor: tripsTeal,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Available Van Trips',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 20),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Where are you going?',
              style: TextStyle(
                color: tripsNavy,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 7),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Choose your destination and preferred departure time.',
              style: TextStyle(
                color: Colors.blueGrey,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 22),

          // PICK-UP LOCATION
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: const Color(0xFFE4F4F3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.location_on_rounded,
                      color: tripsTeal,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PICK-UP LOCATION',
                          style: TextStyle(
                            color: Colors.blueGrey,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'San Isidro Van Terminal',
                          style: TextStyle(
                            color: tripsNavy,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Catanduanes',
                          style: TextStyle(
                            color: Colors.blueGrey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.directions_bus_rounded,
                    color: tripsTeal,
                    size: 30,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 25),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Available Destinations',
                  style: TextStyle(
                    color: tripsNavy,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${destinations.length} Routes',
                  style: const TextStyle(
                    color: tripsTeal,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 7),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(
                  Icons.swipe_rounded,
                  size: 16,
                  color: tripsTeal,
                ),
                SizedBox(width: 5),
                Text(
                  'Explore destinations using the arrows or swipe',
                  style: TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          // HORIZONTAL DESTINATION CARDS
          SizedBox(
            height: 230,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous destination',
                  onPressed: currentPage > 0
                      ? () => changePage(currentPage - 1)
                      : null,
                  icon: const Icon(
                    Icons.arrow_back_ios_rounded,
                    color: tripsTeal,
                    size: 22,
                  ),
                ),

                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    physics: const PageScrollPhysics(),
                    itemCount: destinations.length,
                    onPageChanged: (index) {
                      setState(() {
                        currentPage = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      final destination = destinations[index];

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 5,
                        ),
                        child: destinationCard(
                          context: context,
                          name: destination['name'] as String,
                          fare: destination['fare'] as int,
                          image: destination['image'] as String,
                          isAsset: destination['isAsset'] as bool,
                        ),
                      );
                    },
                  ),
                ),

                IconButton(
                  tooltip: 'Next destination',
                  onPressed: currentPage < destinations.length - 1
                      ? () => changePage(currentPage + 1)
                      : null,
                  icon: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: tripsTeal,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // PAGE INDICATOR
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              destinations.length,
              (index) {
                final isSelected = currentPage == index;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 7,
                  width: isSelected ? 22 : 7,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? tripsTeal
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 25),

          // FOOTER NOTE
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: tripsTeal,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Select your preferred departure time to continue '
                      'to seat selection. Please confirm actual schedules '
                      'with the terminal.',
                      style: TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget destinationCard({
    required BuildContext context,
    required String name,
    required int fare,
    required String image,
    required bool isAsset,
  }) {
    return GestureDetector(
      onTap: () {
        showDepartureDialog(
          context: context,
          destination: name,
          fare: fare,
        );
      },
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.13),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (isAsset)
                Image.asset(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return imagePlaceholder();
                  },
                )
              else
                Image.network(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return imagePlaceholder();
                  },
                ),

              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.08),
                      Colors.black.withOpacity(0.72),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.22),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'CATANDUANES',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      name.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.payments_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '₱$fare / passenger',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget imagePlaceholder() {
    return Container(
      color: tripsTeal,
      child: const Icon(
        Icons.landscape_rounded,
        color: Colors.white54,
        size: 55,
      ),
    );
  }

  void showDepartureDialog({
    required BuildContext context,
    required String destination,
    required int fare,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(25),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                destination.toUpperCase(),
                style: const TextStyle(
                  color: tripsNavy,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'San Isidro Van Terminal  →  $destination',
                style: const TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  const Icon(
                    Icons.payments_outlined,
                    color: tripsTeal,
                    size: 19,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Fare: ₱$fare per passenger',
                    style: const TextStyle(
                      color: tripsTeal,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'SELECT DEPARTURE TIME',
                style: TextStyle(
                  color: tripsNavy,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: departureButton(
                      context: sheetContext,
                      destination: destination,
                      fare: fare,
                      time: '7:00 AM',
                      icon: Icons.wb_sunny_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: departureButton(
                      context: sheetContext,
                      destination: destination,
                      fare: fare,
                      time: '2:00 PM',
                      icon: Icons.wb_twilight_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget departureButton({
    required BuildContext context,
    required String destination,
    required int fare,
    required String time,
    required IconData icon,
  }) {
    return OutlinedButton(
      onPressed: () {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SeatSelectionScreen(
              destination: destination,
              departureTime: time,
              fare: fare,
            ),
          ),
        );
      },
      style: OutlinedButton.styleFrom(
        foregroundColor: tripsTeal,
        side: const BorderSide(
          color: tripsTeal,
          width: 1.2,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 5,
          vertical: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 17),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              time,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
