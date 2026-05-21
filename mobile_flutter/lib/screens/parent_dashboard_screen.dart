import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_theme.dart';
import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/onboarding_provider.dart';
import '../l10n/app_text.dart';

/// Highly-advanced premium Glassmorphic Parent Dashboard Screen.
class ParentDashboardScreen extends StatefulWidget {
  const ParentDashboardScreen({super.key});

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends State<ParentDashboardScreen> {
  // Safe zone constants
  static const double homeLat = 43.238949;
  static const double homeLon = 76.889709;
  static const double schoolLat = 43.220127;
  static const double schoolLon = 76.908235;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final onboarding = context.watch<OnboardingProvider>();
    final lang = onboarding.currentLanguage;
    final children = auth.currentUser?.children ?? [];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF070712),
              Color(0xFF0F0F23),
              Color(0xFF180A2B),
            ],
          ),
        ),
        child: SafeArea(
          child: children.isEmpty
              ? _buildNoChildrenLinked(context, lang)
              : _buildDashboardContent(context, children.first, lang, auth),
        ),
      ),
    );
  }

  Widget _buildNoChildrenLinked(BuildContext context, AppLanguage lang) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.child_care_rounded, size: 64, color: AppTheme.accent),
                  const SizedBox(height: 20),
                  Text(
                    AppText.pick('Балалар табылмады', 'Дети не найдены', language: lang),
                    style: AppTheme.heading2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppText.pick(
                      'Сіздің аккаунтыңызға тіркелген балалар жоқ. Баланы тіркеу үшін жүйе әкімшісіне немесе қолдау қызметіне хабарласыңыз.',
                      'К вашему аккаунту не привязаны дети. Для привязки профиля ребенка обратитесь к администратору или в службу поддержки.',
                      language: lang,
                    ),
                    style: AppTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => context.read<AuthProvider>().signOut(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.error.withOpacity(0.8),
                      foregroundColor: Colors.white,
                    ),
                    child: Text(AppText.pick('Шығу', 'Выйти', language: lang)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMockDashboardContent(
      BuildContext context, String childUid, AppLanguage lang, AuthProvider auth) {
    // Generate a periodic mock stream that simulates child movement
    final mockStream = Stream<Map<String, dynamic>>.periodic(
      const Duration(seconds: 3),
      (tick) {
        // Walk child between home and school
        final double progress = (tick % 100) / 100.0;
        final double lat = homeLat + (schoolLat - homeLat) * progress;
        final double lon = homeLon + (schoolLon - homeLon) * progress;
        final double speed = progress == 0.0 || progress == 1.0 ? 0.0 : 4.2;
        final String transportType = speed == 0.0
            ? AppText.pick('📍 Орнында', '📍 На месте', en: '📍 Stationary', language: lang)
            : AppText.pick('🚶‍♂️ Жаяу', '🚶‍♂️ Пешком', en: '🚶‍♂️ Walking', language: lang);
        final int batteryLevel = (95 - (tick ~/ 5)).clamp(5, 100);
        final bool isMoving = speed > 0.0;
        
        return {
          'latitude': lat,
          'longitude': lon,
          'speed': speed,
          'transportType': transportType,
          'batteryLevel': batteryLevel,
          'isMoving': isMoving,
          'lastUpdated': DateTime.now(),
        };
      },
    );

    return StreamBuilder<Map<String, dynamic>>(
      stream: mockStream,
      initialData: {
        'latitude': homeLat,
        'longitude': homeLon,
        'speed': 0.0,
        'transportType': AppText.pick('📍 Орнында', '📍 На месте', en: '📍 Stationary', language: lang),
        'batteryLevel': 95,
        'isMoving': false,
        'lastUpdated': DateTime.now(),
      },
      builder: (context, snapshot) {
        final data = snapshot.data!;
        final double lat = data['latitude'] as double;
        final double lon = data['longitude'] as double;
        final double speed = data['speed'] as double;
        final String transportType = data['transportType'] as String;
        final int batteryLevel = data['batteryLevel'] as int;
        final bool isMoving = data['isMoving'] as bool;
        final DateTime lastUpdated = data['lastUpdated'] as DateTime;

        // Calculate Geofence status
        final double distanceToHome = Geolocator.distanceBetween(lat, lon, homeLat, homeLon);
        final double distanceToSchool = Geolocator.distanceBetween(lat, lon, schoolLat, schoolLon);
        final bool outOfGeofence = distanceToHome > 1000.0 && distanceToSchool > 1000.0;

        // Dynamic theme color
        Color statusColor = AppTheme.primary;
        if (outOfGeofence) {
          statusColor = AppTheme.error;
        } else if (isMoving) {
          statusColor = AppTheme.primary;
        } else {
          statusColor = Colors.amber;
        }

        return Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader('${auth.currentUser?.name ?? 'Ата-ана'} (Demo)', lang),
                  const SizedBox(height: 12),
                  
                  // Demo Warning Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                      border: Border.all(color: Colors.amber.withOpacity(0.35)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.amber, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            AppText.pick(
                              'Қолданба демо / офлайн режимде жұмыс істеп тұр. Көрсетілген деректер - симуляциялық мәліметтер.',
                              'Приложение работает в демо / офлайн режиме. Отображаются симуляционные данные.',
                              en: 'App is running in demo/offline mode. Displaying simulated tracking telemetry.',
                              language: lang,
                            ),
                            style: AppTheme.bodySmall.copyWith(color: Colors.amber, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  if (outOfGeofence) ...[
                    const GeofenceBreachWidget(),
                    const SizedBox(height: 16),
                  ],

                  _buildMainTelemetryCard(
                    lat: lat,
                    lon: lon,
                    speed: speed,
                    transportType: transportType,
                    batteryLevel: batteryLevel,
                    lastUpdated: lastUpdated,
                    statusColor: statusColor,
                    isMoving: isMoving,
                    lang: lang,
                  ),
                  const SizedBox(height: 20),

                  _buildNavigationCard(lat, lon, lang),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDashboardContent(
      BuildContext context, String childUid, AppLanguage lang, AuthProvider auth) {
    if (!auth.isFirebaseAvailable) {
      return _buildMockDashboardContent(context, childUid, lang, auth);
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(childUid)
          .collection('status')
          .doc('status')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return _buildNoTelemetryView(context, childUid, lang);
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final double lat = (data['latitude'] as num?)?.toDouble() ?? 0.0;
        final double lon = (data['longitude'] as num?)?.toDouble() ?? 0.0;
        final double speed = (data['speed'] as num?)?.toDouble() ?? 0.0;
        final String transportType = data['transportType'] as String? ?? '📍 На месте';
        final int batteryLevel = (data['batteryLevel'] as num?)?.toInt() ?? 100;
        final bool isMoving = data['isMoving'] as bool? ?? false;
        final Timestamp? lastUpdatedTs = data['lastUpdated'] as Timestamp?;
        final DateTime lastUpdated = lastUpdatedTs?.toDate() ?? DateTime.now();

        // Calculate Geofence status
        final double distanceToHome = Geolocator.distanceBetween(lat, lon, homeLat, homeLon);
        final double distanceToSchool = Geolocator.distanceBetween(lat, lon, schoolLat, schoolLon);
        final bool outOfGeofence = distanceToHome > 1000.0 && distanceToSchool > 1000.0;

        // Dynamic theme color depending on active status and geofencing breach
        Color statusColor = AppTheme.primary;
        if (outOfGeofence) {
          statusColor = AppTheme.error;
        } else if (transportType.contains('транспорте') || transportType.contains('Автобус')) {
          statusColor = AppTheme.accent;
        } else if (transportType.contains('Бег') || transportType.contains('Самокат')) {
          statusColor = AppTheme.processing;
        } else if (transportType.contains('Пешком')) {
          statusColor = AppTheme.primary;
        } else {
          statusColor = Colors.amber;
        }

        return Stack(
          children: [
            // Scrollable premium body
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(auth.currentUser?.name ?? 'Родитель', lang),
                  const SizedBox(height: 20),
                  
                  // Geofence alerting block at top of dashboard
                  if (outOfGeofence) ...[
                    const GeofenceBreachWidget(),
                    const SizedBox(height: 16),
                  ],

                  // Glassmorphic main status card
                  _buildMainTelemetryCard(
                    lat: lat,
                    lon: lon,
                    speed: speed,
                    transportType: transportType,
                    batteryLevel: batteryLevel,
                    lastUpdated: lastUpdated,
                    statusColor: statusColor,
                    isMoving: isMoving,
                    lang: lang,
                  ),
                  const SizedBox(height: 20),

                  // Maps Integration card
                  _buildNavigationCard(lat, lon, lang),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(String parentName, AppLanguage lang) {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppText.pick('Ата-ана бақылауы', 'Родительский контроль', language: lang),
              style: AppTheme.heading2.copyWith(letterSpacing: -0.5),
            ),
            const SizedBox(height: 2),
            Text(
              '${AppText.pick('Қош келдіңіз', 'Добро пожаловать', language: lang)}, $parentName',
              style: AppTheme.bodySmall,
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          onPressed: () => _showLogoutConfirmation(context, lang),
          icon: const Icon(Icons.logout_rounded, color: AppTheme.error, size: 24),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withOpacity(0.04),
            shape: const CircleBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildMainTelemetryCard({
    required double lat,
    required double lon,
    required double speed,
    required String transportType,
    required int batteryLevel,
    required DateTime lastUpdated,
    required Color statusColor,
    required bool isMoving,
    required AppLanguage lang,
  }) {
    final String formattedTime =
        '${lastUpdated.hour.toString().padLeft(2, '0')}:${lastUpdated.minute.toString().padLeft(2, '0')}:${lastUpdated.second.toString().padLeft(2, '0')}';

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            border: Border.all(
              color: statusColor.withOpacity(0.35),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: statusColor.withOpacity(0.08),
                blurRadius: 24,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Column(
            children: [
              // Heartbeat update indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor,
                          boxShadow: [
                            BoxShadow(
                              color: statusColor,
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isMoving
                            ? AppText.pick('БЕЛСЕНДІ ҚОЗҒАЛЫС', 'АКТИВНОЕ ДВИЖЕНИЕ', language: lang)
                            : AppText.pick('СТАТИКАЛЫҚ КҮЙ', 'СТАТИЧЕСКОЕ СОСТОЯНИЕ', language: lang),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textTertiary,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    formattedTime,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Interactive Digital Speedometer
              SpeedometerWidget(
                speed: speed,
                status: transportType,
                themeColor: statusColor,
              ),
              const SizedBox(height: 28),

              // Secondary Telemetry row
              Row(
                children: [
                  Expanded(
                    child: BatteryStatusWidget(batteryLevel: batteryLevel),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildCoordinatesWidget(lat, lon, lang),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoordinatesWidget(double lat, double lon, AppLanguage lang) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.my_location_rounded, color: AppTheme.accent, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppText.pick('ГЕО-КООРДИНАТАЛАР', 'ГЕО-КООРДИНАТЫ', language: lang),
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textTertiary,
                ),
              ),
              Text(
                '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}',
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationCard(double lat, double lon, AppLanguage lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 12.0),
          child: Text(
            AppText.pick('ҚОСЫМШАЛАРДА БАҒЫТТАУ', 'НАВИГАЦИЯ В ПРИЛОЖЕНИЯХ', language: lang),
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppTheme.textTertiary,
              letterSpacing: 1.0,
            ),
          ),
        ),
        Row(
          children: [
            // Yandex Maps Premium Button
            Expanded(
              child: GestureDetector(
                onTap: () => _launchYandexMaps(lat, lon),
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF3B30), Color(0xFFFF9500)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF3B30).withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.map_rounded, color: Colors.white, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        AppText.pick('Яндекс.Карты', 'Яндекс.Карты', language: lang),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // 2GIS Premium Button
            Expanded(
              child: GestureDetector(
                onTap: () => _launch2GIS(lat, lon),
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2E7D32).withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.navigation_rounded, color: Colors.white, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        AppText.pick('2GIS', '2GIS', language: lang),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNoTelemetryView(BuildContext context, String childUid, AppLanguage lang) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.signal_wifi_bad_rounded, size: 64, color: Colors.amber),
                  const SizedBox(height: 20),
                  Text(
                    AppText.pick('Байланыс орнатылмады', 'Нет данных телеметрии', language: lang),
                    style: AppTheme.heading2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppText.pick(
                      'Баланың құрылғысынан гео-позиция деректері әлі алынбады. Ол үшін баланың телефонында Janarym қолданбасы іске қосылуы қажет.',
                      'Данные о местоположении устройства ребенка еще не поступили. Для начала работы запустите приложение Janarym на телефоне ребенка.',
                      language: lang,
                    ),
                    style: AppTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.read<AuthProvider>().signOut(),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.divider),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                            ),
                          ),
                          child: Text(AppText.pick('Шығу', 'Выйти', language: lang)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => setState(() {}),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(AppText.pick('Жаңарту', 'Обновить', language: lang)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _launchYandexMaps(double lat, double lon) async {
    final String iosUrl = 'yandexmaps://maps.yandex.ru/?pt=$lon,$lat&z=16&l=map';
    final String androidUrl =
        'intent://maps.yandex.ru/?pt=$lon,$lat&z=16&l=map#Intent;scheme=yandexmaps;package=ru.yandex.yandexmaps;end';
    final String webUrl = 'https://maps.yandex.ru/?pt=$lon,$lat&z=16';

    try {
      if (Platform.isIOS) {
        final Uri iosUri = Uri.parse(iosUrl);
        if (await canLaunchUrl(iosUri)) {
          await launchUrl(iosUri, mode: LaunchMode.externalApplication);
          return;
        }
      } else if (Platform.isAndroid) {
        final Uri androidUri = Uri.parse(androidUrl);
        if (await canLaunchUrl(androidUri)) {
          await launchUrl(androidUri, mode: LaunchMode.externalApplication);
          return;
        }
      }

      // Fallback
      final Uri webUri = Uri.parse(webUrl);
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error launching Yandex Maps: $e');
      final Uri webUri = Uri.parse(webUrl);
      await launchUrl(webUri, mode: LaunchMode.platformDefault);
    }
  }

  Future<void> _launch2GIS(double lat, double lon) async {
    final String dgisUrl = 'dgis://2gis.ru/geo/$lon,$lat';
    final String webUrl = 'https://2gis.kz/geo/$lon,$lat';

    try {
      final Uri dgisUri = Uri.parse(dgisUrl);
      if (await canLaunchUrl(dgisUri)) {
        await launchUrl(dgisUri, mode: LaunchMode.externalApplication);
      } else {
        // Fallback
        final Uri webUri = Uri.parse(webUrl);
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Error launching 2GIS: $e');
      final Uri webUri = Uri.parse(webUrl);
      await launchUrl(webUri, mode: LaunchMode.platformDefault);
    }
  }

  void _showLogoutConfirmation(BuildContext context, AppLanguage lang) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMedium)),
        title: Text(AppText.pick('Шығу', 'Выйти', language: lang), style: AppTheme.heading3),
        content: Text(
          AppText.pick('Панельден шыққыңыз келеді ме?', 'Вы действительно хотите выйти?', language: lang),
          style: AppTheme.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(AppText.pick('Жоқ', 'Нет', language: lang)),
          ),
          TextButton(
            onPressed: () {
              context.read<AuthProvider>().signOut();
              Navigator.of(ctx).pop();
            },
            child: Text(
              AppText.pick('Иә, шығу', 'Да, выйти', language: lang),
              style: const TextStyle(color: AppTheme.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dynamic premium speedometer widget displaying real-time velocity.
class SpeedometerWidget extends StatelessWidget {
  final double speed;
  final String status;
  final Color themeColor;

  const SpeedometerWidget({
    super.key,
    required this.speed,
    required this.status,
    required this.themeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer glowing ring
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.transparent,
              border: Border.all(
                color: themeColor.withOpacity(0.08),
                width: 12,
              ),
              boxShadow: [
                BoxShadow(
                  color: themeColor.withOpacity(0.15),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          // Progress arc
          SizedBox(
            width: 176,
            height: 176,
            child: CircularProgressIndicator(
              value: (speed / 60.0).clamp(0.0, 1.0), // Cap at 60 km/h scale
              strokeWidth: 8,
              color: themeColor,
              backgroundColor: Colors.white.withOpacity(0.05),
            ),
          ),
          // Content parameters
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                speed.toStringAsFixed(1),
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary,
                  letterSpacing: -1.5,
                ),
              ),
              const Text(
                'КМ/Ч',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textTertiary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: themeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: themeColor.withOpacity(0.3), width: 1),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: themeColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Premium Glassmorphic battery status telemetry indicator.
class BatteryStatusWidget extends StatelessWidget {
  final int batteryLevel;

  const BatteryStatusWidget({super.key, required this.batteryLevel});

  @override
  Widget build(BuildContext context) {
    final bool isLow = batteryLevel <= 20;
    final Color color = isLow ? AppTheme.error : AppTheme.primary;
    final IconData icon = batteryLevel >= 90
        ? Icons.battery_full_rounded
        : batteryLevel >= 65
            ? Icons.battery_6_bar_rounded
            : batteryLevel >= 35
                ? Icons.battery_3_bar_rounded
                : batteryLevel >= 20
                    ? Icons.battery_2_bar_rounded
                    : Icons.battery_alert_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'БАТАРЕЯ',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textTertiary,
                ),
              ),
              Text(
                '$batteryLevel%',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pulsing Crimson Warn Card alerting the parent of child's safety exit bounds.
class GeofenceBreachWidget extends StatefulWidget {
  const GeofenceBreachWidget({super.key});

  @override
  State<GeofenceBreachWidget> createState() => _GeofenceBreachWidgetState();
}

class _GeofenceBreachWidgetState extends State<GeofenceBreachWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final lang = onboarding.currentLanguage;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final double opacity = 0.4 + (_pulseController.value * 0.6);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: AppTheme.error.withOpacity(0.12 * opacity),
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            border: Border.all(
              color: AppTheme.error.withOpacity(0.85 * opacity),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.error.withOpacity(0.15 * opacity),
                blurRadius: 16,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppTheme.error.withOpacity(opacity),
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppText.pick(
                    '⚠️ БАЛА ҚАУІПСІЗ ЗОНАДАН ШЫҚТЫ!',
                    '⚠️ РЕБЕНОК ВНЕ БЕЗОПАСНОЙ ЗОНЫ!',
                    language: lang,
                  ),
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.error.withOpacity(opacity),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
