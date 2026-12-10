/// Eval runner: runs every case in evals/cases through a check provider and
/// applies the rules in lib/evals/assertions.dart.
///
///   dart run tool/eval.dart                     recorded outputs (offline)
///   dart run tool/eval.dart --case solid-monsoon
///
/// A missing output is a failure, never a skip: an eval that can't run must not pass.
/// A live AI provider plugs in as another CheckProvider through an AI adapter.
library;

import 'dart:convert';
import 'dart:io';

import 'package:chew_on_it/evals/assertions.dart';
import 'package:chew_on_it/evals/types.dart';

Map<String, Object?> _readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

Future<CheckResult> recordedProvider(EvalCase c) async =>
    CheckResult.fromJson(_readJson('evals/recorded/${c.id}.json'));

final providers = <String, CheckProvider>{'recorded': recordedProvider};

Future<void> main(List<String> args) async {
  String option(String name, String? fallback) {
    final i = args.indexOf('--$name');
    return i >= 0 && i + 1 < args.length ? args[i + 1] : (fallback ?? '');
  }

  final providerName = option('provider', 'recorded');
  final only = option('case', null);
  final provider = providers[providerName];
  if (provider == null) {
    stderr.writeln(
      'Unknown provider "$providerName". Known: ${providers.keys.join(', ')}',
    );
    exitCode = 2;
    return;
  }

  final files =
      Directory('evals/cases')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  final cases = [for (final f in files) EvalCase.fromJson(_readJson(f.path))]
      .where((c) => only.isEmpty || c.id == only)
      .toList();
  if (cases.isEmpty) {
    stderr.writeln('No eval cases found. An empty eval run is a failure.');
    exitCode = 1;
    return;
  }

  final results = <Map<String, Object?>>[];
  var failed = 0;
  for (final c in cases) {
    List<AssertionFailure> failures;
    try {
      failures = checkResult(c, await provider(c));
    } on Exception catch (e) {
      failures = [AssertionFailure('provider-error', '$e')];
    } on TypeError catch (e) {
      failures = [AssertionFailure('provider-error', 'bad output shape: $e')];
    }
    if (failures.isNotEmpty) failed++;
    stdout.writeln(
      '${failures.isEmpty ? 'PASS' : 'FAIL'}  ${c.kind.padRight(7)} ${c.id}',
    );
    for (final f in failures) {
      stdout.writeln('        $f');
    }
    results.add({
      'id': c.id,
      'kind': c.kind,
      'failures': failures.map((f) => '$f').toList(),
    });
  }

  stdout.writeln(
    '\n${cases.length - failed}/${cases.length} eval cases passed (provider: $providerName)',
  );
  Directory('evals/results').createSync(recursive: true);
  File('evals/results/latest.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert({
      'provider': providerName,
      'at': DateTime.now().toUtc().toIso8601String(),
      'results': results,
    }),
  );
  exitCode = failed == 0 ? 0 : 1;
}
