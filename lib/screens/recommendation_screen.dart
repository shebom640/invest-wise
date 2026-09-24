import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../services/gemini_service.dart';
import 'home_screen.dart';

class RecommendationScreen extends StatefulWidget {
  const RecommendationScreen({super.key});

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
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

    try {
      final latestDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('recommendation')
          .doc('latest')
          .get();

      if (!mounted) return;

      if (latestDoc.exists) {
        setState(() {
          _recommendation = latestDoc.data()?['text'] ?? '';
          _loading = false;
        });
      } else {
        await _generateRecommendation();
      }
    } catch (e) {
      debugPrint("Error fetching recommendation: $e");
      if (!mounted) return;
      await _generateRecommendation();
    }
  }

  Future<void> _generateRecommendation() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
    });

    try {
      if (uid == null) {
        if (!mounted) return;
        setState(() => _loading = false);
        return;
      }

      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final salary = (userDoc.data()?['salary'] as num?)?.toDouble() ?? 0.0;
      final savings = (userDoc.data()?['current_savings'] as num?)?.toDouble() ?? 0.0;

      final goalsSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('goals')
          .get();

      List<Map<String, dynamic>> goals = goalsSnap.docs.map((doc) {
        final data = doc.data();
        final rawDeadline = data['deadline'];
        DateTime deadline;
        if (rawDeadline is Timestamp) {
          deadline = rawDeadline.toDate();
        } else if (rawDeadline is DateTime) {
          deadline = rawDeadline;
        } else {
          deadline = DateTime.now().add(const Duration(days: 90));
        }

        return {
          'title': data['title'] ?? 'Goal',
          'cost': (data['cost'] as num?)?.toDouble() ?? 0.0,
          'deadline': deadline,
        };
      }).toList();

      final prompt = _buildPrompt(salary, savings, goals);
      final result = await GeminiService.getRecommendation(prompt);

      if (!mounted) return;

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
      }, SetOptions(merge: true));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _recommendation = "Error generating recommendation: $e";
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
      final deadline = goal['deadline'] as DateTime;
      final monthsLeft = _monthsBetween(DateTime.now(), deadline);
      buffer.writeln(
          "- ${goal['title']} | Cost: ₹${goal['cost']} | Deadline: ${DateFormat('MMM yyyy').format(deadline)} (${monthsLeft > 0 ? monthsLeft : 1} months)");
    }

    buffer.writeln(
        "Please suggest a practical monthly savings and investment plan for the user to reach these goals.");
    buffer.writeln("Assume 6% inflation and moderate risk. Format the output clearly with sections and bullet points.");

    return buffer.toString();
  }

  int _monthsBetween(DateTime from, DateTime to) {
    final months = (to.year - from.year) * 12 + (to.month - from.month);
    return months <= 0 ? 1 : months;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2E),
      appBar: AppBar(
        title: const Text(
          "AI Investment Plan",
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : Padding(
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
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(
                          _recommendation,
                          style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _loading ? null : _generateRecommendation,
                            icon: const Icon(Icons.refresh, color: Colors.white),
                            label: const Text("Refresh Plan", style: TextStyle(color: Colors.white)),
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
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (_) => HomeScreen()),
                                (route) => false,
                              );
                            },
                            icon: const Icon(Icons.dashboard, color: Colors.white),
                            label: const Text("Continue", style: TextStyle(color: Colors.white)),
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

