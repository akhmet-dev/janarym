# 🚀 Master Implementation Prompt: Janarym AI Audit Remediation

**Instruction to Agent:** 
"You are tasked with the complete remediation and implementation phase for the Janarym AI 3 project. Your work is grounded in a massive 12-agent parallel audit that was recently completed. Your goal is to systematically fix the Critical and High severity issues across the Mobile, Backend, and Firmware domains while preserving the existing architecture."

---

## 📋 Context & Source Material
I have performed a multifaced, deep audit of the entire repository (1000+ files). The following reports are your source of truth. READ THEM FIRST:

1.  **`AUDIT_REPORT_MOBILE.md`**: Focus on Swift/iOS, Security (Secrets), and Logic (Localization).
2.  **`AUDIT_REPORT_BACKEND.md`**: Focus on Firebase Rules, OpenAI Proxy Security, and Latency.
3.  **`AUDIT_REPORT_FIRMWARE.md`**: Focus on ESP32-CAM Authentication, Wi-Fi NVS storage, and Frame Pacing.

---

## 🎯 Immediate Priority: Phase 1 (Security Hardening)
*Do not proceed to other tasks until these are resolved:*

1.  **Revoke & Rotate**: The OpenAI API key has been leaked in `Secrets.plist`. Rotate the key and implement a `.env` or CI/CD secret injection.
2.  **Firestore Lockdown**: Fix the `create` rules in `firestore.rules` to prevent role-escalation (any user becoming admin).
3.  **Proxy Authentication**: Add a required `Authorization` header check to the Cloudflare Worker (`workers/openai-proxy`).
4.  **Firmware Auth**: Add Basic Auth to the MJPEG `/stream` endpoint in `firmware/src/main.cpp`.

---

## ⚡ Secondary Priority: Phase 2 (Stability & UX)
1.  **Latency Reduction**: Refactor the Backend Proxy from sequential chaining (2.5s-6.5s) to the **OpenAI Realtime API** (streaming audio).
2.  **Data Migration**: Move sensitive medical data from `UserDefaults` to the **iOS Keychain**.
3.  **Localization**: Unify `LanguageResolver` and `AppError` to support English, Kazakh, and Russian consistently.
4.  **Firmware Pacing**: Implement a 20-30 FPS cap in the firmware loop to prevent radio/thermal contention.

---

## 🛠️ Execution Protocol
- **Research**: Read the specific files mentioned in the reports (e.g., `AppLifecycleCoordinator.swift`, `index.js`, `main.cpp`).
- **Strategy**: Propose a plan that uses **sequential merges** and runs `.agent/scripts/checklist.py` after every domain fix.
- **Verification**: Every fix MUST pass the project's native `verify_all.py` script.

---

## 🔍 Technical Deep-Dive & Surgical Context
*For the implementation agent: These are specific locations of "fragile" code identified by the audit swarms:*

### 📱 Mobile (iOS)
- **`AssistantCoordinator.swift`**: Look for `asyncAfter(deadline: .now() + 0.2)`. This magic delay for camera activation is brittle and needs a state-driven replacement.
- **`MedCardRepository.swift`**: Currently uses `UserDefaults.standard` for medical data. This MUST be migrated to the Keychain.
- **`AppError.swift`**: Lacks English localization; decoupled error reporting is needed for the visually impaired.

### 🌐 Backend
- **`workers/openai-proxy/index.js`**:
    - **Security**: Lacks an API key check (anyone can use your budget).
    - **Performance**: Uses a manual `for` loop for Base64 binary conversion. Replace with `Uint8Array` or a native buffer utility.
    - **Latency**: The Whisper -> GPT -> TTS chain is sequential. Propose a migration to the **OpenAI Realtime WebSocket API**.

### 🔌 Firmware (ESP32)
- **`firmware/src/main.cpp`**: 
    - The MJPEG stream loop is "greedy." Add a `delay()` or frame-pacing logic to target 20-30 FPS to prevent thermal throttling.
    - Wi-Fi credentials are in `secrets.h`. Migrate these to **NVS (Non-Volatile Storage)** to allow for dynamic provisioning.

---

**Objective for next turn:** "Start by analyzing the CRITICAL issues in the 3 audit reports and propose a multi-phase implementation plan for Phase 1 (Security Hardening)."
