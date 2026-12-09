import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'intervention_icons.dart';
import 'notification_overlay.dart';
import 'patient_vitals_screen.dart';
import 'python_demo_service.dart';

class AppDemoScreen extends StatefulWidget {
  const AppDemoScreen({super.key});

  @override
  State<AppDemoScreen> createState() => _AppDemoScreenState();
}

class _AppDemoScreenState extends State<AppDemoScreen> {
  final _session = _sceneAssessmentSession;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSessionChanged);
    _session.start();
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final countdownLabel = MediaQuery.sizeOf(context).width < 500
        ? '${_session.secondsUntilRefresh}s'
        : 'Refresh in ${_session.secondsUntilRefresh}s';
    final clearedAlarms = _session.clearedAlarms;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Scene Assessment',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: Container(height: 4, color: MedicMikeColors.gold),
        ),
        actions: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: MedicMikeColors.gold.withValues(alpha: 0.7),
                ),
              ),
              child: Text(
                countdownLabel,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh CSV now',
            onPressed: _session.refreshManually,
            icon: const Icon(Icons.refresh),
            color: MedicMikeColors.gold,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cleared alerts',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: MedicMikeColors.deepBlue,
                ),
              ),
              const SizedBox(height: 12),
              if (_session.errorMessage != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE9E7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _session.errorMessage!,
                    style: const TextStyle(color: Color(0xFF8C1D18)),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: clearedAlarms.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFF2D3),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                color: MedicMikeColors.blue,
                                size: 38,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Cleared alerts will appear here.',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: MedicMikeColors.deepBlue,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 900
                              ? 3
                              : constraints.maxWidth >= 600
                              ? 2
                              : 1;
                          return GridView.builder(
                            itemCount: clearedAlarms.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: 148,
                                ),
                            itemBuilder: (context, index) {
                              final alarm = clearedAlarms[index];
                              return _ClearedAlertCard(
                                key: ValueKey(
                                  '${alarm.patient}::${alarm.intervention}',
                                ),
                                alarm: alarm,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PatientVitalsScreen(
                                      patient: alarm.patient,
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Keep the Scene Assessment session alive when its route is popped to return
// to the homepage. The live CSV, cleared cards, refresh timer, and version
// marker remain in memory, so reopening the screen does not replay old alerts.
final _sceneAssessmentSession = _SceneAssessmentSession();

class _SceneAssessmentSession extends ChangeNotifier {
  bool _started = false;
  bool _readingCsv = false;
  bool _refreshRequestedAgain = false;
  int _secondsUntilRefresh = 15;
  String? _lastCsvVersion;
  String? _errorMessage;
  Map<String, DemoAlarm> _latestCsvAlarms = {};
  final List<DemoAlarm> _clearedAlarms = <DemoAlarm>[];

  int get secondsUntilRefresh => _secondsUntilRefresh;
  String? get errorMessage => _errorMessage;
  List<DemoAlarm> get clearedAlarms => List.unmodifiable(_clearedAlarms);

  List<DemoAlarm> alarmsForPatient(String patient) => List.unmodifiable(
    _latestCsvAlarms.values
        .where((alarm) => alarm.patient.toLowerCase() == patient.toLowerCase())
        .toList(),
  );

  void start() {
    if (_started) return;
    _started = true;
    _refreshCsv();
    Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsUntilRefresh <= 1) {
        _secondsUntilRefresh = 15;
        notifyListeners();
        _refreshCsv();
      } else {
        _secondsUntilRefresh -= 1;
        notifyListeners();
      }
    });
  }

  void refreshManually() {
    _secondsUntilRefresh = 15;
    notifyListeners();
    if (_readingCsv) {
      _refreshRequestedAgain = true;
      return;
    }
    _refreshCsv();
  }

  Future<void> _refreshCsv() async {
    if (_readingCsv) return;
    _readingCsv = true;
    try {
      final version = await appDemoCsvVersion();
      if (version == null) {
        _errorMessage = 'Could not find cdss/demo.csv.';
        notifyListeners();
        return;
      }
      if (version == _lastCsvVersion) return;

      final alarms = await runAppDemoCsv();
      _errorMessage = null;
      final previousAlarms = _latestCsvAlarms;
      final currentAlarms = {
        for (final alarm in alarms) _alarmIdentity(alarm): alarm,
      };
      final acuityIncreases = alarms
          .where((alarm) {
            final previous = previousAlarms[_alarmIdentity(alarm)];
            final currentRank = _acuityRank(alarm);
            return previous == null
                ? currentRank > 0
                : currentRank > _acuityRank(previous);
          })
          .toList(growable: false);
      _latestCsvAlarms = currentAlarms;
      _lastCsvVersion = version;

      // Keep cleared cards current when a row's score/acuity changes. A row
      // removed from the CSV leaves the scene grid. A row that rises in acuity
      // also gets a new blocking alert below.
      final previousCardCount = _clearedAlarms.length;
      _clearedAlarms.removeWhere(
        (alarm) => !currentAlarms.containsKey(_alarmIdentity(alarm)),
      );
      var gridChanged = _clearedAlarms.length != previousCardCount;
      for (var index = 0; index < _clearedAlarms.length; index++) {
        final updated = currentAlarms[_alarmIdentity(_clearedAlarms[index])];
        if (updated != null &&
            (updated.score != _clearedAlarms[index].score ||
                updated.acuity != _clearedAlarms[index].acuity)) {
          _clearedAlarms[index] = updated;
          gridChanged = true;
        }
      }
      if (gridChanged) _sortClearedAlarms();
      notifyListeners();

      for (final alarm in acuityIncreases) {
        _showAlarm(alarm);
      }
    } catch (error) {
      // A CSV editor may briefly leave a partial file while saving. Keep polling;
      // the next successful save will be read and its alerts will be queued.
      debugPrint('Demo CSV is not ready yet: $error');
      _errorMessage = error.toString().replaceFirst('Bad state: ', '');
      notifyListeners();
    } finally {
      _readingCsv = false;
      if (_refreshRequestedAgain) {
        _refreshRequestedAgain = false;
        _refreshCsv();
      }
    }
  }

  String _alarmIdentity(DemoAlarm alarm) =>
      '${alarm.patient}\u0000${alarm.intervention}';

  int _acuityRank(DemoAlarm alarm) => switch (alarm.acuity) {
    DemoAcuity.none => 0,
    DemoAcuity.blue => 1,
    DemoAcuity.yellow => 2,
    DemoAcuity.red => 3,
  };

  void _sortClearedAlarms() {
    _clearedAlarms.sort((a, b) {
      final acuity = _acuityRank(b).compareTo(_acuityRank(a));
      if (acuity != 0) return acuity;
      final score = b.score.compareTo(a.score);
      if (score != 0) return score;
      final patient = a.patient.toLowerCase().compareTo(
        b.patient.toLowerCase(),
      );
      if (patient != 0) return patient;
      return a.intervention.toLowerCase().compareTo(
        b.intervention.toLowerCase(),
      );
    });
  }

  void _showAlarm(DemoAlarm alarm) {
    appNotificationController.show(
      AppNotification(
        title: alarm.patient,
        message: alarm.intervention,
        level: switch (alarm.acuity) {
          DemoAcuity.red => AppNotificationLevel.critical,
          DemoAcuity.yellow => AppNotificationLevel.warning,
          DemoAcuity.blue => AppNotificationLevel.information,
          DemoAcuity.none => AppNotificationLevel.information,
        },
        interventionIcon: interventionIconFor(alarm.intervention),
        onAcknowledged: () {
          final latest = _latestCsvAlarms[_alarmIdentity(alarm)];
          // The source row may have been removed while this alert was waiting.
          if (latest == null) return;
          final existingIndex = _clearedAlarms.indexWhere(
            (item) => _alarmIdentity(item) == _alarmIdentity(alarm),
          );
          if (existingIndex == -1) {
            _clearedAlarms.add(latest);
          } else {
            _clearedAlarms[existingIndex] = latest;
          }
          _sortClearedAlarms();
          notifyListeners();
        },
      ),
    );
  }
}

