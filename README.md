<div align="center">

<img src="docs/banner.svg" alt="Smart CYBERLAB Animated Banner" width="100%" />

<br/>

<img src="assets/images/logo.jpg" alt="Smart CYBERLAB Logo" width="132" style="border-radius: 22px;" />

<h3><strong>Train. Detect. Investigate. Respond.</strong></h3>
<p>
  <strong>Alexandria National University</strong> • Faculty of Computer and Information<br/>
  Course: <em>Mobile Programming (Flutter &amp; Dart)</em>
</p>

<!-- Tech & Quality Badges -->
<p>
  <img src="https://img.shields.io/badge/Flutter-3.47+-0B121F?style=for-the-badge&logo=flutter&logoColor=9FEF00" alt="Flutter"/>
  <img src="https://img.shields.io/badge/Dart-3.13+-0B121F?style=for-the-badge&logo=dart&logoColor=38BDF8" alt="Dart"/>
  <img src="https://img.shields.io/badge/Firebase-Spark_Free-0B121F?style=for-the-badge&logo=firebase&logoColor=F59E0B" alt="Firebase"/>
  <img src="https://img.shields.io/badge/Gemini_AI-2.5_Flash-0B121F?style=for-the-badge&logo=googlegemini&logoColor=9FEF00" alt="Gemini AI"/>
  <img src="https://img.shields.io/badge/TFLite-On--Device_ML-0B121F?style=for-the-badge&logo=tensorflow&logoColor=F97316" alt="TFLite"/>
  <img src="https://img.shields.io/badge/WebRTC-Live_Video-0B121F?style=for-the-badge&logo=webrtc&logoColor=38BDF8" alt="WebRTC"/>
</p>

<p>
  <img src="https://img.shields.io/badge/flutter_analyze-0_issues-9FEF00?style=flat-square&labelColor=161F30" alt="Analyze"/>
  <img src="https://img.shields.io/badge/tests-10%2F10_passing-22C55E?style=flat-square&labelColor=161F30" alt="Tests"/>
  <img src="https://img.shields.io/badge/lib_files-14_clean_files-38BDF8?style=flat-square&labelColor=161F30" alt="Files"/>
  <img src="https://img.shields.io/badge/bonus_categories-5%2F5_implemented-9FEF00?style=flat-square&labelColor=161F30" alt="Bonuses"/>
  <img src="https://img.shields.io/badge/theme-HTB_%C3%97_THM-A20606?style=flat-square&labelColor=161F30" alt="Theme"/>
  <img src="https://img.shields.io/badge/platform-Android_%7C_iOS_Ready-0B121F?style=flat-square&labelColor=161F30" alt="Platform"/>
</p>

<p>
  <a href="#-overview">Overview</a> •
  <a href="#-interactive-workflows">Workflows</a> •
  <a href="#-features--55-bonus-matrix">Features</a> •
  <a href="#-attack-scenarios">Scenarios</a> •
  <a href="#-design-system">Colors</a> •
  <a href="#-clean-architecture-14-files">Architecture</a> •
  <a href="#-setup--build">Setup</a>
</p>

</div>

<img src="docs/radar_divider.svg" width="100%" />

## 🎯 Overview

**Smart CYBERLAB** transforms a smartphone into an isolated, hands-on **Security Operations Center (SOC) Training Lab**. Instead of memorizing static theory, trainees launch synthetic cyberattack simulations, watch live telemetry stream into a terminal viewer, triage rule-triggered alerts, classify threats offline with **TensorFlow Lite**, extract screenshot text via **Google ML Kit OCR**, consult **Google Gemini AI**, inspect real vulnerabilities from **NIST NVD**, execute simulated incident response decisions, and collaborate with peers and instructors via **real-time chat** and **WebRTC video calls**.

