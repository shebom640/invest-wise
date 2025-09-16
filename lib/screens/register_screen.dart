import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:invest_wise/screens/initial_setup_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final salaryController = TextEditingController();
  final savingsController = TextEditingController();
  bool isLoading = false;
  bool passwordVisible = false;
  String error = '';

  bool get isFormValid =>
      emailController.text.contains('@') && passwordController.text.length >= 6;

  void register() async {
    setState(() {
      isLoading = true;
      error = '';
    });

    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final uid = cred.user?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'email': emailController.text.trim(),
          // 'salary': double.tryParse(salaryController.text) ?? 0,
          // 'current_savings': double.tryParse(savingsController.text) ?? 0,
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Registration Successful")),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => InitialSetupScreen()),
      );
    } on FirebaseAuthException catch (e) {
      setState(() {
        error = e.message ?? 'Registration failed';
      });
    } finally {
      setState(() => isLoading = false);
    }
  }

  InputDecoration _inputStyle(String label, bool valid) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white70),
      filled: true,
      fillColor: Colors.white.withOpacity(0.1),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: valid ? Colors.green : Colors.red),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEmailValid = emailController.text.contains('@');
    final isPasswordValid = passwordController.text.length >= 6;
    final isSalaryValid = double.tryParse(salaryController.text) != null;
    final isSavingsValid = double.tryParse(savingsController.text) != null;

    return Scaffold(
      backgroundColor: Colors.blueGrey,
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 360, // 👈 Smaller container width
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xAA2E7D32), Color(0xAA1565C0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white24),
              boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 20)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.account_balance_wallet,
                    size: 48, color: Colors.white),
                SizedBox(height: 16),
                Text("Register",
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                SizedBox(height: 20),
                TextField(
                  controller: emailController,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(color: Colors.white),
                  decoration: _inputStyle("Email", isEmailValid),
                ),
                SizedBox(height: 12),
                TextField(
                  controller: passwordController,
                  onChanged: (_) => setState(() {}),
                  obscureText: !passwordVisible,
                  style: TextStyle(color: Colors.white),
                  decoration: _inputStyle("Password", isPasswordValid).copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(
                        passwordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: Colors.white70,
                      ),
                      onPressed: () =>
                          setState(() => passwordVisible = !passwordVisible),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.2),
                    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: isFormValid && !isLoading ? register : null,
                  child: isLoading
                      ? CircularProgressIndicator(color: Colors.white)
                      : Text("Create Account",
                          style: TextStyle(color: Colors.white)),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.pushReplacementNamed(context, '/login'),
                  child: Text("Already have an account? Login",
                      style: TextStyle(color: Colors.white70)),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
