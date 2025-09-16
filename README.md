# 💰 InvestWise – Smart Financial Planner & AI Advisor

### [Click here to View Website - **InvestWise**](https://investwise-95821.web.app)

**InvestWise** is a modern finance web app built with Flutter Web and Firebase that helps users:

- 🧾 Track their expenses
- 🎯 Define financial goals
- 💡 Get AI-powered investment and savings recommendations
- 📊 Monitor their financial health with visual charts
- 💬 Get alerts on overspending, debt risk, and plan deviation

---

## 🔐 Features

### 🔑 Authentication

- Secure email & password login
- Splash screen with session check
- Beautiful glassmorphic login & register screens

### 🧍‍♂️ Initial Setup

- Collects user's:
  - Name, age, profession
  - Last 5 months’ expenses
  - Monthly salary & current savings

### 📝 Goal Setup

- Users enter their financial goals:
  - Title, cost, deadline
- Goals saved in real-time to Firestore
- Animated goal card entry with delete option

### 🧠 AI Recommendation (Gemini API)

- Uses Google Gemini Free Model to:
  - Analyze user's salary, savings, goals
  - Suggest how much to save/invest monthly
  - Provide risk-adjusted plan considering 6% inflation
- Plan saved to Firestore
- Option to regenerate or continue to dashboard

### 📊 Dashboard

- Visual breakdown of:
  - Expenses, investments, savings, portfolio
- Charts using `fl_chart`
- Dialog forms to add new expenses/investments
- AI warnings for overspending, risk alerts

---

## 🛠️ Tech Stack

- **Flutter Web** – Frontend UI
- **Firebase Auth** – User login/register
- **Cloud Firestore** – User data storage
- **Gemini API** – AI investment recommendations
- **GlassMorphism UI** – Modern dark-themed design

---

## 🧩 Architecture

```
/lib
 ├── main.dart
 ├── screens/
 │    ├── splash_screen.dart
 │    ├── login_screen.dart
 │    ├── register_screen.dart
 │    ├── initial_setup_screen.dart
 │    ├── goal_setup_screen.dart
 │    ├── recommendation_screen.dart
 │    └── dashboard_screen.dart
 ├── services/
 │    └── gemini_service.dart
 └── widgets/
      └── glass_card.dart (for reusable UI)
```

---

## 🚀 Future Ideas

- 🔔 Notification system for goal deadline alerts
- 📱 Responsive layout for mobile view
- 📉 Integration with real-time stock/fund data
- 🧾 Export plan as PDF report
