<p align="center">
  <img src="assets/images/logo.jpg" alt="Smart CYBERLAB Logo" width="170" />
</p>

<h1 align="center">Smart CYBERLAB</h1>
<p align="center">
  <strong>AI-Powered SOC Analyst Training & Cybersecurity Simulation Platform</strong><br/>
  Alexandria National University — Faculty of Computer and Information (Mobile Programming: Flutter & Dart)
</p>

---

## Overview

**Smart CYBERLAB** is a multi-screen Flutter mobile application that simulates the day-to-day workflow of a Tier-1 Security Operations Center (SOC) Analyst. Instead of static lessons, trainees run safe, isolated synthetic cyberattack simulations, inspect real-time logs, triage generated alerts, analyze telemetry with **on-device TensorFlow Lite ML** and **Google Gemini AI**, query **live NIST NVD CVEs**, submit incident response decisions, and collaborate with peers and instructors via **real-time chat** and **WebRTC video calls**.

---

## Implemented Features & Bonus Coverage

| Requirement / Bonus | Implementation |
|---|---|
| **Modular UI & Navigation** | HTB × THM dark theme, responsive Material 3 layouts, `GoRouter` auth & role guards (`lib/core/`, `lib/models/`, `lib/services/`, `lib/providers/`, `lib/features/`, `lib/shared/`) |
| **Firebase Core Integration** | Firebase Authentication (`trainee` / `instructor`), Cloud Firestore real-time database, Firebase Storage media service (with resilient Spark fallback) |
| **External Live API (`Dio` + `fromJson`)** | Official **NIST NVD CVE API v2.0** (`CveItem.fromJson`) + **Google Gemini REST API** (`GeminiAnalysisResult.fromJson`) with loading, empty, timeout, offline handling & Retry |
| **Bonus #1 — Real-Time Chat** | 1-on-1 DMs and SOC Group Room via Firestore streams, read receipts (`readBy`), online presence, and image sharing |
| **Bonus #2 — Video Calling** | Peer-to-peer **WebRTC** (`flutter_webrtc`) audio/video calls using Firestore SDP/ICE signaling, STUN servers, mic/camera/switch controls & incoming call banner |
| **Bonus #3 — Advanced Firebase** | Strict role-based `firestore.rules`, Firestore offline persistence synchronization + live offline status banner, local & push notifications |
| **Bonus #4 — On-Device AI / ML** | Real trained **TensorFlow Lite** classifier (`assets/ml/soc_classifier.tflite`, 5 SOC classes, trained via `ml_training/train_soc_model.py`) + **Google ML Kit OCR** screenshot scanner |
| **Bonus #5 — Innovative Feature** | Interactive synthetic **Attack Simulator** with threshold detection rules, branching analyst decisions, automated scoring, XP/levels, badges & leaderboard |

---

## System Architecture

```mermaid
flowchart LR
    UI["Flutter UI (Riverpod + GoRouter)"] --> SIM["Attack Simulator & Rule Engine"]
    UI --> TFL["On-Device TFLite + ML Kit OCR"]
    UI --> API["Dio Services (Gemini AI + NIST NVD v2.0)"]
    UI --> FB["Firebase (Auth, Firestore, Storage, Rules)"]
    UI --> RTC["WebRTC PeerConnection + Firestore Signaling"]
```

---

## Project Folder Structure

```text
lib/
  core/
    constants/      # HTB x THM palette (AppColors)
    errors/         # Unified AppFailure exception mapper
    routing/        # GoRouter routes + auth & instructor role guards
    theme/          # Dark Navy + Lime + THM Red Material 3 theme
    utils/          # Validators & log/PII InputSanitizer
  models/           # Strongly typed models with fromJson / toJson
  providers/        # Riverpod state providers (auth, soc, ai_intel, comms, connectivity)
  services/         # Auth, User, Firestore, Storage, Gemini, NVD, TFLite, OCR, WebRTC, Notifications
  features/         # Screens by module (auth, dashboard, scenarios, simulator, investigation, ai_intel, chat, video_call, gamification, instructor, profile)
  shared/widgets/   # Reusable CyberCard, CyberButton, StatusBadge, Loading/Empty/ErrorRetry views
ml_training/        # Reproducible Python dataset generator & TFLite exporter
docs/               # Technical report & 5-minute demo guide
```

---

## Security & Privacy Practices

- **No Hardcoded Secrets**: `.env` and admin service keys are excluded via `.gitignore`.
- **Encrypted Credential Storage**: Gemini and optional NVD API keys are stored locally using `flutter_secure_storage` inside **Profile → Security & API Settings**.
- **Log Sanitization**: `InputSanitizer.redactSensitiveData()` strips API keys and bearer tokens before sending logs to Gemini.
- **Role-Based Access Control**: Enforced server-side in `firestore.rules` (trainees cannot self-escalate roles or publish scenarios; private chats are restricted to participants).
- **Safe Simulations**: All attack telemetry is 100% synthetic and isolated; no real networks or systems are targeted.

---

## Setup & Running Locally

### 1. Prerequisites
- Flutter SDK (`3.47+`) & Dart (`3.13+`)
- Android Studio / Android SDK (minSdk `24`)
- Firebase project (Spark free plan supported)

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Configure Firebase
```bash
flutterfire configure
firebase deploy --only firestore:rules
```
Enable **Email/Password** in Firebase Console → Authentication → Sign-in method.

### 4. Configure Gemini API Key (Safe)
Run the app and open **Profile → Security & API Settings** to save your Google AI Studio Gemini API key (`AIza...`) encrypted on-device (or copy `.env.example` to `.env` for local builds).

### 5. Run Tests & Build Android APK
```bash
flutter analyze
flutter test
flutter build apk --release
```

---

## Retraining the On-Device TFLite Model
```bash
python ml_training/train_soc_model.py
```
Generates `assets/ml/soc_classifier.tflite` and `assets/ml/labels.json` across 1,500 labeled synthetic SOC telemetry vectors.
