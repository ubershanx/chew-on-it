/// The reflection note: the one format every storage adapter writes.
/// Markdown with a front matter header, so it outlives the app.
/// Changing this shape is expensive: update the spec and the tests in the same PR.
library;

import 'dart:convert';

class SourceLink {
  const SourceLink({required this.title, required this.url});
  final String title;
  final String url;
}

class NoteSource {
  const NoteSource({required this.url, this.title});
  final String url;
  final String? title;
}

class CheckedClaim {
  const CheckedClaim({required this.text, required this.sources});
  final String text;
  final List<SourceLink> sources;
}

class ReflectionNote {
  const ReflectionNote({
    required this.title,
    required this.source,
    required this.capturedOn,
    required this.topics,
    required this.claims,
    required this.questions,
    required this.reflection,
  });

  final String title;
  final NoteSource source;

  /// ISO date, YYYY-MM-DD.
  final String capturedOn;
  final List<String> topics;
  final List<CheckedClaim> claims;
  final List<String> questions;

  /// The user's own words. Never generated.
  final String reflection;

  ReflectionNote copyWith({
    String? title,
    String? capturedOn,
    List<CheckedClaim>? claims,
    String? reflection,
  }) => ReflectionNote(
    title: title ?? this.title,
    source: source,
    capturedOn: capturedOn ?? this.capturedOn,
    topics: topics,
    claims: claims ?? this.claims,
    questions: questions,
    reflection: reflection ?? this.reflection,
  );
}

final _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

// JSON strings are valid YAML scalars, so this escapes quotes and newlines safely.
String _quote(String value) => jsonEncode(value);

String renderNote(ReflectionNote note) {
  if (note.reflection.trim().isEmpty) {
    throw ArgumentError.value(
      note.reflection,
      'reflection',
      "A note needs the user's reflection; got an empty reflection",
    );
  }
  if (!_isoDate.hasMatch(note.capturedOn)) {
    throw ArgumentError.value(
      note.capturedOn,
      'capturedOn',
      'Must be YYYY-MM-DD',
    );
  }

  final header = [
    '---',
    'title: ${_quote(note.title)}',
    'source: ${_quote(note.source.url)}',
    if (note.source.title case final title?) 'source_title: ${_quote(title)}',
    'date: ${note.capturedOn}',
    'topics: [${note.topics.map(_quote).join(', ')}]',
    '---',
  ];

  final claims = [
    for (final claim in note.claims) ...[
      '- ${claim.text}',
      if (claim.sources.isEmpty) '  - No sources found.',
      for (final s in claim.sources) '  - [${s.title}](${s.url})',
    ],
  ];

  final body = [
    '# ${note.title}',
    '',
    '## Claims checked',
    '',
    ...(claims.isEmpty ? ['None.'] : claims),
    '',
    '## Questions',
    '',
    ...(note.questions.isEmpty ? ['None.'] : note.questions.map((q) => '- $q')),
    '',
    '## My reflection',
    '',
    note.reflection,
    '',
  ];

  return [...header, '', ...body].join('\n');
}