| Metric | Value |
| :--- | :--- |
| **Compact Codebase** | **`14` Dart files** (`4,437` lines — refactored down from 57 files / 8,334 lines) |
| **Attack Simulations** | **`5` realistic synthetic labs** (Brute Force, Phishing, Impossible Travel, PrivEsc, Exfil) |
| **On-Device ML Model** | Real **TFLite (`TFL3`)** neural softmax classifier trained on `1,500` labeled samples |
| **External Live APIs** | **NIST NVD CVE API v2.0** + **Google Gemini 2.5 Flash** (`Dio` + typed `fromJson`) |
| **Quality Gate** | **`0` analyzer warnings** • **`10/10` unit & widget tests passing** |

<img src="docs/radar_divider.svg" width="100%" />

## 🔄 Interactive Workflows

### 1. End-to-End SOC Analyst Training Loop

```mermaid
flowchart LR
    A["🚀 Welcome Splash\n& Role Login"] --> B["📊 SOC Dashboard\nXP • Charts • Alerts"]
    B --> C["⚔️ Attack Simulator\nSynthetic Log Stream"]
    C --> D{"🔍 Rule Engine\nThreshold Hit?"}
    D -- "Yes" --> E["🚨 Security Alert\nMITRE ATT&CK Mapped"]
    E --> F["🧠 Hybrid Analysis\nTFLite + OCR + Gemini"]
    F --> G["🛡️ Analyst Decision\nSeverity • Action • Notes"]
    G --> H["🏆 Auto Grading\n+XP • Badges • Leaderboard"]
    H --> I["💬 Chat & WebRTC\nPeer / Instructor Review"]

    style A fill:#161F30,stroke:#9FEF00,color:#F1F5F9
    style C fill:#161F30,stroke:#38BDF8,color:#F1F5F9
    style E fill:#A20606,stroke:#EF4444,color:#F1F5F9
    style F fill:#161F30,stroke:#9FEF00,color:#F1F5F9
    style H fill:#212C42,stroke:#9FEF00,color:#9FEF00
```

### 2. High-Level System Architecture

```mermaid
flowchart TD
    UI["Flutter Material 3 UI\n(HTB x THM Theme • Riverpod • GoRouter)"]

    subgraph Core ["Client Engines (On-Device)"]
        SIM["Attack Simulator\n& Rule Engine"]
        TFL["TensorFlow Lite\nsoc_classifier.tflite"]
        OCR["Google ML Kit\nLatin OCR"]
        SEC["Encrypted Key Store\nflutter_secure_storage"]
    end

    subgraph Cloud ["Firebase (Spark Free Plan)"]
        AUTH["Firebase Auth\nTrainee / Instructor"]
        FS["Cloud Firestore\nOffline Sync + Rules"]
        ST["Firebase Storage\nMedia + Fallback"]
        FCM["Local & Push\nNotifications"]
    end

    subgraph External ["External Live APIs (Dio)"]
        GEM["Google Gemini API\nJSON Analysis & Reports"]
        NVD["NIST NVD API v2.0\nLive CVE & CVSS Lookup"]
        STUN["Google STUN + WebRTC\nP2P Video / Audio"]
    end

    UI --> SIM & TFL & OCR & SEC
    UI --> AUTH & FS & ST & FCM
    UI --> GEM & NVD & STUN
    SEC -. "Injects API Keys" .-> GEM & NVD
    FS -. "SDP / ICE Signaling" .-> STUN

    style UI fill:#212C42,stroke:#9FEF00,color:#F1F5F9
    style Core fill:#0B121F,stroke:#38BDF8,color:#F1F5F9
    style Cloud fill:#0B121F,stroke:#F59E0B,color:#F1F5F9
    style External fill:#0B121F,stroke:#9FEF00,color:#F1F5F9
```

### 3. Hybrid On-Device ML + OCR + Gemini AI Pipeline

