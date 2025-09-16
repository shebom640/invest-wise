import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'goal_setup_screen.dart';

class InitialSetupScreen extends StatefulWidget {
  @override
  State<InitialSetupScreen> createState() => _InitialSetupScreenState();
}

class _InitialSetupScreenState extends State<InitialSetupScreen> {
  int _currentStep = 0;

  final nameCtrl = TextEditingController();
  final ageCtrl = TextEditingController();
  final professionCtrl = TextEditingController();
  final List<String> months = ["Mar", "Apr", "May", "Jun", "Jul"];
  final Map<String, TextEditingController> expenseCtrls = {};
  final salaryCtrl = TextEditingController();
  final savingsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (var m in months) {
      expenseCtrls[m] = TextEditingController();
    }
  }

  void saveToFirestore() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final userDoc = FirebaseFirestore.instance.collection('users').doc(uid);

    await userDoc.set({
      'name': nameCtrl.text.trim(),
      'age': ageCtrl.text.trim(),
      'profession': professionCtrl.text.trim(),
      'salary': double.tryParse(salaryCtrl.text.trim()) ?? 0,
      'current_savings': double.tryParse(savingsCtrl.text.trim()) ?? 0,
      'setup_complete': false,
    });

    for (var m in months) {
      final amount = double.tryParse(expenseCtrls[m]!.text.trim()) ?? 0;
      await userDoc.collection('expenses_history').doc(m).set({
        'month': m,
        'total': amount,
        'createdAt': Timestamp.now(),
      });
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => GoalSetupScreen()),
    );
  }

  InputDecoration _input(String label) => InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white24),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF1E1E2E), // Balanced dark background
      appBar: AppBar(
        title: Text("Initial Setup"),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(
            primary: Color(0xFF2E7D32), // Emerald Green
          ),
        ),
        child: Stepper(
          currentStep: _currentStep,
          onStepContinue: () {
            if (_currentStep == 2) {
              saveToFirestore();
            } else {
              setState(() => _currentStep++);
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) setState(() => _currentStep--);
          },
          controlsBuilder: (context, details) {
            return Row(
              children: [
                ElevatedButton(
                  onPressed: details.onStepContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xAA2E7D32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(_currentStep == 2 ? "Finish" : "Next"),
                ),
                SizedBox(width: 12),
                if (_currentStep != 0)
                  TextButton(
                    onPressed: details.onStepCancel,
                    child:
                        Text("Back", style: TextStyle(color: Colors.white70)),
                  ),
              ],
            );
          },
          steps: [
            Step(
              title: Text("Basic Info"),
              isActive: _currentStep >= 0,
              content: Column(
                children: [
                  TextField(
                      controller: nameCtrl,
                      decoration: _input("Name"),
                      style: TextStyle(color: Colors.white)),
                  SizedBox(height: 12),
                  TextField(
                      controller: ageCtrl,
                      decoration: _input("Age"),
                      style: TextStyle(color: Colors.white)),
                  SizedBox(height: 12),
                  TextField(
                      controller: professionCtrl,
                      decoration: _input("Profession"),
                      style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
            Step(
              title: Text("Monthly Expenses"),
              isActive: _currentStep >= 1,
              content: Column(
                children: months
                    .map((m) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextField(
                            controller: expenseCtrls[m],
                            keyboardType: TextInputType.number,
                            style: TextStyle(color: Colors.white),
                            decoration: _input("$m Expense (₹)"),
                          ),
                        ))
                    .toList(),
              ),
            ),
            Step(
              title: Text("Salary & Savings"),
              isActive: _currentStep >= 2,
              content: Column(
                children: [
                  TextField(
                      controller: salaryCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: Colors.white),
                      decoration: _input("Monthly Salary (₹)")),
                  SizedBox(height: 12),
                  TextField(
                      controller: savingsCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: Colors.white),
                      decoration: _input("Current Savings (₹)")),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
