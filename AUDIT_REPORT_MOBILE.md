# Comprehensive Audit Report: Mobile Domain

**Date:** April 21, 2026
**Project:** Janarym AI
**Domain:** Mobile (iOS/SwiftUI)
**Status:** COMPLETE

## 1. Executive Summary
The Janarym mobile application demonstrates high proficiency in modern SwiftUI development, featuring a robust MVVM architecture and idiomatic lifecycle management. However, critical vulnerabilities exist regarding secret management (hardcoded API keys) and architectural technical debt in centralized styling and language consistency. The app is well-positioned for scaling provided the security and design system recommendations are addressed.

---

## 2. Findings by Severity

### 2.1 CRITICAL
- **Hardcoded Production Secrets**: A live OpenAI API key (`sk-svcacct-...`) was found hardcoded in `mobile/Resources/Secrets.plist`. This allows unauthorized access to the project's OpenAI billing and resources if the repository is exposed.
  - **Recommendation**: Revoke the key immediately. Move to a CI/CD-injected secret management system or use a secure backend proxy for all AI operations. Add `Secrets.plist` to `.gitignore`.
- **Language Support Inconsistency**: `LanguageResolver` supports English, Kazakh, and Russian, but `OnboardingStore` and `AppError` lack comprehensive English localization. This leads to broken UX or default Russian messages for English speakers.
  - **Recommendation**: Align all language enums across the app. Ensure `AppText` and `AppError` provide full coverage for all supported languages (EN/KK/RU).

### 2.2 HIGH
- **Architecture & Technical Debt**: 
  - **Singleton Proliferation**: Heavy reliance on `shared` singletons (`AssistantCoordinator`, `AuthService`) creates tight coupling.
  - **Coordinator Overload**: `AssistantCoordinator` manages too many disparate services (Camera, Speech, AI), violating the Single Responsibility Principle.
  - **Recommendation**: Transition toward Dependency Injection or SwiftUI `@Environment`. Refactor `AssistantCoordinator` into specialized sub-coordinators.
- **Brittle Async Handling**: Use of `DispatchQueue.main.asyncAfter` with magic numbers (e.g., 0.2s) for assistant activation is prone to race conditions on slower devices.
  - **Recommendation**: Use Swift Concurrency (`Task` / `await`) or state-driven observers to trigger activations only when underlying services are ready.

### 2.3 MEDIUM
- **Lack of Centralized Design System**: Colors, fonts, and common UI components (like `MCSection`) are defined locally or hardcoded as magic numbers. 
  - **Recommendation**: Create a `Theme` namespace in `Core/`. Define **Named Colors** in `Assets.xcassets`. Move reusable components to a shared library.
- **Inefficient String Normalization**: The `normalize` function in `StringNormalizer` uses expensive character-to-string mappings and joining for every input.
  - **Recommendation**: Optimize using `String.filter` or direct Regex-based normalization to reduce memory allocations.
- **Language Fallback Logic**: `LanguageResolver` defaults to English when identification fails, which may not be ideal for the primary Kazakhstan-based user demographic.
  - **Recommendation**: Fallback to the user's preferred language (set in profile) instead of a hardcoded default.

### 2.4 LOW
- **Redundant Event Listeners**: `RootView` uses multiple redundant listeners for permission changes.
  - **Recommendation**: Consolidate permission monitoring into a single `PermissionManager` and expose a unified state.
- **Technical Error Messaging**: Error messages for `missingAPIKey` explicitly mention `Secrets.plist`, which is confusing and potentially insecure for end-users.
  - **Recommendation**: Use user-friendly error copy (e.g., "Service connection error").

---

## 3. Specialized Audit Findings

### 3.1 SwiftUI & Lifecycle
- **Strength**: Use of `scenePhase` and `ViewModifier` for lifecycle events is clean and robust.
- **Observation**: `JanarymApp` effectively adapts `AppDelegate` for Firebase integration while maintaining a pure SwiftUI entry point.

### 3.2 UX & Assets
- **Finding**: Exclusively uses SF Symbols. While consistent, the app lacks custom branding assets in `Assets.xcassets`.
- **Observation**: Glassmorphism effects using `.ultraThinMaterial` and `RoundedRectangle` provide a modern, high-quality aesthetic.

### 3.3 Logic & Edge Cases
- **Strength**: Phonetic wake word detection for "Жанарым" is robust across multiple transliteration variants (janarym, zhanarym, etc.).
- **Observation**: Mode detection only returns the first match, preventing complex multi-intent commands.

---

## 4. Final Recommendations
1. **Security First**: Purge hardcoded keys and fix Firestore rule bypasses (identified in Backend audit).
2. **Unified Localization**: Ensure EN/KK/RU parity across the entire codebase.
3. **Design System**: Centralize UI constants to prevent styling drift.
4. **Refactor Singletons**: Move toward a more testable, injected architecture.