```mermaid
flowchart LR
    IMG["📸 Camera / Gallery\nPhishing or Log Image"] --> OCR["ML Kit OCR\nLine Extraction"]
    TXT["⌨️ Raw Log / Text"] --> FEAT["Feature Extractor\n5 Normalized Signals"]
    OCR --> FEAT
    FEAT --> TFL["Offline TFLite\n5-Class Softmax"]
    TFL --> OUT1["Readable Card\nProbabilities + Next Step"]
    OCR & TXT --> RED["InputSanitizer\nRedact Keys & Tokens"]
    RED --> GEM["Gemini 2.5 Flash\nStructured JSON"]
    GEM --> OUT2["Summary • Questions\nMITRE • Incident Report"]

    style TFL fill:#161F30,stroke:#38BDF8,color:#F1F5F9
    style RED fill:#A20606,stroke:#EF4444,color:#F1F5F9
    style GEM fill:#161F30,stroke:#9FEF00,color:#F1F5F9
```

### 4. WebRTC Peer-to-Peer Video Calling Flow

```mermaid
sequenceDiagram
    participant Caller as 📱 Phone A (Caller)
    participant FS as 🔥 Firestore Signaling
    participant Callee as 📱 Phone B (Receiver)

    Caller->>FS: Create call doc (SDP offer + status: ringing)
    FS-->>Callee: Real-time incoming call banner
    Callee->>FS: Accept call (SDP answer + status: accepted)
    Caller-->>FS: Upload offer ICE candidates
    Callee-->>FS: Upload answer ICE candidates via Google STUN
    FS-->>Caller: Relay peer ICE candidates
    FS-->>Callee: Relay peer ICE candidates
    Caller<<-->>Callee: Direct P2P encrypted WebRTC audio & video stream
    Caller->>FS: End call (status: ended)
```

### 5. Cloud Firestore Data Model

```mermaid
erDiagram
    USERS ||--o{ ALERTS : receives
    USERS ||--o{ INCIDENTS : submits
    USERS ||--o{ SIMULATIONS : runs
    SCENARIOS ||--o{ SIMULATIONS : spawns
    SIMULATIONS ||--o{ ALERTS : triggers
    ALERTS ||--o| INCIDENTS : investigated_as
    CONVERSATIONS ||--o{ MESSAGES : contains
    USERS ||--o{ CALLS : places_or_receives
```

<img src="docs/radar_divider.svg" width="100%" />

## ✨ Features & 5/5 Bonus Matrix

| Category | Status | Details |
| :--- | :---: | :--- |
| **Mandatory: Modular UI & Navigation** | ✅ | HTB × THM Material 3 dark theme, smooth `Hero` / fade / scale animations, `GoRouter` auth & role guards, responsive layouts without overflow |
| **Mandatory: Firebase Integration** | ✅ | Firebase Auth (Login, Register, Reset, Verify), Cloud Firestore real-time streams, Firebase Storage (with Spark compressed-image fallback) |
| **Mandatory: External Live API (`Dio`)** | ✅ | **NIST NVD API v2.0** (`CveItem.fromJson`) + **Google Gemini API** (`GeminiAnalysisResult.fromJson`) with loading, empty, 15s timeout, offline detection & **Retry** |
| **Mandatory: State Management** | ✅ | **Riverpod 3.x** (`NotifierProvider`, `StreamProvider`) cleanly separated from UI screens |
| **Bonus #1: Real-Time Chatting** | ✅ | 1-on-1 DMs & auto-join **SOC Analysts Group Room**, real-time delivery, `✓✓` read receipts (`readBy`), online presence dot, image sharing |
| **Bonus #2: Video Calling** | ✅ | Real peer-to-peer **WebRTC** (`flutter_webrtc`) with Firestore SDP/ICE signaling, incoming call banner, accept/decline, mute, camera toggle, switch camera |
| **Bonus #3: Advanced Firebase** | ✅ | Role-based `firestore.rules`, offline persistence cache + live red offline banner, local & push notifications (`FCM`) |
| **Bonus #4: On-Device AI / ML** | ✅ | Real **TensorFlow Lite** classifier (`assets/ml/soc_classifier.tflite`) with 5-class probability bars & plain-English guidance + **Google ML Kit OCR** with thumbnail preview |
| **Bonus #5: Innovative Feature** | ✅ | Interactive synthetic **Attack Simulator** with threshold detection rules, branching triage decisions, auto-grading, XP/Levels/Badges, Leaderboard & Instructor Console |