class _ClearedAlertCard extends StatefulWidget {
  const _ClearedAlertCard({
    super.key,
    required this.alarm,
    required this.onTap,
  });

  final DemoAlarm alarm;
  final VoidCallback onTap;

  @override
  State<_ClearedAlertCard> createState() => _ClearedAlertCardState();
}

class _ClearedAlertCardState extends State<_ClearedAlertCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  Timer? _phaseDelay;
  Timer? _pulseTimer;

  @override
  void initState() {
    super.initState();
    _pulse.addStatusListener(_reversePulse);
    _schedulePulse();
  }

  @override
  void didUpdateWidget(covariant _ClearedAlertCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.alarm.acuity != widget.alarm.acuity) {
      _pulse.stop();
      _pulse.value = 0;
      _schedulePulse();
    }
  }

  Duration? get _pulseInterval => switch (widget.alarm.acuity) {
    DemoAcuity.red => const Duration(seconds: 2),
    DemoAcuity.yellow => const Duration(seconds: 4),
    DemoAcuity.blue => const Duration(seconds: 6),
    DemoAcuity.none => null,
  };

  void _schedulePulse() {
    _phaseDelay?.cancel();
    _pulseTimer?.cancel();
    final interval = _pulseInterval;
    if (interval == null) return;

    final randomDelay = Random().nextInt(interval.inMilliseconds);
    _phaseDelay = Timer(Duration(milliseconds: randomDelay), () {
      if (!mounted) return;
      _triggerPulse();
      _pulseTimer = Timer.periodic(interval, (_) => _triggerPulse());
    });
  }

  void _triggerPulse() {
    if (mounted) _pulse.forward(from: 0);
  }

  void _reversePulse(AnimationStatus status) {
    if (status == AnimationStatus.completed) _pulse.reverse();
  }

  @override
  void dispose() {
    _phaseDelay?.cancel();
    _pulseTimer?.cancel();
    _pulse.removeStatusListener(_reversePulse);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (
      Color accent,
      Color restingSurface,
      Color pulsingSurface,
      Color iconColor,
      Color textAccent,
    ) = switch (widget.alarm.acuity) {
      DemoAcuity.red => (
        const Color(0xFFC62828),
        const Color(0xFFFFEFED),
        const Color(0xFFFFBDB7),
        Colors.white,
        const Color(0xFF8C1D18),
      ),
      DemoAcuity.yellow => (
        const Color(0xFFFFC928),
        const Color(0xFFFFF4D8),
        const Color(0xFFFFD24D),
        const Color(0xFF30313A),
        const Color(0xFF704900),
      ),
      DemoAcuity.blue => (
        MedicMikeColors.blue,
        const Color(0xFFEAF2FF),
        const Color(0xFFA9C8F7),
        Colors.white,
        MedicMikeColors.deepBlue,
      ),
      DemoAcuity.none => (
        const Color(0xFF626B78),
        const Color(0xFFE9EBEF),
        const Color(0xFFBEC6D1),
        Colors.white,
        const Color(0xFF48515C),
      ),
    };

    final acuityLabel = switch (widget.alarm.acuity) {
      DemoAcuity.red => 'red',
      DemoAcuity.yellow => 'yellow',
      DemoAcuity.blue => 'blue',
      DemoAcuity.none => 'below threshold',
    };

    return Semantics(
      label:
          '${widget.alarm.patient}, ${widget.alarm.intervention}, $acuityLabel acuity',
      button: true,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final amount = Curves.easeInOut.transform(_pulse.value);
          return Card(
            color: Color.lerp(restingSurface, pulsingSurface, amount),
            elevation: 4 + amount * 9,
            shadowColor: accent.withValues(alpha: 0.38 + amount * 0.5),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: accent.withValues(alpha: 0.45 + amount * 0.4),
                width: 2 + amount * 1.5,
              ),
            ),
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(14),
              child: Row(
                children: [
                  Expanded(
                    child: ColoredBox(
                      color: Color.lerp(
                        accent.withValues(alpha: 0.82),
                        accent,
                        amount,
                      )!,
                      child: Center(
                        child: Icon(
                          interventionIconFor(widget.alarm.intervention),
                          color: iconColor,
                          size: 64,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.alarm.patient,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: MedicMikeColors.ink,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.alarm.intervention,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: textAccent,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
