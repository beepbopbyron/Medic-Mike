import 'demo_alarm.dart';

Future<List<DemoAlarm>> runAppDemoCsv() => Future.error(
  UnsupportedError(
    'The Scene Assessment CSV reader is currently available on desktop only.',
  ),
);

Future<String?> appDemoCsvVersion() => Future.error(
  UnsupportedError(
    'The Scene Assessment CSV reader is currently available on desktop only.',
  ),
);
