/// Two gates, so agent loops stay fast:
///
///   dart run tool/verify.dart fast   after every edit: format, analyze, guards,
///                                    tests of packages with changed files. Budget: 10 s.
///   dart run tool/verify.dart full   once, in adversarial review, before saying a
///                                    change is done: secrets, all tests, evals.
///
/// Each gate runs every step even after a failure, so one run shows everything
/// that is broken, then prints a summary to paste into the PR. Exits 1 on any failure.
library;

import 'dart:io';

/// Dart packages in this repo, by folder. Add the Flutter app here when it exists.
const packages = ['.', 'packages/engine'];

/// Changing any of these can affect every test.
const globalFiles = ['pubspec.yaml', 'pubspec.lock', 'analysis_options.yaml'];

const fastBudgetSeconds = 10;

typedef Step = ({
  String name,
  String executable,
  List<String> args,
  String dir,
});

Step step(String name, List<String> command, {String dir = '.'}) =>
    (name: name, executable: command.first, args: command.sublist(1), dir: dir);

List<Step> testSteps(Iterable<String> dirs) => [
  for (final d in dirs)
    step('test ${d == '.' ? 'root' : d.split('/').last}', [
      'dart',
      'test',
    ], dir: d),
];

/// Packages with uncommitted or untracked changes. A change to a shared config
/// file counts as a change to every package.
Set<String> changedPackages() {
  final out = StringBuffer()
    ..write(Process.runSync('git', ['diff', '--name-only', 'HEAD']).stdout)
    ..write(
      Process.runSync('git', [
        'ls-files',
        '--others',
        '--exclude-standard',
      ]).stdout,
    );
  final files = out.toString().split('\n').where((f) => f.isNotEmpty).toList();
  final changed = <String>{};
  for (final f in files) {
    if (globalFiles.any((g) => f.endsWith(g))) return packages.toSet();
    if (!f.endsWith('.dart') && !f.startsWith('evals/')) continue;
    final owner =
        packages.where((p) => p != '.' && f.startsWith('$p/')).firstOrNull ??
        '.';
    changed.add(owner);
  }
  return changed;
}

List<Step> gate(String tier) {
  final shared = [
    step('format', [
      'dart',
      'format',
      '--output=none',
      '--set-exit-if-changed',
      '.',
    ]),
    step('analyze', ['dart', 'analyze', '--fatal-infos']),
    step('guards', ['dart', 'run', 'tool/guards.dart']),
  ];
  return switch (tier) {
    'fast' => [...shared, ...testSteps(changedPackages())],
    'full' => [
      step('secrets', ['dart', 'run', 'tool/scan_secrets.dart']),
      ...shared,
      ...testSteps(packages),
      step('eval', ['dart', 'run', 'tool/eval.dart']),
      // Add the Flutter app's production build here once the app exists,
      // e.g. step('build', ['flutter', 'build', 'apk', '--debug'], dir: 'app').
    ],
    _ => throw ArgumentError.value(tier, 'tier', 'Use fast or full'),
  };
}

Future<void> main(List<String> args) async {
  final tier = args.firstOrNull;
  if (tier != 'fast' && tier != 'full') {
    stderr.writeln('Usage: dart run tool/verify.dart fast|full');
    exitCode = 2;
    return;
  }

  final steps = gate(tier!);
  if (tier == 'fast' && !steps.any((s) => s.name.startsWith('test'))) {
    stdout.writeln('No changed Dart files, so no tests to run.');
  }

  final total = Stopwatch()..start();
  final results = <({Step step, bool ok, double seconds})>[];
  for (final s in steps) {
    stdout.writeln(
      '\n━━ ${s.name}: ${s.executable} ${s.args.join(' ')}'
      '${s.dir == '.' ? '' : '  (in ${s.dir})'}',
    );
    final watch = Stopwatch()..start();
    final process = await Process.start(
      s.executable,
      s.args,
      workingDirectory: s.dir,
      mode: ProcessStartMode.inheritStdio,
      runInShell: Platform.isWindows,
    );
    final code = await process.exitCode;
    results.add((
      step: s,
      ok: code == 0,
      seconds: watch.elapsedMilliseconds / 1000,
    ));
  }
  final seconds = total.elapsedMilliseconds / 1000;

  stdout.writeln('\n━━ verify $tier summary');
  for (final r in results) {
    stdout.writeln(
      '${r.ok ? 'PASS' : 'FAIL'}  ${r.step.name.padRight(14)} '
      '${r.seconds.toStringAsFixed(1).padLeft(5)}s',
    );
  }
  final failed = results.where((r) => !r.ok).length;
  stdout.writeln(
    failed == 0
        ? '\nAll ${results.length} checks passed in ${seconds.toStringAsFixed(1)}s.'
        : '\n$failed check(s) failed.',
  );
  if (tier == 'fast' && seconds > fastBudgetSeconds) {
    // A warning, not a failure: a slow machine shouldn't break the loop. Fix the cause.
    stderr.writeln(
      'WARNING: verify fast took ${seconds.toStringAsFixed(1)}s, over the '
      '${fastBudgetSeconds}s budget. Move the slow step to the full gate or narrow it.',
    );
  }
  exitCode = failed == 0 ? 0 : 1;
}
