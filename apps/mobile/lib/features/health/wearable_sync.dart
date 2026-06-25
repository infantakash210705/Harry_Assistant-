// Future: lib/features/health/wearable_sync.dart
// Add to pubspec: health: ^10.2.0

/*
class WearableSyncService {
  Future<void> syncToday() async {
    final health = HealthFactory();
    final types = [HealthDataType.STEPS, HealthDataType.SLEEP_ASLEEP,
                   HealthDataType.HEART_RATE, HealthDataType.ACTIVE_ENERGY_BURNED];
    final authorized = await health.requestAuthorization(types);
    if (!authorized) return;

    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    final data = await health.getHealthDataFromTypes(midnight, now, types);

    // Map and POST to /api/health/log
    final steps = data.where((d) => d.type == HealthDataType.STEPS).fold<int>(0, (s, d) => s + (d.value as int));
    final exerciseMin = steps > 0 ? (steps / 100).round() : 0;
    await healthRepository.logHealthData(exerciseMinutes: exerciseMin);
  }
}
*/