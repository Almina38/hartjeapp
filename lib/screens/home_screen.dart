import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final primaryColor = Color(0xFFFBC4E3);
  final textColor = Color(0xFF434143);

  DateTime _now = DateTime.now();
  bool _isCheckedIn = false;
  bool _loading = false;
  String? _error;
  String _username = '';

  Timer? _timer;
  Duration _elapsed = Duration.zero;
  DateTime? _checkInTime;

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _updateTimePeriodically();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: user.email)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _username = snapshot.docs.first['username'] ?? '';
        });
      }
    }
  }

  void _updateTimePeriodically() async {
    while (mounted) {
      setState(() {
        // Amsterdamse tijdzone
        _now = DateTime.now().toUtc().add(Duration(hours: 2));
      });
      await Future.delayed(Duration(seconds: 60));
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (_) {
      if (_checkInTime != null) {
        setState(() {
          _elapsed = DateTime.now().difference(_checkInTime!);
        });
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
  }

  Future<void> _handleCheck(bool checkIn) async {
    setState(() {
      _loading = true;
      _error = null;
    });

      //te verwachten errors bij locatie: 
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('Locatieservice is uitgeschakeld');

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Locatie toestemming geweigerd');
        }
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Locatie toestemming permanent geweigerd');
      }

      Position position =
          await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Niet ingelogd');

      await FirebaseFirestore.instance.collection('checkins').add({
        'userId': user.uid,
        'type': checkIn ? 'in' : 'uit',
        'timestamp': FieldValue.serverTimestamp(),
        'location': {
          'latitude': position.latitude,
          'longitude': position.longitude,
        },
      });

      setState(() {
        _isCheckedIn = checkIn;
        if (checkIn) {
          _checkInTime = DateTime.now();
          _elapsed = Duration.zero;
          _startTimer();
        } else {
          _stopTimer();
          _checkInTime = null;
          _elapsed = Duration.zero;
        }
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Format datum 
    String formattedDate = DateFormat("d MMMM yyyy", "nl_NL").format(_now);

    // Tijd
    String formattedTime = DateFormat("HH:mm").format(_now);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: primaryColor,
        centerTitle: true,
        title: Image.asset(
          'assets/images/logo.png',
          height: 100,
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: textColor),
            tooltip: 'Uitloggen',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => LoginScreen()));
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_username.isNotEmpty)
                Text(
                  "Welkom $_username!",
                  style: TextStyle(fontSize: 22, color: textColor, fontWeight: FontWeight.bold),
                ),
              SizedBox(height: 16),
              Text(
                formattedDate,
                style: TextStyle(fontSize: 18, color: textColor),
              ),
              Text(
                formattedTime,
                style: TextStyle(fontSize: 25, color: textColor),
              ),
              SizedBox(height: 32),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Colors.red, fontSize: 14),
                ),
              SizedBox(height: 8),
              ElevatedButton(
                onPressed: _loading ? null : () => _handleCheck(!_isCheckedIn),
                child: _loading
                    ? CircularProgressIndicator(color: textColor)
                    : Text(_isCheckedIn ? 'C H E C K  U I T' : 'C H E C K  I N'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: textColor,
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              SizedBox(height: 50),

              // Stopwatch onder de knop met verschillende tekstgroottes
              if (_isCheckedIn)
                Column(
                  children: [
                    Text(
                      "GEWERKTE TIJD",
                      style: TextStyle(
                        fontSize: 11,
                        color: textColor,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      _formatDuration(_elapsed),
                      style: TextStyle(
                        fontSize: 18,
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
