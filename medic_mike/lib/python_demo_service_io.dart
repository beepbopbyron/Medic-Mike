import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'demo_alarm.dart';

Future<List<DemoAlarm>> runAppDemoCsv() async {
  if (Platform.isAndroid) {
    return _readAndroidDemoAssets();
  }
  final files = _findWorkspaceFiles('demo.csv');
  return _runPython(files, includeBelowThreshold: true);
}

Future<String?> appDemoCsvVersion() async {
  if (Platform.isAndroid) {
    final input = await rootBundle.loadString('assets/android_demo.csv');
    final percentiles = await rootBundle.loadString(
      'assets/android_percentile.csv',
    );
    return '${input.hashCode}:${percentiles.hashCode}';
  }
  if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
    throw UnsupportedError(
      'The Scene Assessment CSV reader is currently available on desktop only.',
    );
  }
  final files = _findWorkspaceFiles('demo.csv', requireCsv: false);
  if (!files.csv.existsSync()) return null;
  final stat = await files.csv.stat();
  final contents = await files.csv.readAsBytes();
  var checksum = 0x811c9dc5;
  for (final byte in contents) {
    checksum = ((checksum ^ byte) * 0x01000193) & 0xFFFFFFFF;
  }
  return '${stat.modified.microsecondsSinceEpoch}:${stat.size}:$checksum';
}

/// Android packages a copy of the demo inputs because it cannot execute the
/// workspace Python script or read files outside the installed application.
Future<List<DemoAlarm>> _readAndroidDemoAssets() async {
  final input = await rootBundle.loadString('assets/android_demo.csv');
  final percentileText = await rootBundle.loadString(
    'assets/android_percentile.csv',
  );
  final percentiles = _readAndroidPercentiles(percentileText);
  final rows = _readAndroidCsv(input, 'demo.csv');
  final columns = _androidColumns(rows.first, {
    'patient': {'patient', 'patientid', 'id'},
    'intervention': {'intervention', 'interventionname'},
    'score': {'predproba', 'score', 'probability', 'predictedprobability'},
  }, 'demo.csv');
  final seen = <String>{};
  final alarms = <DemoAlarm>[];

  for (var index = 1; index < rows.length; index++) {
    final row = rows[index];
    if (row.every((field) => field.trim().isEmpty)) continue;
    final line = index + 1;
    final patient = _androidCell(row, columns['patient']!, 'demo.csv', line);
    final intervention = _androidCell(
      row,
      columns['intervention']!,
      'demo.csv',
      line,
    );
    final rawScore = _androidCell(row, columns['score']!, 'demo.csv', line);
    if (patient.isEmpty || intervention.isEmpty || rawScore.isEmpty) {
      throw FormatException(
        'demo.csv row $line: patient, intervention, and score are required.',
      );
    }
    final score = double.tryParse(rawScore);
    if (score == null || !score.isFinite || score < 0 || score > 1) {
      throw FormatException(
        'demo.csv row $line: score must be a number between 0 and 1.',
      );
    }
    final identity =
        '${patient.toLowerCase()}\u0000${intervention.toLowerCase()}';
    if (!seen.add(identity)) {
      throw FormatException(
        'demo.csv row $line: duplicate patient/intervention pair.',
      );
    }
    final cutoff = percentiles[intervention.toLowerCase()];
    if (cutoff == null) {
      throw FormatException(
        'Intervention "$intervention" is missing from percentile.csv.',
      );
    }
    final acuity = score > cutoff[2]
        ? DemoAcuity.red
        : score > cutoff[1]
        ? DemoAcuity.yellow
        : score > cutoff[0]
        ? DemoAcuity.blue
        : DemoAcuity.none;
    alarms.add(
      DemoAlarm(
        patient: patient,
        intervention: intervention,
        score: score,
        acuity: acuity,
      ),
    );
  }

  if (alarms.isEmpty) {
    throw const FormatException('demo.csv has no patient/intervention rows.');
  }
  final acuityOrder = {
    DemoAcuity.red: 3,
    DemoAcuity.yellow: 2,
    DemoAcuity.blue: 1,
    DemoAcuity.none: 0,
  };
  alarms.sort((a, b) {
    final acuity = acuityOrder[b.acuity]!.compareTo(acuityOrder[a.acuity]!);
    if (acuity != 0) return acuity;
    final score = b.score.compareTo(a.score);
    if (score != 0) return score;
    final patient = a.patient.toLowerCase().compareTo(b.patient.toLowerCase());
    if (patient != 0) return patient;
    return a.intervention.toLowerCase().compareTo(b.intervention.toLowerCase());
  });
  return alarms;
}

