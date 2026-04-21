# Comprehensive Audit Report: Firmware Domain

**Date:** April 21, 2026
**Project:** Janarym AI
**Domain:** Firmware (ESP32-CAM / PlatformIO)
**Status:** COMPLETE

## 1. Executive Summary
The firmware provides a functional MJPEG streaming and BLE discovery foundation. However, it is currently in a "Prototype" state with **Critical** security and stability gaps. The most urgent issues are the unauthenticated camera stream and the lack of an OTA update mechanism, which prevents remote remediation of discovered flaws.

---

## 2. Findings by Severity

### 2.1 CRITICAL
- **Unauthenticated Camera Stream**: Port 80 endpoints (`/stream` and `/snapshot`) have no authentication.
  - **Vulnerability**: Anyone on the local Wi-Fi network can view the live camera feed without a password.
  - **Recommendation**: Implement Basic Authentication or a token-based handshake in the HTTP handlers.
- **Hardcoded Wi-Fi Credentials**: SSID and Password are stored in plain text in `secrets.h`.
  - **Impact**: Credentials can be extracted from the binary or flash. Users cannot change Wi-Fi networks without re-flashing.
  - **Recommendation**: Implement a Wi-Fi Provisioning manager (e.g., ESP-PROVISIONING) to store credentials in NVS.

### 2.2 HIGH
- **Insecure BLE Beacon**: The "JANARYM-CAM" BLE server is open and unencrypted.
  - **Impact**: Any device can read the characteristic containing the device's local IP.
  - **Recommendation**: Enable `BLESecurity` with mandatory pairing/encryption for all characteristics.
- **Lack of OTA Update Mechanism**: No Over-the-Air update logic is implemented.
  - **Impact**: The device must be physically connected to a computer to fix bugs or security holes.
  - **Recommendation**: Integrate signed/verified OTA (e.g., `ArduinoOTA`) to allow remote patching.
- **Unpinned Build Dependencies**: `platformio.ini` does not lock the platform or framework versions.
  - **Impact**: Future "clean" builds may pull incompatible core updates, breaking camera or radio drivers.
  - **Recommendation**: Pin versions (e.g., `platform = espressif32 @ 6.10.0`).

### 2.3 MEDIUM
- **Lack of Frame Pacing**: The MJPEG loop is "uncapped," pushing frames as fast as possible.
  - **Impact**: Leads to high CPU usage, thermal throttling, and potential brownouts on weak power supplies.
  - **Recommendation**: Implement a frame-rate cap (e.g., 20-25 FPS) using `vTaskDelay`.
- **Memory Starvation Risk**: While PSRAM is correctly utilized, concurrent streams are not limited.
  - **Impact**: More than 2 concurrent MJPEG streams will likely starve the heap and crash the device.
  - **Recommendation**: Limit the web server to a maximum of 2 concurrent connections.
- **Missing DevOps Tooling**: No `secrets.h.example` for new developers and no `esp32_exception_decoder` for crash analysis.
  - **Recommendation**: Add a template secrets file and configure monitor filters in `platformio.ini`.

### 2.4 LOW
- **Permissive CORS Policy**: All responses include `Access-Control-Allow-Origin: *`.
  - **Recommendation**: Restrict to the specific app origin or remove if cross-domain browser access is not required.
- **Stale BLE IP**: The IP address in the BLE beacon is set only at startup.
  - **Recommendation**: Periodically update the characteristic value to handle DHCP lease changes.

---

## 3. Specialized Audit Findings

### 3.1 Real-time Core Logic
- **Success**: Effective use of PSRAM for VGA buffers prevents frame drops during compression.
- **Stability**: Good awareness of brownout protection by avoiding startup flash pulses.

### 3.2 Memory Audit
- **Allocation**: Symmetrical allocation/deallocation (`esp_camera_fb_get` / `return`) verified.
- **Fragmentation**: Minimal risk as most dynamic usage is confined to the `setup()` phase.

### 3.3 Build Environment
- **Structure**: PlatformIO usage is appropriate, but the single-environment model (`[env:esp32cam]`) makes it difficult to separate debug and production builds.

---

## 4. Final Recommendations
1. **Secure the Feed**: Add authentication to the camera stream immediately.
2. **Implement OTA**: Ensure the device can be updated remotely before field deployment.
3. **Harden Radio**: Add pairing to BLE and move Wi-Fi credentials to NVS.
4. **Stabilize Performance**: Cap the FPS to 25 to improve thermal and power stability.
