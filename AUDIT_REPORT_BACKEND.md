# Comprehensive Audit Report: Backend Domain

**Date:** April 21, 2026
**Project:** Janarym AI
**Domain:** Backend (Firebase, Cloudflare Workers, Database)
**Status:** COMPLETE

## 1. Executive Summary
The backend architecture leverages high-performance edge computing (Cloudflare) and robust serverless logic (Firebase). However, two **Critical** security vulnerabilities were identified: a privilege escalation flaw in Firestore rules and a completely unauthenticated AI proxy. Addressing these is mandatory before production traffic is allowed.

---

## 2. Findings by Severity

### 2.1 CRITICAL
- **Firestore Role Escalation**: The `users` collection `create` rule allows any authenticated user to set their own `role` field.
  - **Vulnerability**: `allow create: if isSignedIn() && isOwner(uid);` permits a user to register with `role: "admin"`.
  - **Recommendation**: Explicitly restrict the `role` field during creation (e.g., `request.resource.data.role == 'member'`) or move profile creation to a Cloud Function trigger.
- **Unauthenticated OpenAI Proxy**: The Cloudflare Worker (`openai-proxy`) accepts requests from any source without authentication.
  - **Vulnerability**: Any internet user can use the project's OpenAI credits by sending requests to the worker URL.
  - **Recommendation**: Implement Firebase ID Token verification within the Cloudflare Worker to ensure only authorized app users can access the proxy.

### 2.2 HIGH
- **Hardcoded Secrets**: A production OpenAI API key was found in `mobile/Resources/Secrets.plist`. (Identified across domains).
  - **Recommendation**: Revoke the key immediately. Use environment variables in Firebase and Cloudflare Secrets for the worker.
- **Incomplete Security Rules**: Collections `discoveryTokens`, `linkRequests`, and `ai_photos` are missing from `firestore.rules`.
  - **Impact**: All client writes to these collections will fail due to default "deny" rules, breaking the BLE linking and AI photo features.
  - **Recommendation**: Add match blocks for these collections with appropriate role-based access.

### 2.3 MEDIUM
- **Sequential AI Pipeline Latency**: The `openai-proxy` waterfall (Transcribe -> Generate -> Synthesize) results in high user-perceived latency (up to 6.5s).
  - **Recommendation**: Transition to the **OpenAI Realtime API (WebSockets)** for streaming audio or execute TTS in parallel with response generation where possible.
- **Data Modeling Risks (1MB Limit)**: `symptoms` and `ai_photos` are stored as arrays/maps within the user document.
  - **Risk**: As user history grows, documents will hit the 1MB Firestore limit, causing app crashes and write failures.
  - **Recommendation**: Move these to sub-collections (`users/{uid}/symptoms/{id}`).
- **Geographic Network Latency**: Deployment in `us-central1` adds ~200ms round-trip time for Kazakhstan-based users.
  - **Recommendation**: Relocate Firebase Functions to `europe-west3` (Frankfurt) or `asia-east1` (Taiwan) for better regional performance.

### 2.4 LOW
- **Redundant Telemetry Storage**: Location and battery data are written to both `presence` and `users` collections.
  - **Recommendation**: Consolidate all volatile telemetry to the `presence` collection to reduce write costs.
- **Model Naming**: Usage of `gpt-4.1-mini` in the worker is non-standard.
  - **Recommendation**: Update to production-standard model names (e.g., `gpt-4o-mini`).

---

## 3. Specialized Audit Findings

### 3.1 Database Schema
- **Structure**: Uses a "Fat Document" pattern for user profiles. While convenient, it increases data transfer costs for simple profile reads.
- **Security**: Helper functions like `isAdmin()` and `isOwner()` are well-implemented but currently undermined by the `create` rule flaw.

### 3.2 Performance & Scaling
- **Firebase Functions (v2)**: Excellent scaling properties (1000+ concurrent).
- **Cloudflare Workers**: Edge deployment ensures near-zero cold starts for the AI proxy entry point.

### 3.3 API Integration
- **Realtime Session Function**: The `createOpenAIRealtimeSession` function in Firebase is correctly implemented and secure, providing ephemeral tokens to the client.

---

## 4. Final Recommendations
1. **Patch Firestore**: Fix the insecure `create` rule immediately to prevent admin-rights theft.
2. **Secure Proxy**: Add authentication middleware to the Cloudflare Worker.
3. **Refactor Storage**: Migrate health and photo logs to sub-collections to ensure long-term document scalability.
4. **Optimize Latency**: Implement streaming via the Realtime API to improve the UX for visually impaired users.
