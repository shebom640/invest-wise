import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'recommendation_screen.dart';

class GoalSetupScreen extends StatefulWidget {
  const GoalSetupScreen({super.key});

  @override
  State<GoalSetupScreen> createState() => _GoalSetupScreenState();
}

class _GoalSetupScreenState extends State<GoalSetupScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime? _selectedDate;
  bool _isFinishing = false;

  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  final List<Map<String, dynamic>> _goals = [];

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: DateTime(now.year + 15),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _addGoal() async {
    if (_titleController.text.trim().isEmpty ||
        _amountController.text.trim().isEmpty ||
        _selectedDate == null) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final goal = {
      'title': _titleController.text.trim(),
      'cost': double.tryParse(_amountController.text.trim()) ?? 0,
      'deadline': Timestamp.fromDate(_selectedDate!),
      'createdAt': Timestamp.now(),
    };

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('goals')
          .add(goal);

      if (!mounted) return;

      setState(() {
        _goals.add({
          'title': goal['title'],
          'cost': goal['cost'],
          'deadline': _selectedDate,
          'id': doc.id
        });
        _listKey.currentState?.insertItem(_goals.length - 1);
      });

      _titleController.clear();
      _amountController.clear();
      setState(() => _selectedDate = null);
    } catch (e) {
      debugPrint("Error adding goal: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to add goal: $e")),
      );
    }
  }

  void _finishSetup() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isFinishing = true);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'setup_complete': true}, SetOptions(merge: true));

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => RecommendationScreen()),
      );
    } catch (e) {
      debugPrint("Error finishing setup: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to finish setup: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => _isFinishing = false);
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
        title: const Text("Set Your Financial Goals", style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: (_goals.isEmpty || _isFinishing) ? null : _finishSetup,
        label: _isFinishing
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : const Text("Finish Setup", style: TextStyle(color: Colors.white)),
        icon: _isFinishing ? null : const Icon(Icons.done, color: Colors.white),
        backgroundColor: const Color(0xFF2E7D32),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xAA2E7D32), Color(0xAA1565C0)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white24),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 18)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Add New Goal",
                  style: TextStyle(fontSize: 22, color: Colors.white)),
              const SizedBox(height: 16),
              TextField(
                controller: _titleController,
                decoration: _input("Goal Title (e.g., Buy Car)"),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: _input("Cost (₹)"),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    _selectedDate == null
                        ? "No deadline selected"
                        : "Deadline: ${DateFormat('dd MMM yyyy').format(_selectedDate!)}",
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today, color: Colors.white70),
                    label: const Text("Pick Deadline",
                        style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _addGoal,
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text("Add Goal", style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.1),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 24),
              const Text("Your Goals",
                  style: TextStyle(fontSize: 18, color: Colors.white)),
              const SizedBox(height: 12),
              AnimatedList(
                key: _listKey,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                initialItemCount: _goals.length,
                itemBuilder: (context, index, animation) {
                  final goal = _goals[index];
                  final rawDeadline = goal['deadline'];
                  DateTime deadline;
                  if (rawDeadline is Timestamp) {
                    deadline = rawDeadline.toDate();
                  } else if (rawDeadline is DateTime) {
                    deadline = rawDeadline;
                  } else {
                    deadline = DateTime.now();
                  }

                  return SlideTransition(
                    position: animation.drive(Tween(
                      begin: const Offset(1, 0),
                      end: const Offset(0, 0),
                    ).chain(CurveTween(curve: Curves.easeOut))),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: ListTile(
                          title: Text(goal['title'] ?? 'Goal',
                              style: const TextStyle(color: Colors.white)),
                          subtitle: Text(
                            "₹${goal['cost']} by ${DateFormat('MMM yyyy').format(deadline)}",
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              )
            ],
          ),
        ),
      ),
    );
  }
}

