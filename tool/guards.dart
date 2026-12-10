/// Repo rules the analyzer can't check:
///
/// 1. Outside services only through adapters. A vendor package (AI, storage,
///    sources such as Readwise, news) may only be imported under
///    `lib/src/adapters/`, so a vendor can be swapped or added by writing one
///    adapter. Add each new vendor package to [vendorPackages].
/// 2. No skipped or solo tests. Don't skip a test to get green.
library;

import 'dart:io';

const vendorPackages = [
  'anthropic_sdk_dart',
  'openai_dart',
  'dart_openai',
  'google_generative_ai',
  'firebase_ai',
  'googleapis',
  'googleapis_auth',
  'google_sign_in',
  'notion_api',
  'notion_client',
  'readwise',
];

final _vendorImport = RegExp(
  "^\\s*(import|export)\\s+['\"]package:(${vendorPackages.join('|')})(_[a-z0-9_]*)?/",
  multiLine: true,
);
final _skippedTest = RegExp(r'(\bskip\s*:|@Skip\b|\bsolo\s*:|@Solo\b)');

void main() {
  final listed = Process.runSync('git', [
    'ls-files',
    '--cached',
    '--others',
    '--exclude-standard',
  ]);
  final dartFiles = (listed.stdout as String)
      .split('\n')
      .where((f) => f.endsWith('.dart') && File(f).existsSync());

  final problems = <String>[];
  for (final path in dartFiles) {
    final text = File(path).readAsStringSync();
    final inAdapters = path.contains('/lib/src/adapters/');
    if (!inAdapters) {
      for (final m in _vendorImport.allMatches(text)) {
        problems.add(
          '$path: imports package:${m[2]}. Vendor packages belong in '
          'lib/src/adapters/; depend on the adapter interface instead.',
        );
      }
    }
    final isTest = path.endsWith('_test.dart');
    if (isTest) {
      for (final m in _skippedTest.allMatches(text)) {
        problems.add(
          '$path: "${m[0]}" skips tests. Fix the test or the code instead.',
        );
      }
    }
  }

  if (problems.isNotEmpty) {
    stderr.writeln(problems.join('\n'));
    exitCode = 1;
  } else {
    stdout.writeln('Guards passed for ${dartFiles.length} Dart files.');
  }
}