<img src="docs/radar_divider.svg" width="100%" />

## ⚔️ Attack Scenarios

| # | Scenario | Rule ID | MITRE ATT&CK | Severity | Reward |
| :---: | :--- | :--- | :--- | :---: | :---: |
| **1** | **SSH & Portal Brute Force Surge** | `RULE-AUTH-001` | `T1110` Brute Force | 🔴 Critical | `+150 XP` |
| **2** | **Spoofed Payroll MFA Phishing** | `RULE-MAIL-004` | `T1566.002` Spearphishing Link | 🟠 High | `+150 XP` |
| **3** | **Impossible Travel Login Anomaly** | `RULE-GEO-007` | `T1078` Valid Accounts | 🟠 High | `+180 XP` |
| **4** | **Unauthorized Admin Privilege Escalation** | `RULE-IAM-012` | `T1068 / T1098` Account Manipulation | 🔴 Critical | `+220 XP` |
| **5** | **Late-Night Sensitive Data Exfiltration** | `RULE-NET-019` | `T1041` Exfiltration Over C2 | 🔴 Critical | `+220 XP` |

> *Instructors can publish additional custom scenarios directly into Firestore from the **Instructor Console**.*

<img src="docs/radar_divider.svg" width="100%" />

## 🎨 Design System

Inspired by **Hack The Box × TryHackMe** — engineered for sharp readability and dark-room SOC ergonomics:

