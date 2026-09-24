import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'goal_setup_screen.dart';

class InitialSetupScreen extends StatefulWidget {
  const InitialSetupScreen({super.key});

  @override
  State<InitialSetupScreen> createState() => _InitialSetupScreenState();
}

class _InitialSetupScreenState extends State<InitialSetupScreen> {
  int _currentStep = 0;
  bool _isSaving = false;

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

  @override
  void dispose() {
    nameCtrl.dispose();
    ageCtrl.dispose();
    professionCtrl.dispose();
    salaryCtrl.dispose();
    savingsCtrl.dispose();
    for (var ctrl in expenseCtrls.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void saveToFirestore() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isSaving = true);

    try {
      final userDoc = FirebaseFirestore.instance.collection('users').doc(uid);

      await userDoc.set({
        'name': nameCtrl.text.trim(),
        'age': ageCtrl.text.trim(),
        'profession': professionCtrl.text.trim(),
        'salary': double.tryParse(salaryCtrl.text.trim()) ?? 0,
        'current_savings': double.tryParse(savingsCtrl.text.trim()) ?? 0,
        'setup_complete': false,
      }, SetOptions(merge: true));

      for (var m in months) {
        final amount = double.tryParse(expenseCtrls[m]?.text.trim() ?? '0') ?? 0;
        await userDoc.collection('expenses_history').doc(m).set({
          'month': m,
          'total': amount,
          'createdAt': Timestamp.now(),
        });
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => GoalSetupScreen()),
      );
    } catch (e) {
      debugPrint("Error saving initial setup: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to save setup: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  InputDecoration _input(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white24),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2E),
      appBar: AppBar(
        title: const Text("Initial Setup", style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF2E7D32),
          ),
        ),
        child: Stepper(
          currentStep: _currentStep,
          onStepContinue: () {
            if (_isSaving) return;
            if (_currentStep == 2) {
              saveToFirestore();
            } else {
              setState(() => _currentStep++);
            }
          },
          onStepCancel: () {
            if (_currentStep > 0 && !_isSaving) setState(() => _currentStep--);
          },
          controlsBuilder: (context, details) {
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  ElevatedButton(
                    onPressed: _isSaving ? null : details.onStepContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xAA2E7D32),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text(_currentStep == 2 ? "Finish" : "Next", style: const TextStyle(color: Colors.white)),
                  ),
                  const SizedBox(width: 12),
                  if (_currentStep != 0)
                    TextButton(
                      onPressed: _isSaving ? null : details.onStepCancel,
                      child:
                          const Text("Back", style: TextStyle(color: Colors.white70)),
                    ),
                ],
              ),
            );
          },
          steps: [
            Step(
              title: const Text("Basic Info"),
              isActive: _currentStep >= 0,
              content: Column(
                children: [
                  TextField(
                      controller: nameCtrl,
                      decoration: _input("Name"),
                      style: const TextStyle(color: Colors.white)),
                  const SizedBox(height: 12),
                  TextField(
                      controller: ageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _input("Age"),
                      style: const TextStyle(color: Colors.white)),
                  const SizedBox(height: 12),
                  TextField(
                      controller: professionCtrl,
                      decoration: _input("Profession"),
                      style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
            Step(
              title: const Text("Monthly Expenses"),
              isActive: _currentStep >= 1,
              content: Column(
                children: months
                    .map((m) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextField(
                            controller: expenseCtrls[m],
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration: _input("$m Expense (₹)"),
                          ),
                        ))
                    .toList(),
              ),
            ),
            Step(
              title: const Text("Salary & Savings"),
              isActive: _currentStep >= 2,
              content: Column(
                children: [
                  TextField(
                      controller: salaryCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: _input("Monthly Salary (₹)")),
                  const SizedBox(height: 12),
                  TextField(
                      controller: savingsCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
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

