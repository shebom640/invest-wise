import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:invest_wise/services/gemini_service.dart';

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double totalExpenses = 0;
  double salary = 0;
  double totalSavings = 0;
  double totalInvestments = 0;
  List<PieChartSectionData> pieSections = [];
  List<Map<String, dynamic>> goals = [];
  List<Map<String, dynamic>> expenses = [];
  Map<String, double> expenseCategories = {};
  Map<String, double> investmentCategories = {};
  String aiInsight = '';
  bool _isLoading = true;
  bool _showPlan = false;
  String? selectedCategory;

  final Map<String, List<String>> categoryOptions = {
    'Expense': ['Food', 'Groceries', 'Fuel', 'Entertainment', 'Bills', 'Other'],
    'Investment': ['NIFTY', 'GOLD', 'FD', 'Mutual Funds', 'Crypto', 'Other'],
  };

  double get currentBalance =>
      salary + totalSavings - totalExpenses - totalInvestments;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> _regeneratePlan() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final salary = (userDoc.data()?['salary'] as num?)?.toDouble() ?? 0.0;
      final savings = (userDoc.data()?['current_savings'] as num?)?.toDouble() ?? 0.0;

      final goalSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('goals')
          .get();

      List<Map<String, dynamic>> goals = goalSnap.docs.map((doc) {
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

      final buffer = StringBuffer();
      buffer.writeln(
          "User has ₹${salary.toStringAsFixed(0)} monthly salary and ₹${savings.toStringAsFixed(0)} in savings.");
      buffer.writeln("Goals:");
      for (var goal in goals) {
        final deadline = goal['deadline'] as DateTime;
        final days = deadline.difference(DateTime.now()).inDays;
        final monthsLeft = (days / 30).ceil();
        buffer.writeln(
            "- ${goal['title']}: ₹${goal['cost']} due in ${monthsLeft > 0 ? monthsLeft : 1} months.");
      }
      buffer
          .writeln("Give a concise savings and investment plan. Assume 6% inflation.");

      final aiResponse =
          await GeminiService.getRecommendation(buffer.toString());

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('ai_plan')
          .doc('plan')
          .set({
        'recommendation': aiResponse,
        'updatedAt': Timestamp.now(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Failed to regenerate plan: $e");
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to regenerate plan. Please try again.")),
      );
    }
  }

  Future<void> loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final now = DateTime.now();
      final currentMonth = DateFormat('yyyy-MM').format(now);
      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      salary = (userDoc.data()?['salary'] as num?)?.toDouble() ?? 0.0;
      totalSavings = (userDoc.data()?['current_savings'] as num?)?.toDouble() ?? 0.0;
      totalInvestments = 0;
      totalExpenses = 0;
      expenseCategories = {};
      investmentCategories = {};

      final expenseQuery = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('daily_expenses')
          .where('month', isEqualTo: currentMonth)
          .get();

      final expenseDocs = expenseQuery.docs
          .where((doc) => doc.data().containsKey('timestamp'))
          .toList();
      expenseDocs.sort((a, b) {
        final tsA = a['timestamp'] as Timestamp;
        final tsB = b['timestamp'] as Timestamp;
        return tsB.compareTo(tsA);
      });

      expenses = [];

      for (var doc in expenseDocs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final category = data['category'] ?? 'Other';
        final subcategory = data['subcategory'] ?? 'Other';
        final title = data['title'] ?? '';
        final note = data['note'] ?? '';
        final timestamp = (data['timestamp'] as Timestamp).toDate();

        if (category == 'Expense') {
          expenseCategories[subcategory] =
              (expenseCategories[subcategory] ?? 0) + amount;
          totalExpenses += amount;
        }
        if (category == 'Saving') totalSavings += amount;
        if (category == 'Investment') {
          investmentCategories[subcategory] =
              (investmentCategories[subcategory] ?? 0) + amount;
          totalInvestments += amount;
        }

        pieSections = expenseCategories.entries.map((entry) {
          return PieChartSectionData(
            color: _getRandomColor(entry.key.hashCode),
            value: entry.value,
            title: "${entry.key}\n\u20B9${entry.value.toStringAsFixed(0)}",
            radius: 60,
            titleStyle: const TextStyle(fontSize: 12, color: Colors.white),
          );
        }).toList();

        expenses.add({
          'id': doc.id,
          'amount': amount,
          'category': category,
          'title': title,
          'note': note,
          'timestamp': timestamp,
        });
      }

      final goalSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('goals')
          .get();

      goals = goalSnap.docs.map((doc) {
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
          'id': doc.id,
          'title': data['title'] ?? 'Goal',
          'cost': (data['cost'] as num?)?.toDouble() ?? 0.0,
          'deadline': deadline,
        };
      }).toList();

      if (!mounted) return;
      setState(() {
        aiInsight = generateInsight();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("❌ loadData() error: $e");
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Widget buildGoalCard(Map<String, dynamic> goal) {
    final deadline = goal['deadline'] as DateTime;
    final remainingDays = deadline.difference(DateTime.now()).inDays;
    final remainingMonths = (remainingDays / 30).ceil();
    final cost = goal['cost'] ?? 0.0;
    final title = goal['title'] ?? "Untitled Goal";

    // Calculate how much can be allocated from current savings and balance
    double monthlyRequired = cost / remainingMonths;
    double allocatable = 0.0;

    if (totalSavings >= cost) {
      allocatable = cost;
    } else {
      final fromSavings = totalSavings;
      final fromBalance = currentBalance > 0
          ? min<double>(cost - fromSavings, currentBalance)
          : 0;
      allocatable = fromSavings + fromBalance;
    }

    final remaining = cost - allocatable;
    final isAtRisk = remaining > (0.6 * cost); // Over 60% unallocated
    final statusColor = isAtRisk ? Colors.redAccent : Colors.greenAccent;

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text("🎯 Target: ₹${cost.toStringAsFixed(0)}",
                style: TextStyle(color: Colors.white70)),
            Text("📅 Deadline: ${DateFormat('dd MMM yyyy').format(deadline)}",
                style: TextStyle(color: Colors.white60)),
            Text("⏳ $remainingDays days left",
                style: TextStyle(
                    color: remainingDays < 10
                        ? Colors.redAccent
                        : Colors.orangeAccent)),
            SizedBox(height: 6),
            Text("💰 Allocated: ₹${allocatable.toStringAsFixed(0)}",
                style: TextStyle(color: Colors.lightBlueAccent)),
            Text("🧮 Remaining: ₹${remaining.toStringAsFixed(0)}",
                style: TextStyle(color: Colors.orangeAccent)),
            Text("📆 Monthly Needed: ₹${monthlyRequired.toStringAsFixed(0)}",
                style: TextStyle(color: Colors.purpleAccent)),
            SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  isAtRisk ? Icons.warning : Icons.check_circle,
                  color: statusColor,
                  size: 16,
                ),
                SizedBox(width: 6),
                Text(
                  isAtRisk ? "At Risk of Missing Deadline" : "On Track",
                  style: TextStyle(color: statusColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String generateInsight() {
    if (salary == 0) return "Please complete your setup first.";
    if (totalExpenses > salary) {
      final overspent = totalExpenses - salary;
      return "⚠️ You're overspending by ₹${overspent.toStringAsFixed(0)} this month.";
    } else if (totalExpenses > 0.8 * salary) {
      return "🟠 You've used over 80% of your income.";
    } else {
      return "✅ You're managing your expenses well this month!";
    }
  }

  List<Map<String, dynamic>> getTodaysTransactions() {
    final today = DateTime.now();
    return expenses.where((e) {
      final ts = e['timestamp'] as DateTime;
      return ts.year == today.year &&
          ts.month == today.month &&
          ts.day == today.day;
    }).toList();
  }

  void _openAddGoalDialog() {
    final titleCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    DateTime? selectedDate;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(1),
        title:
            Text("Add Financial Goal", style: TextStyle(color: Colors.white)),
        content: StatefulBuilder(
          builder: (context, setModalState) => SingleChildScrollView(
            child: Column(
              children: [
                _buildInput(titleCtrl, "Goal Title"),
                _buildInput(costCtrl, "Target Amount", TextInputType.number),
                SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(Duration(days: 30)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(Duration(days: 365 * 5)),
                      builder: (context, child) => Theme(
                        data: ThemeData.dark(), // ensures dark date picker
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setModalState(() => selectedDate = picked);
                    }
                  },
                  icon: Icon(Icons.date_range),
                  label: Text(selectedDate == null
                      ? "Pick Deadline"
                      : DateFormat('dd MMM yyyy').format(selectedDate!)),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel", style: TextStyle(color: Colors.redAccent)),
          ),
          ElevatedButton(
            onPressed: () async {
              final uid = FirebaseAuth.instance.currentUser?.uid;
              if (uid == null ||
                  titleCtrl.text.trim().isEmpty ||
                  costCtrl.text.trim().isEmpty ||
                  selectedDate == null) return;

              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('goals')
                  .add({
                'title': titleCtrl.text.trim(),
                'cost': double.tryParse(costCtrl.text.trim()) ?? 0,
                'deadline': Timestamp.fromDate(selectedDate!),
              });

              Navigator.pop(context);
              loadData(); // Refresh UI
            },
            child: Text(
              "Save",
              style: TextStyle(color: Colors.green),
            ),
          ),
        ],
      ),
    );
  }

  void _openTransactionDialog(String type) {
    final amountCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    selectedCategory = null;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.black.withOpacity(1),
        title: Text("Add $type", style: TextStyle(color: Colors.white)),
        content: StatefulBuilder(
          builder: (context, setModalState) => SingleChildScrollView(
            child: Column(
              children: [
                _buildInput(amountCtrl, "Amount", TextInputType.number),
                _buildInput(titleCtrl, "Title"),
                _buildInput(noteCtrl, "Note (optional)"),
                if (type == 'Expense' || type == 'Investment')
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    items: categoryOptions[type]!
                        .map((cat) => DropdownMenuItem(
                            value: cat,
                            child: Text(cat,
                                style: TextStyle(color: Colors.white))))
                        .toList(),
                    dropdownColor: Colors.black,
                    decoration: InputDecoration(
                        labelText: "Category",
                        labelStyle: TextStyle(color: Colors.white70),
                        enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.white24),
                            borderRadius: BorderRadius.circular(12))),
                    onChanged: (val) =>
                        setModalState(() => selectedCategory = val),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Cancel", style: TextStyle(color: Colors.redAccent))),
          ElevatedButton(
            onPressed: () async {
              final uid = FirebaseAuth.instance.currentUser?.uid;
              final now = DateTime.now();
              final month = DateFormat('yyyy-MM').format(now);

              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('daily_expenses')
                  .add({
                'amount': double.tryParse(amountCtrl.text) ?? 0,
                'title': titleCtrl.text.trim(),
                'category': type,
                'subcategory': selectedCategory,
                'note': noteCtrl.text.trim(),
                'timestamp': Timestamp.now(),
                'month': month,
              });

              Navigator.pop(context);
              loadData();
            },
            child: Text(
              "Save",
              // style:
              //     TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPieChart(Map<String, double> dataMap) {
    if (dataMap.isEmpty) {
      return Center(
          child: Text("No data", style: TextStyle(color: Colors.white54)));
    }

    return PieChart(PieChartData(
      sections: dataMap.entries.map((entry) {
        return PieChartSectionData(
          color: _getRandomColor(entry.key.hashCode),
          value: entry.value,
          title: "${entry.key}\n₹${entry.value.toStringAsFixed(0)}",
          radius: 60,
          titleStyle: TextStyle(fontSize: 12, color: Colors.white),
        );
      }).toList(),
      centerSpaceRadius: 40,
    ));
  }

  Widget buildTransactionItem(Map<String, dynamic> e) {
    final category = e['category'] ?? '';
    Color color = Colors.white;

    if (category == 'Expense')
      color = Colors.redAccent;
    else if (category == 'Saving' || category == 'Salary')
      color = Colors.greenAccent;
    else if (category == 'Investment') color = Colors.yellowAccent;

    return Container(
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text("₹${e['amount'].toStringAsFixed(0)}",
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.bold, fontSize: 16)),
              Spacer(),
              IconButton(
                icon: Icon(Icons.delete, color: Colors.redAccent),
                onPressed: () async {
                  final uid = FirebaseAuth.instance.currentUser?.uid;
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(uid)
                      .collection('daily_expenses')
                      .doc(e['id'])
                      .delete();
                  loadData();
                },
              )
            ],
          ),
          if (e['title'] != '')
            Text(e['title'],
                style: TextStyle(color: Colors.white, fontSize: 14)),
          SizedBox(height: 4),
          Text(
              "${e['category']} • ${DateFormat('dd MMM, hh:mm a').format(e['timestamp'])}",
              style: TextStyle(color: Colors.white54, fontSize: 13)),
          if (e['note'] != '')
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(e['note'],
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Color _getRandomColor(int seed) {
    final rand = (seed * 997) % 256;
    return Color.fromARGB(255, rand, 255 - rand, rand ~/ 2);
  }

  Widget _buildInput(TextEditingController controller, String label,
      [TextInputType type = TextInputType.text]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        keyboardType: type,
        style: TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.white70),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white24)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white24)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF1B1E2C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text("Dashboard", style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      floatingActionButton: PopupMenuButton<String>(
        icon: CircleAvatar(child: Icon(Icons.add, color: Colors.white)),
        color: Colors.black,
        itemBuilder: (context) => [
          PopupMenuItem(
              value: 'Expense',
              child:
                  Text("Add Expense", style: TextStyle(color: Colors.white))),
          PopupMenuItem(
              value: 'Saving',
              child: Text("Add Saving", style: TextStyle(color: Colors.white))),
          PopupMenuItem(
              value: 'Investment',
              child: Text("Add Investment",
                  style: TextStyle(color: Colors.white))),
          PopupMenuItem(
              value: 'Salary',
              child: Text("Add Salary", style: TextStyle(color: Colors.white))),
        ],
        onSelected: _openTransactionDialog,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Colors.greenAccent))
          : buildOverviewTab(),
    );
  }

  Widget buildOverviewTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("📊 Financial Summary",
              style: TextStyle(color: Colors.white, fontSize: 18)),
          SizedBox(height: 6),
          Container(
            width: double.maxFinite,
            padding: EdgeInsets.all(16),
            margin: EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSummaryItem("💼 Salary", salary, Colors.greenAccent),
                    Spacer(),
                    _buildSummaryItem(
                        "💾 Savings", totalSavings, Colors.blueAccent),
                    Spacer(),
                    _buildSummaryItem("📈 Investments", totalInvestments,
                        Colors.yellowAccent),
                    Spacer(),
                    _buildSummaryItem(
                        "💸 Expenses", totalExpenses, Colors.redAccent),
                    Spacer(),
                    _buildSummaryItem(
                        "💰 Balance", currentBalance, Colors.white),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("🧠 Risk Analyzer",
                  style: TextStyle(color: Colors.white, fontSize: 18)),
              SizedBox(height: 6),
              Text(
                  currentBalance < 0
                      ? "❗ High Risk: You're overspending"
                      : currentBalance < 0.2 * salary
                          ? "⚠️ Medium Risk: Low margin left"
                          : "✅ Low Risk: Healthy balance",
                  style: TextStyle(color: Colors.white70)),
              SizedBox(height: 10),
              Text("💡 Suggested Savings This Month:",
                  style: TextStyle(color: Colors.white, fontSize: 16)),
              Text("₹${(0.2 * salary).toStringAsFixed(0)} (20% of income)",
                  style: TextStyle(color: Colors.greenAccent, fontSize: 15)),
            ],
          ),
          SizedBox(height: 30),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("📊 Expenses Overview",
                        style: TextStyle(color: Colors.white, fontSize: 18)),
                    SizedBox(height: 10),
                    SizedBox(
                      height: 200,
                      child: pieSections.isEmpty
                          ? Center(
                              child: Text("No expenses yet",
                                  style: TextStyle(color: Colors.white54)))
                          : PieChart(PieChartData(
                              sections: pieSections, centerSpaceRadius: 40)),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("💹 Investments Overview",
                        style: TextStyle(color: Colors.white, fontSize: 18)),
                    SizedBox(height: 10),
                    SizedBox(
                      height: 200,
                      child: investmentCategories.isEmpty
                          ? Center(
                              child: Text("No investments yet",
                                  style: TextStyle(color: Colors.white54)))
                          : PieChart(PieChartData(
                              sections:
                                  investmentCategories.entries.map((entry) {
                                return PieChartSectionData(
                                  color:
                                      _getRandomColor(entry.key.hashCode + 999),
                                  value: entry.value,
                                  title:
                                      "${entry.key}\n₹${entry.value.toStringAsFixed(0)}",
                                  radius: 60,
                                  titleStyle: TextStyle(
                                      fontSize: 12, color: Colors.white),
                                );
                              }).toList(),
                              centerSpaceRadius: 40,
                            )),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("🎯 Financial Goals",
                  style: TextStyle(color: Colors.white, fontSize: 18)),
              TextButton.icon(
                onPressed: _openAddGoalDialog,
                icon: Icon(Icons.add, color: Colors.greenAccent),
                label: Text("Add Goal",
                    style: TextStyle(color: Colors.greenAccent)),
              )
            ],
          ),
          SizedBox(height: 10),
          goals.isEmpty
              ? const Text("No goals added yet.",
                  style: TextStyle(color: Colors.white54))
              : Column(
                  children: goals.map((goal) => buildGoalCard(goal)).toList()),

          SizedBox(height: 20),
          Text("🤖 AI Insights",
              style: TextStyle(color: Colors.white, fontSize: 18)),
          SizedBox(height: 10),
          Container(
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(aiInsight,
                style: TextStyle(color: Colors.white70, fontSize: 15)),
          ),
          SizedBox(height: 20),
          Text("📈 AI Generated Plan",
              style: TextStyle(color: Colors.white, fontSize: 18)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_showPlan ? "Visible" : "Hidden",
                  style: TextStyle(color: Colors.white54)),
              Switch(
                value: _showPlan,
                onChanged: (val) => setState(() => _showPlan = val),
                activeColor: Colors.greenAccent,
              )
            ],
          ),
          if (_showPlan)
            FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(FirebaseAuth.instance.currentUser!.uid)
                  .collection('ai_plan')
                  .doc('plan')
                  .get(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("No plan available.",
                          style: TextStyle(color: Colors.white54)),
                      SizedBox(height: 10),
                      _buildRefreshPlanButton(),
                    ],
                  );
                }

                final data = snapshot.data!.data() as Map<String, dynamic>;
                final planText = data['recommendation'] ?? "No plan available.";

                List<String> points = planText
                    .split(RegExp(r"[\n•-]"))
                    .where((String e) => e.trim().isNotEmpty)
                    .toList();

                return Column(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: points.map((p) {
                        String text = p.trim();

                        // Section title
                        if (text.startsWith("**") && text.endsWith("**")) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              text.replaceAll("**", ""),
                              style: TextStyle(
                                  color: Colors.greenAccent,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
                            ),
                          );
                        }

                        // Subsection header (starts with *)
                        else if (text.startsWith("* ") ||
                            text.startsWith("- ")) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 4),
                            child: Text(
                              text.replaceFirst(RegExp(r'^[\*\-]\s?'), ""),
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w500),
                            ),
                          );
                        }

                        // Regular point
                        else {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(text,
                                style: TextStyle(
                                    color: Colors.white54, fontSize: 14)),
                          );
                        }
                      }).toList(),
                    ),
                    SizedBox(
                      height: 25,
                    ),
                    _buildRefreshPlanButton(),
                    SizedBox(
                      height: 25,
                    ),
                  ],
                );
              },
            ),
          SizedBox(height: 20),
          Text("📅 Today's Transactions",
              style: TextStyle(color: Colors.white, fontSize: 18)),
          SizedBox(height: 10),
          ...getTodaysTransactions().isEmpty
              ? [
                  Text("No transactions yet today.",
                      style: TextStyle(color: Colors.white54)),
                ]
              : getTodaysTransactions().map(buildTransactionItem).toList(),
          SizedBox(height: 20),
          Text("🧾 All Transactions",
              style: TextStyle(color: Colors.white, fontSize: 18)),
          SizedBox(height: 10),
          ...expenses.map(buildTransactionItem),
          SizedBox(height: 20),
          Text("🧾 Upload Bills",
              style: TextStyle(color: Colors.white, fontSize: 18)),
          SizedBox(height: 10),
          Container(
            padding: EdgeInsets.all(20),
            height: 125,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white30),
              borderRadius: BorderRadius.circular(12),
              color: Colors.white.withOpacity(0.05),
            ),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.cloud_upload_outlined,
                      color: Colors.white54, size: 50),
                  SizedBox(height: 10),
                  Text("Coming Soon...",
                      style: TextStyle(color: Colors.white54, fontSize: 16)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRefreshPlanButton() {
    return ElevatedButton.icon(
      onPressed: _regeneratePlan,
      icon: Icon(Icons.refresh),
      label: Text("Refresh AI Plan"),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green.withOpacity(0.2),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

Widget _buildSummaryItem(String title, double value, Color color) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: TextStyle(color: Colors.white54, fontSize: 13)),
      Text("₹${value.toStringAsFixed(0)}",
          style: TextStyle(
              color: color, fontSize: 16, fontWeight: FontWeight.bold)),
    ],
  );
}