| Swatch | Role | Hex | Usage |
| :--- | :--- | :---: | :--- |
| ![#0B121F](https://img.shields.io/badge/-0B121F-0B121F?style=flat-square) | **HTB Dark Navy** | `#0B121F` | Primary scaffold background |
| ![#161F30](https://img.shields.io/badge/-161F30-161F30?style=flat-square) | **Card Surface** | `#161F30` | Elevated dashboard & alert cards |
| ![#212C42](https://img.shields.io/badge/-212C42-212C42?style=flat-square) | **THM Navy** | `#212C42` | Bottom navigation bar & call banners |
| ![#273449](https://img.shields.io/badge/-273449-273449?style=flat-square) | **Border** | `#273449` | Subtle card & input borders |
| ![#9FEF00](https://img.shields.io/badge/-9FEF00-9FEF00?style=flat-square) | **HTB Lime** | `#9FEF00` | Primary CTAs, XP bars, safe telemetry |
| ![#A20606](https://img.shields.io/badge/-A20606-A20606?style=flat-square) | **THM Red** | `#A20606` | Critical alerts, offline banner, end call |
| ![#F1F5F9](https://img.shields.io/badge/-F1F5F9-F1F5F9?style=flat-square) | **Text Primary** | `#F1F5F9` | Headings & primary content |
| ![#94A3B8](https://img.shields.io/badge/-94A3B8-94A3B8?style=flat-square) | **Text Secondary** | `#94A3B8` | Metadata, hints & captions |

**Typography:** `Space Grotesk` (Headings & KPIs) • `Plus Jakarta Sans` (Body & UI) • `JetBrains Mono` (Logs, IPs & CVEs)

<img src="docs/radar_divider.svg" width="100%" />

## 📂 Clean Architecture (`14` Files)

Strictly follows the course guideline folders (`models/`, `services/`, `widgets/`, `screens/`) while keeping the codebase compact and effortless to explain during defense:

```text
lib/
├── main.dart                     # App entry, Firebase init, offline cache, GoRouter
├── firebase_options.dart         # Generated FlutterFire config (Android & iOS)
├── providers.dart                # All Riverpod state providers & Attack Simulator
├── models/
│   └── app_models.dart           # Strongly typed models with fromJson / toJson
├── services/
│   ├── firebase_services.dart    # Auth, User, Firestore, Storage, FCM, Keys, ScenarioBank
│   ├── ai_api_services.dart      # GeminiService, NvdApiService, TfliteService, OcrService
│   └── comms_services.dart       # ChatService & WebRtcService (SDP/ICE signaling)
├── widgets/
│   ├── app_core.dart             # AppColors, AppTheme, AppFailure, Validators, InputSanitizer
│   └── ui_widgets.dart           # CyberCard, CyberButton, StatusBadge, StateViews, MainShell
└── screens/
    ├── auth_screens.dart         # Welcome Splash, Onboarding, Login, Register, Forgot Password
    ├── soc_screens.dart          # Dashboard (fl_chart), Labs & Alerts, Attack Simulator
    ├── ai_intel_screen.dart      # AI Mentor, ML + OCR Scanner, NIST NVD CVE Lookup
    ├── workflow_screens.dart     # Incident Investigation & Instructor Console
    └── social_screens.dart       # Conversations, Chat Room, Video Call, Leaderboard, Profile, Settings

assets/
├── images/logo.jpg               # App launcher icon & branding logo
└── ml/                           # soc_classifier.tflite + labels.json
ml_training/train_soc_model.py    # Reproducible synthetic trainer & TFL3 exporter
firestore.rules                   # Strict role-based Firestore Security Rules
test/app_test.dart                # 10 unit & widget tests
docs/                             # Animated README SVGs & Technical Report Guide
```

<img src="docs/radar_divider.svg" width="100%" />

## 🔐 Security & Privacy

- **Zero Hardcoded Secrets**: `.env`, admin SDK credentials, and APKs are excluded via `.gitignore`.
- **Encrypted Device Storage**: Gemini and optional NVD API keys are stored encrypted using `flutter_secure_storage` inside **Profile → Security & API Settings**.
- **Prompt / Log Sanitization**: `InputSanitizer.redactSensitiveData()` automatically strips API keys and bearer tokens before sending logs to Gemini AI.
- **Role-Based Access Control**: Enforced server-side via `firestore.rules` — trainees cannot self-escalate roles, publish scenarios, or access private DMs.
- **100% Synthetic Telemetry**: All attacks are isolated educational simulations; no real hosts or external networks are touched.

<img src="docs/radar_divider.svg" width="100%" />

## 🚀 Setup & Build

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Configure Firebase (Spark Free Plan)
```bash
flutterfire configure
firebase deploy --only firestore:rules
```
Enable **Email/Password** in Firebase Console → Authentication → Sign-in method.

### 3. Add Your Gemini API Key Safely
- Open the app → **Profile → Security & API Settings** → paste your Google AI Studio key (`AIza...`) — encrypted on-device.
- Or copy `.env.example` to `.env` locally (gitignored).

### 4. Retrain On-Device TFLite Model (Optional)
```bash
python ml_training/train_soc_model.py
```

### 5. Analyze, Test & Build Compact Android APKs
```bash
flutter analyze
flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64,android-arm
```

> **Note for iOS:** All iOS Firebase config (`GoogleService-Info.plist`), launcher icons, and camera/microphone `Info.plist` permissions are included. Build and run on an iPhone via **Xcode on macOS** (`flutter pub get && cd ios && pod install`).

<img src="docs/radar_divider.svg" width="100%" />

## ⏱️ 5-Minute Live Defense Flow

| Time | Action | Highlight |
| :---: | :--- | :--- |
| `0:00 – 0:45` | Welcome Splash → Login → SOC Dashboard | HTB × THM UI, XP/Level bar, `fl_chart`, Offline Banner |
| `0:45 – 1:50` | Launch **SSH Brute Force** Attack Simulator | Live terminal stream → `RULE-AUTH-001` Critical Alert |
| `1:50 – 3:10` | **ML + OCR** & **Incident Investigation** | Offline TFLite 5-class probabilities + Gemini guidance + XP award |
| `3:10 – 3:45` | **NIST NVD Live CVE Lookup** | Live `Dio` JSON parsing, CVSS badge, Retry/Error handling |
| `3:45 – 5:00` | **Group Chat & 2-Phone WebRTC Call** | Real-time `✓✓` read receipts + live audio/video call |

<div align="center">
  <br/>
  <sub>Built with ❤️ for Alexandria National University • Smart CYBERLAB — Safe, AI-Assisted Cybersecurity Education</sub>
</div>
