/// Fails if a tracked or new file looks like it holds an API key.
/// Invariant: AI keys live in the phone's secure storage, never in this repo.
library;

import 'dart:io';

final patterns = <String, RegExp>{
  'Anthropic key': RegExp(r'sk-ant-[A-Za-z0-9_-]{20,}'),
  'OpenAI key': RegExp(r'sk-(proj-)?[A-Za-z0-9]{32,}'),
  'Google API key': RegExp(r'AIza[0-9A-Za-z_-]{35}'),
  'Notion token': RegExp(r'(secret_|ntn_)[A-Za-z0-9]{40,}'),
  'GitHub token': RegExp(r'gh[pousr]_[A-Za-z0-9]{36,}'),
  'Private key': RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY-----'),
};

void main() {
  final listed = Process.runSync('git', [
    'ls-files',
    '--cached',
    '--others',
    '--exclude-standard',
  ]);
  final files = (listed.stdout as String)
      .split('\n')
      .where((f) => f.isNotEmpty && !f.endsWith('pubspec.lock'));

  final hits = <String>[];
  for (final path in files) {
    final file = File(path);
    // A file listed by git but deleted from the work tree has nothing to scan.
    if (!file.existsSync()) continue;
    final String text;
    try {
      text = file.readAsStringSync();
    } on FileSystemException {
      continue; // Binary file: not valid UTF-8, so not a text secret.
    }
    for (final MapEntry(key: name, value: pattern) in patterns.entries) {
      if (pattern.hasMatch(text)) hits.add('$path: looks like a $name');
    }
  }

  if (hits.isNotEmpty) {
    stderr.writeln(
      'Possible secrets found:\n${hits.map((h) => '  $h').join('\n')}',
    );
    exitCode = 1;
  } else {
    stdout.writeln('No secrets found in ${files.length} files.');
  }
}
