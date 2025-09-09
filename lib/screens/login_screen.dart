import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // stap 1: zoek het emailadres bij de opgegeven gebruikersnaam
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: _usernameController.text.trim())
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        setState(() {
          _error = 'Gebruikersnaam niet gevonden.';
          _loading = false;
        });
        return;
      }

      final email = snapshot.docs.first['email'];

      // stap 2: log in met het gevonden emailadres
      final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: _passwordController.text.trim(),
      );

      if (userCredential.user != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _error = e.message ?? 'Inloggen mislukt';
      });
    } catch (e) {
  print('Fout bij login: $e'); // console log voor debug
  setState(() {
    _error = 'Er is iets misgegaan: $e';
  });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Color(0xFFFBC4E3);
    final textColor = Color(0xFF434143);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "W E L K O M  B I J",
                    style: TextStyle(
                      fontSize: 20,
                      color: textColor,
                      
                    ),
                  ),
                   SizedBox(height: 6),  // ruimte tussen tekst en logo
                    Image.asset(
                    'assets/images/logo.png',
                    width: 160,  
                    height: 160,
                   ),
                  SizedBox(height: 32),
                  TextFormField(
                    controller: _usernameController,
                    decoration: InputDecoration(labelText: 'Gebruikersnaam'),
                    validator: (value) =>
                        value!.isEmpty ? 'Voer je gebruikersnaam in' : null,
                  ),
                  SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    decoration: InputDecoration(labelText: 'Wachtwoord'),
                    obscureText: true,
                    validator: (value) =>
                        value!.isEmpty ? 'Voer je wachtwoord in' : null,
                  ),
                  SizedBox(height: 24),
                  if (_error != null)
                    Text(_error!,
                        style: TextStyle(color: Colors.red, fontSize: 14)),
                  SizedBox(height: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: textColor,
                    ),
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        _login();
                      }
                    },
                    child: _loading
                        ? CircularProgressIndicator(color: textColor)
                        : Text("L O G  I N"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
