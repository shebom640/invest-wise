import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiService {
  static const String endpoint = 'https://api.openai.com/v1/responses';

  static Future<String> getRecommendation(String prompt) async {
    try {
      final apiKey = dotenv.env['OPENAI_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        return _generateLocalRecommendation(prompt);
      }

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-6-luna',
          'input': "You are a helpful financial assistant. Please provide a concise savings and investment plan based on the following: " + prompt,
          'store': true,
        }),
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        
        if (decoded.containsKey('choices') && (decoded['choices'] as List).isNotEmpty) {
           final choice = decoded['choices'][0];
           if (choice.containsKey('message') && choice['message'].containsKey('content')) {
             return choice['message']['content'];
           } else if (choice.containsKey('text')) {
             return choice['text'];
           }
        } else if (decoded.containsKey('output')) {
           return decoded['output'].toString();
        } else if (decoded.containsKey('response')) {
           return decoded['response'].toString();
        }
        
        return _generateLocalRecommendation(prompt);
      } else {
        debugPrint('OpenAI API Error (${response.statusCode}): ${response.body}');
        return _generateLocalRecommendation(prompt);
      }
    } catch (e) {
      debugPrint('AI Service exception: $e');
      return _generateLocalRecommendation(prompt);
    }
  }

  /// A local rule-based AI recommendation generator that runs directly on the device
  /// if the external API fails or is unreachable.
  static String _generateLocalRecommendation(String prompt) {
    // Basic extraction from the prompt text
    double salary = 0;
    double savings = 0;
    
    final salaryMatch = RegExp(r'₹([0-9]+) monthly salary').firstMatch(prompt);
    final savingsMatch = RegExp(r'₹([0-9]+) in savings').firstMatch(prompt);
    
    if (salaryMatch != null) salary = double.tryParse(salaryMatch.group(1) ?? '0') ?? 0;
    if (savingsMatch != null) savings = double.tryParse(savingsMatch.group(1) ?? '0') ?? 0;

    // Build a smart, dynamically calculated plan
    final emergencyFundNeeded = salary * 3;
    final recommendedSavings = salary * 0.20;
    final recommendedInvestments = salary * 0.30;
    
    return '''
### 🤖 Local Smart AI Recommendation
*(Generated offline due to API unavailability)*

Based on your monthly income of **₹${salary.toStringAsFixed(0)}** and current savings of **₹${savings.toStringAsFixed(0)}**, here is your optimized financial plan:

**1. 🛡️ Emergency Fund (Priority 1)**
You should aim for an emergency fund of at least 3 months' salary (**₹${emergencyFundNeeded.toStringAsFixed(0)}**). 
${savings < emergencyFundNeeded ? 'You currently have ₹${savings.toStringAsFixed(0)}. Allocate a portion of your monthly income here until you reach your goal.' : 'Great job! Your emergency fund is fully funded.'}

**2. 💰 50/30/20 Budgeting Rule**
To keep your finances healthy, follow this monthly breakdown:
*   **Needs (50%):** ₹${(salary * 0.50).toStringAsFixed(0)} for rent, bills, and groceries.
*   **Wants (30%):** ₹${(salary * 0.30).toStringAsFixed(0)} for entertainment and dining out.
*   **Savings/Investments (20%):** ₹${(salary * 0.20).toStringAsFixed(0)} dedicated to wealth building.

**3. 📈 Investment Strategy (Assuming 6% Inflation)**
Since inflation constantly devalues idle cash, invest your monthly surplus (**₹${recommendedSavings.toStringAsFixed(0)}**) intelligently:
*   **60% (₹${(recommendedSavings * 0.6).toStringAsFixed(0)})** into broad-market Index Funds (e.g., NIFTY 50) for stable, long-term growth.
*   **30% (₹${(recommendedSavings * 0.3).toStringAsFixed(0)})** into secure Fixed Deposits or Bonds to preserve capital.
*   **10% (₹${(recommendedSavings * 0.1).toStringAsFixed(0)})** into Gold or high-growth assets for diversification.

*Stay consistent, track your expenses daily in the app, and you will reach your goals faster!*
''';
  }
}
