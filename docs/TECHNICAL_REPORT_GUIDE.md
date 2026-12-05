# Smart CYBERLAB — Technical Report & 5-Minute Demo Guide

Use this structured guide to export your PDF Technical Project Report and run your 5-minute live defense.

## 1. Project Overview & Problem Statement
Cybersecurity beginners and university students often lack hands-on practice triaging real Security Operations Center (SOC) alerts. **Smart CYBERLAB** provides an isolated, safe, mobile-first SOC training simulator integrating Firebase, live NIST NVD CVE intelligence, Google Gemini AI, on-device TensorFlow Lite ML, ML Kit OCR, real-time chat, and WebRTC video calling.

## 2. Implemented Features & Bonus Coverage
- **Core UI & Navigation**: HTB x THM dark theme, responsive Material 3 layouts, `GoRouter` with auth and role guards, `Riverpod` state management.
- **Firebase (Spark Free Plan)**: Firebase Authentication (`trainee` / `instructor` roles), Cloud Firestore with real-time streams and offline persistence, Firebase Storage (with resilient thumbnail fallback on Spark), and custom `firestore.rules`.
- **External Live APIs (`Dio` + `fromJson`)**:
  - **NIST NVD API v2.0** (`NvdApiService` -> `CveItem.fromJson`) with loading, empty, 15s timeout, offline detection, and Retry button.
  - **Google Gemini REST API** (`GeminiService` -> `GeminiAnalysisResult.fromJson`) with sanitized log redaction and encrypted local key storage (`flutter_secure_storage`).
- **All 5 Bonus Categories**:
  1. **Real-Time Chat**: 1-on-1 & Group rooms, Firestore streams, read receipts (`readBy`), image sharing.
  2. **Video Calling**: Peer-to-peer **WebRTC** (`flutter_webrtc`) with Firestore SDP/ICE signaling and STUN servers.
  3. **Advanced Firebase Architecture**: Role-based `firestore.rules`, offline persistence + UI banner, notification service.
  4. **On-Device AI/ML**: Real trained **TensorFlow Lite** model (`assets/ml/soc_classifier.tflite`, 5 SOC classes, trained via `ml_training/train_soc_model.py`) + **Google ML Kit OCR** screenshot scanner.
  5. **Innovative Feature**: Interactive synthetic Attack Simulator with threshold detection rules, branching analyst decisions, automated grading, and XP progression.

## 3. 5-Minute Live Defense Script (Suggested Flow)
1. **0:00–0:45 — Login & SOC Dashboard**: Show role-based auth, XP/level bar, `fl_chart` telemetry, and offline banner test.
2. **0:45–2:00 — Attack Simulator & Alert**: Open *SSH & Portal Brute Force Surge*, press *Start Attack Simulation*, watch live log generation trigger `RULE-AUTH-001`.
3. **2:00–3:15 — AI + On-Device ML Investigation**: Open the alert -> run **On-Device TFLite + Gemini AI** -> select Severity, Conclusion, Response Action -> submit for XP!
4. **3:15–3:50 — Live NIST NVD Threat Intel**: Search `CVE-2024-3094` or `OpenSSL`, show live CVSS score & Retry/error handling.
5. **3:50–5:00 — Real-Time Chat & 2-Phone WebRTC Video Call**: Send a chat message (show `✓✓` read receipt) and place a live video call to the second phone!