Map<String, List<double>> _readAndroidPercentiles(String text) {
  final rows = _readAndroidCsv(text, 'percentile.csv');
  final columns = _androidColumns(rows.first, {
    'intervention': {'intervention', 'interventionname'},
    'p25': {'25'},
    'p50': {'50'},
    'p75': {'75'},
  }, 'percentile.csv');
  final result = <String, List<double>>{};
  for (var index = 1; index < rows.length; index++) {
    final row = rows[index];
    if (row.every((field) => field.trim().isEmpty)) continue;
    final line = index + 1;
    final intervention = _androidCell(
      row,
      columns['intervention']!,
      'percentile.csv',
      line,
    );
    if (intervention.isEmpty) continue;
    final values = ['p25', 'p50', 'p75'].map((key) {
      final raw = _androidCell(row, columns[key]!, 'percentile.csv', line);
      final value = double.tryParse(raw);
      if (value == null || !value.isFinite || value < 0 || value > 1) {
        throw FormatException(
          'percentile.csv row $line: cutoff values must be between 0 and 1.',
        );
      }
      return value;
    }).toList()..sort();
    final key = intervention.toLowerCase();
    final existing = result[key];
    if (existing != null && !_sameAndroidValues(existing, values)) {
      throw FormatException(
        'percentile.csv has inconsistent cutoffs for "$intervention".',
      );
    }
    result[key] = values;
  }
  if (result.isEmpty) {
    throw const FormatException(
      'percentile.csv has no intervention percentile rows.',
    );
  }
  return result;
}

bool _sameAndroidValues(List<double> a, List<double> b) =>
    a.length == b.length && a.indexed.every((item) => item.$2 == b[item.$1]);

Map<String, int> _androidColumns(
  List<String> headers,
  Map<String, Set<String>> required,
  String source,
) {
  final normalized = <String, int>{};
  for (var index = 0; index < headers.length; index++) {
    normalized[_normalizeAndroidHeader(headers[index])] = index;
  }
  return {
    for (final entry in required.entries)
      entry.key: normalized.entries
          .firstWhere(
            (header) => entry.value.contains(header.key),
            orElse: () => throw FormatException(
              '$source is missing a required column (${entry.value.join(', ')}).',
            ),
          )
          .value,
  };
}

String _normalizeAndroidHeader(String value) => value
    .replaceFirst('\uFEFF', '')
    .toLowerCase()
    .replaceAll(RegExp('[^a-z0-9]'), '');

String _androidCell(List<String> row, int column, String source, int line) {
  if (column >= row.length) {
    throw FormatException(
      '$source row $line has fewer fields than its header.',
    );
  }
  return row[column].trim();
}

