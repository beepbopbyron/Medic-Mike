import 'demo_alarm.dart';
import 'python_demo_service_stub.dart'
    if (dart.library.io) 'python_demo_service_io.dart'
    as platform;

export 'demo_alarm.dart';

/// Reads the editable `cdss/demo.csv` file through the shared Python logic.
Future<List<DemoAlarm>> runAppDemoCsv() => platform.runAppDemoCsv();

/// Returns a value that changes when the desktop demo CSV changes, or null if absent.
Future<String?> appDemoCsvVersion() => platform.appDemoCsvVersion();
