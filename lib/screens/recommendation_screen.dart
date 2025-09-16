import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../services/gemini_service.dart';
import 'home_screen.dart';

class RecommendationScreen extends StatefulWidget {
  @override
  _RecommendationScreenState createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  bool _loading = true;
  String _recommendation = "";
  String? uid;

  @override
  void initState() {
    super.initState();
    uid = FirebaseAuth.instance.currentUser?.uid;
    _fetchLatestRecommendation();
  }

  Future<void> _fetchLatestRecommendation() async {
    if (uid == null) return;

    final latestDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('recommendation')
        .doc('latest')
        .get();

    if (latestDoc.exists) {
      setState(() {
        _recommendation = latestDoc.data()?['text'] ?? '';
        _loading = false;
      });
    } else {
      await _generateRecommendation();
    }
  }

  Future<void> _generateRecommendation() async {
    setState(() {
      _loading = true;
    });

    try {
      if (uid == null) return;

      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final salary = userDoc.data()?['salary'] ?? 0;
      final savings = userDoc.data()?['current_savings'] ?? 0;

      final goalsSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('goals')
          .get();

      List<Map<String, dynamic>> goals = goalsSnap.docs.map((doc) {
        final data = doc.data();
        return {
          'title': data['title'],
          'cost': data['cost'],
          'deadline': data['deadline'] is Timestamp
              ? (data['deadline'] as Timestamp).toDate()
              : data['deadline'] as DateTime,
        };
      }).toList();

      final prompt = _buildPrompt(salary, savings, goals);
      final result = await GeminiService.getRecommendation(prompt);

      setState(() {
        _recommendation = result;
        _loading = false;
      });

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('recommendation')
          .doc('latest')
          .set({
        'generatedAt': Timestamp.now(),
        'text': result,
      });
    } catch (e) {
      setState(() {
        _recommendation = "Error occurred: $e";
        _loading = false;
      });
    }
  }

  String _buildPrompt(
      double salary, double savings, List<Map<String, dynamic>> goals) {
    final buffer = StringBuffer();
    buffer.writeln(
        "The user has ₹${salary.toStringAsFixed(0)} monthly salary and ₹${savings.toStringAsFixed(0)} in current savings.");
    buffer.writeln("Here are their financial goals:");

    for (var goal in goals) {
      final deadline = goal['deadline'];
      final monthsLeft = _monthsBetween(DateTime.now(), deadline);
      buffer.writeln(
          "- ${goal['title']} | Cost: ₹${goal['cost']} | Deadline: ${DateFormat('MMM yyyy').format(deadline)} (${monthsLeft} months)");
    }

    buffer.writeln(
        "Please suggest a monthly savings and investment plan for the user to reach these goals.");
    buffer.writeln("Assume 6% inflation and moderate risk. Explain clearly.");

    return buffer.toString();
  }

  int _monthsBetween(DateTime from, DateTime to) {
    return (to.year - from.year) * 12 + (to.month - from.month);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF1E1E2E),
      appBar: AppBar(
        title: Text(
          "AI Investment Plan",
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: Colors.white))
          : Padding(
              padding: const EdgeInsets.all(20),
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
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(
                          _recommendation,
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                    ),
                    SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _generateRecommendation,
                            icon: Icon(Icons.refresh),
                            label: Text("Refresh Plan"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Colors.blueAccent.withOpacity(0.2),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (_) => HomeScreen()),
                                (route) => false,
                              );
                            },
                            icon: Icon(Icons.dashboard),
                            label: Text("Continue"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.withOpacity(0.2),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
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