List<List<String>> _readAndroidCsv(String text, String source) {
  final rows = <List<String>>[];
  var row = <String>[];
  var field = StringBuffer();
  var quoted = false;
  for (var index = 0; index < text.length; index++) {
    final character = text[index];
    if (quoted) {
      if (character == '"') {
        if (index + 1 < text.length && text[index + 1] == '"') {
          field.write('"');
          index++;
        } else {
          quoted = false;
        }
      } else {
        field.write(character);
      }
    } else if (character == '"' && field.isEmpty) {
      quoted = true;
    } else if (character == ',') {
      row.add(field.toString());
      field = StringBuffer();
    } else if (character == '\n' || character == '\r') {
      if (character == '\r' &&
          index + 1 < text.length &&
          text[index + 1] == '\n') {
        index++;
      }
      row.add(field.toString());
      field = StringBuffer();
      rows.add(row);
      row = <String>[];
    } else {
      field.write(character);
    }
  }
  if (quoted) {
    throw FormatException('$source contains an unclosed quoted field.');
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  if (rows.isEmpty || rows.first.every((header) => header.trim().isEmpty)) {
    throw FormatException('$source is empty or has no header row.');
  }
  return rows;
}

Future<List<DemoAlarm>> _runPython(
  _WorkspaceFiles files, {
  bool includeBelowThreshold = false,
}) async {
  if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
    // TODO: Mobile needs a bundled Python runtime or a service; this local
    // subprocess bridge is intended for desktop development for now.
    throw UnsupportedError(
      'The local Python demo currently runs on desktop only.',
    );
  }

  final pythonCommands = <_PythonCommand>[];
  final venvPython = File(
    '${files.workspace.path}${Platform.pathSeparator}cdss${Platform.pathSeparator}.venv${Platform.pathSeparator}'
    '${Platform.isWindows ? 'Scripts${Platform.pathSeparator}python.exe' : 'bin${Platform.pathSeparator}python'}',
  );
  if (venvPython.existsSync()) {
    pythonCommands.add(_PythonCommand(venvPython.path));
  }
  if (Platform.isWindows) {
    pythonCommands.add(const _PythonCommand('python'));
    pythonCommands.add(const _PythonCommand('py', prefixArguments: ['-3']));
  } else {
    pythonCommands.add(const _PythonCommand('python3'));
    pythonCommands.add(const _PythonCommand('python'));
  }

  ProcessException? lastProcessError;
  for (final command in pythonCommands) {
    try {
      final arguments = <String>[
        ...command.prefixArguments,
        files.script.path,
        '--csv',
        files.csv.path,
        if (includeBelowThreshold) '--include-below-threshold',
      ];
      final result = await Process.run(
        command.executable,
        arguments,
        environment: const {'PYTHONIOENCODING': 'utf-8'},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      if (result.exitCode != 0) {
        throw StateError(
          'Python decision model failed: ${result.stderr.toString().trim()}',
        );
      }
      final decoded = jsonDecode(result.stdout as String);
      if (decoded is! List) {
        throw const FormatException(
          'Python demo returned an unexpected response.',
        );
      }
      return decoded
          .map(
            (item) =>
                DemoAlarm.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false);
    } on ProcessException catch (error) {
      lastProcessError = error;
    }
  }

  throw StateError(
    'Could not start Python. Install Python 3 and make `python` available, or configure the project .venv. '
    '${lastProcessError ?? ''}',
  );
}

_WorkspaceFiles _findWorkspaceFiles(String csvName, {bool requireCsv = true}) {
  final roots = <Directory>[
    ..._ancestors(Directory.current.absolute),
    ..._ancestors(File(Platform.resolvedExecutable).parent.absolute),
  ];
  final seenRoots = <String>{};
  for (final workspace in roots) {
    if (!seenRoots.add(workspace.path.toLowerCase())) continue;
    final separator = Platform.pathSeparator;
    final cdssPath = '${workspace.path}${separator}cdss';
    final script = File('$cdssPath${separator}decisionModel.py');
    final csv = File('$cdssPath$separator$csvName');
    if (script.existsSync() && (!requireCsv || csv.existsSync())) {
      return _WorkspaceFiles(workspace: workspace, script: script, csv: csv);
    }
  }

  throw StateError(
    'Could not find cdss/decisionModel.py and cdss/demo.csv in the workspace. '
    'Run the app from the project workspace during development.',
  );
}

Iterable<Directory> _ancestors(Directory start) sync* {
  var current = start;
  while (true) {
    yield current;
    final parent = current.parent;
    if (parent.path == current.path) return;
    current = parent;
  }
}

class _WorkspaceFiles {
  const _WorkspaceFiles({
    required this.workspace,
    required this.script,
    required this.csv,
  });

  final Directory workspace;
  final File script;
  final File csv;
}

class _PythonCommand {
  const _PythonCommand(this.executable, {this.prefixArguments = const []});

  final String executable;
  final List<String> prefixArguments;
}
