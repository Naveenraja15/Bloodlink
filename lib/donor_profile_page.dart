import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class DonorProfilePage extends StatefulWidget {
  const DonorProfilePage({super.key});

  @override
  State<DonorProfilePage> createState() => _DonorProfilePageState();
}

class _DonorProfilePageState extends State<DonorProfilePage> {
  bool isLoading = true;
  bool isAvailable = true;
  bool isAutoLocationEnabled = false;
  DocumentSnapshot<Map<String, dynamic>>? donorData;

  @override
  void initState() {
    super.initState();
    _loadDonorData();
  }

  Future<void> _loadDonorData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc =
            await FirebaseFirestore.instance
                .collection('donors')
                .doc(user.uid)
                .get();

        if (doc.exists && doc.data() != null) {
          setState(() {
            donorData = doc;
            isAvailable = doc.data()!['available'] ?? true;
            isAutoLocationEnabled = doc.data()!['autoUpdateLocation'] ?? false;
            isLoading = false;
          });
        } else {
          setState(() => isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No donor data found. Please register first.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _toggleAvailability(bool value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && donorData != null) {
      await FirebaseFirestore.instance
          .collection('donors')
          .doc(user.uid)
          .update({'available': value});
      setState(() => isAvailable = value);
    }
  }

  void _toggleAutoLocation(bool value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && donorData != null) {
      setState(() => isAutoLocationEnabled = value);
      await FirebaseFirestore.instance
          .collection('donors')
          .doc(user.uid)
          .update({'autoUpdateLocation': value});

      if (value) {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        await FirebaseFirestore.instance
            .collection('donors')
            .doc(user.uid)
            .update({
              'latitude': position.latitude,
              'longitude': position.longitude,
              'timestamp': Timestamp.now(),
            });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (donorData == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("My Donor Profile")),
        body: const Center(child: Text("No profile data found.")),
      );
    }

    final data = donorData!.data()!;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('My Donor Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/blood_background.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.3),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  kToolbarHeight + 64,
                  16,
                  24,
                ),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(
                          0.85,
                        ), // light dull white
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 12,
                            spreadRadius: 3,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          profileRow(Icons.person, 'Name', data['name']),
                          profileRow(Icons.email, 'Email', data['email']),
                          profileRow(Icons.phone, 'Phone', data['phone']),
                          profileRow(
                            Icons.location_on,
                            'Location',
                            data['location'],
                          ),
                          profileRow(
                            Icons.bloodtype,
                            'Blood Group',
                            data['bloodGroup'],
                          ),
                          const SizedBox(height: 20),
                          switchCard(
                            title: 'Availability',
                            icon: Icons.access_time,
                            value: isAvailable,
                            onChanged: _toggleAvailability,
                            activeColor: Colors.redAccent,
                          ),
                          const SizedBox(height: 10),
                          switchCard(
                            title: 'Auto-Update Location',
                            icon: Icons.gps_fixed,
                            value: isAutoLocationEnabled,
                            onChanged: _toggleAutoLocation,
                            activeColor: Colors.redAccent,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    actionButton(
                      icon: Icons.location_on,
                      text: "Nearby Blood Requests",
                      onPressed: () {},
                    ),
                    const SizedBox(height: 16),
                    actionButton(
                      icon: Icons.notifications_active,
                      text: "Notification Settings",
                      onPressed: () {},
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

  Widget profileRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: const Color.fromARGB(255, 177, 0, 0)),
          const SizedBox(width: 12),
          Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget switchCard({
    required String title,
    required IconData icon,
    required bool value,
    required Function(bool) onChanged,
    Color activeColor =
        Colors.green, // default green, overridden with redAccent
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: const Color.fromARGB(255, 177, 0, 0)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          Switch(value: value, onChanged: onChanged, activeColor: activeColor),
        ],
      ),
    );
  }

  Widget actionButton({
    required IconData icon,
    required String text,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 22),
        label: Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color.fromARGB(255, 195, 0, 0),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 5,
        ),
        onPressed: onPressed,
      ),
    );
  }
}
