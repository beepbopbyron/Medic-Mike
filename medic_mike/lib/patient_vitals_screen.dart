import 'package:flutter/material.dart';
import 'package:flutter_ecg_monitor/flutter_ecg_monitor.dart';

import 'app_theme.dart';

/// Optional readings make this screen ready to receive a monitor feed later.
/// Null values intentionally render as unavailable instead of implying data.
class VitalsSnapshot {
  const VitalsSnapshot({
    this.heartRateBpm,
    this.systolicBloodPressure,
    this.diastolicBloodPressure,
    this.respiratoryRatePerMinute,
    this.oxygenSaturationPercent,
    this.temperatureCelsius,
  });

  final int? heartRateBpm;
  final int? systolicBloodPressure;
  final int? diastolicBloodPressure;
  final int? respiratoryRatePerMinute;
  final double? oxygenSaturationPercent;
  final double? temperatureCelsius;
}

class PatientVitalsScreen extends StatelessWidget {
  const PatientVitalsScreen({
    super.key,
    required this.patient,
    this.vitals = const VitalsSnapshot(),
  });

  final String patient;
  final VitalsSnapshot vitals;

  @override
  Widget build(BuildContext context) {
    final bloodPressure =
        vitals.systolicBloodPressure == null ||
            vitals.diastolicBloodPressure == null
        ? '—'
        : '${vitals.systolicBloodPressure}/${vitals.diastolicBloodPressure}';

    return Scaffold(
      backgroundColor: MedicMikeColors.background,
      appBar: AppBar(
        title: Text(
          patient,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: Container(height: 4, color: MedicMikeColors.gold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF081A16),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: MedicMikeColors.blue, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: MedicMikeColors.blue.withValues(alpha: 0.16),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 13, 16, 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.monitor_heart_rounded,
                            color: Color(0xFF49F58B),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'II Lead',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          Text(
                            '89 BPM',
                            style: TextStyle(
                              color: const Color.fromARGB(255, 17, 141, 6)
                                  .withValues(alpha: 0.9),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const demoHeartRate = 89.0;
                          const visibleBeats = 8.0;
                          final visibleSeconds =
                              visibleBeats * 60 / demoHeartRate;

                          return EcgMonitor(
                            height: 112,
                            config: EcgMonitorConfig(
                              heartRateBPM: demoHeartRate,
                              // Tune cursor speed to show about eight beats
                              // across the available width on any device.
                              cursorSpeedPixelsPerSecond:
                                  constraints.maxWidth / visibleSeconds,
                              beatSpikeAmplitude: 20,
                              lineThickness: 1.8,
                              gapMinPixels: 8,
                              gapMaxPixels: 16,
                              color: const Color(0xFF18B85A),
                              tipColor: const Color(0xFF8BFFB3),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 13),
                      child: Text(
                        'Simulated waveform',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Vital signs',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: MedicMikeColors.deepBlue,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 650 ? 3 : 2;
                  const spacing = 10.0;
                  final width =
                      (constraints.maxWidth - spacing * (columns - 1)) /
                      columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      _VitalTile(
                        width: width,
                        label: 'Heart rate',
                        value: vitals.heartRateBpm?.toString() ?? '—',
                        unit: 'bpm',
                        icon: Icons.favorite_rounded,
                      ),
                      _VitalTile(
                        width: width,
                        label: 'Blood pressure',
                        value: bloodPressure,
                        unit: 'mmHg',
                        icon: Icons.monitor_heart_rounded,
                      ),
                      _VitalTile(
                        width: width,
                        label: 'Respiratory rate',
                        value:
                            vitals.respiratoryRatePerMinute?.toString() ?? '—',
                        unit: '/min',
                        icon: Icons.air_rounded,
                      ),
                      _VitalTile(
                        width: width,
                        label: 'Oxygen saturation',
                        value: vitals.oxygenSaturationPercent == null
                            ? '—'
                            : vitals.oxygenSaturationPercent!.toStringAsFixed(
                                1,
                              ),
                        unit: '% SpO₂',
                        icon: Icons.water_drop_rounded,
                      ),
                      _VitalTile(
                        width: width,
                        label: 'Temperature',
                        value: vitals.temperatureCelsius == null
                            ? '—'
                            : vitals.temperatureCelsius!.toStringAsFixed(1),
                        unit: '°C',
                        icon: Icons.thermostat_rounded,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VitalTile extends StatelessWidget {
  const _VitalTile({
    required this.width,
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
  });

  final double width;
  final String label;
  final String value;
  final String unit;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 122),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MedicMikeColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: MedicMikeColors.blue, size: 22),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: MedicMikeColors.deepBlue,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: MedicMikeColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  unit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: MedicMikeColors.ink.withValues(alpha: 0.7),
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

