import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'recommendation_screen.dart';

class GoalSetupScreen extends StatefulWidget {
  @override
  _GoalSetupScreenState createState() => _GoalSetupScreenState();
}

class _GoalSetupScreenState extends State<GoalSetupScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime? _selectedDate;

  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  final List<Map<String, dynamic>> _goals = [];

  void _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 10),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _addGoal() async {
    if (_titleController.text.isEmpty ||
        _amountController.text.isEmpty ||
        _selectedDate == null) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final goal = {
      'title': _titleController.text.trim(),
      'cost': double.tryParse(_amountController.text.trim()) ?? 0,
      'deadline': _selectedDate!,
      'createdAt': Timestamp.now(),
    };

    // Add to Firestore
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('goals')
        .add(goal);

    // Add to local list and UI
    setState(() {
      _goals.add({...goal, 'id': doc.id});
      _listKey.currentState?.insertItem(_goals.length - 1);
    });

    _titleController.clear();
    _amountController.clear();
    _selectedDate = null;
  }

  void _finishSetup() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'setup_complete': true});
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => RecommendationScreen()),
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
      backgroundColor: Color(0xFF1E1E2E),
      appBar: AppBar(
        title: Text("Set Your Financial Goals"),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _goals.isEmpty ? null : _finishSetup,
        label: Text("Finish Setup"),
        icon: Icon(Icons.done),
        backgroundColor: Color(0xFF2E7D32),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Container(
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xAA2E7D32), Color(0xAA1565C0)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white24),
            boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 18)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Add New Goal",
                  style: TextStyle(fontSize: 22, color: Colors.white)),
              SizedBox(height: 16),
              TextField(
                controller: _titleController,
                decoration: _input("Goal Title"),
                style: TextStyle(color: Colors.white),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: _input("Cost (₹)"),
                style: TextStyle(color: Colors.white),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    _selectedDate == null
                        ? "No deadline selected"
                        : "Deadline: ${DateFormat('dd MMM yyyy').format(_selectedDate!)}",
                    style: TextStyle(color: Colors.white70),
                  ),
                  Spacer(),
                  TextButton.icon(
                    onPressed: _pickDate,
                    icon: Icon(Icons.calendar_today, color: Colors.white70),
                    label: Text("Pick Deadline",
                        style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
              SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _addGoal,
                icon: Icon(Icons.add),
                label: Text("Add Goal"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.1),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
              SizedBox(height: 24),
              Text("Your Goals",
                  style: TextStyle(fontSize: 18, color: Colors.white)),
              SizedBox(height: 12),
              AnimatedList(
                key: _listKey,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                initialItemCount: _goals.length,
                itemBuilder: (context, index, animation) {
                  final goal = _goals[index];
                  return SlideTransition(
                    position: animation.drive(Tween(
                      begin: Offset(1, 0),
                      end: Offset(0, 0),
                    ).chain(CurveTween(curve: Curves.easeOut))),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: ListTile(
                          title: Text(goal['title'],
                              style: TextStyle(color: Colors.white)),
                          subtitle: Text(
                            "₹${goal['cost']} by ${DateFormat('MMM yyyy').format(
                              goal['deadline'] is Timestamp
                                  ? (goal['deadline'] as Timestamp).toDate()
                                  : goal['deadline'] as DateTime,
                            )}",
                            style: TextStyle(color: Colors.white70),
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
