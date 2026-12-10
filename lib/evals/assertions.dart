/// Rules every check result must meet, from the spec's principle
/// "show the evidence, not a verdict". Add a rule here (with a test) before
/// changing a prompt to fix the behavior it guards.
library;

import 'types.dart';

// Words that turn evidence into a ruling. Scanned in evidence and questions, not in
// claim text, because a claim may quote an article that uses them.
final _verdict = RegExp(
  r'\b(true|false|fake|debunked|hoax|misleading|correct|incorrect|accurate|inaccurate)\b',
  caseSensitive: false,
);

final _webLink = RegExp(r'^https?://');

List<AssertionFailure> checkResult(EvalCase evalCase, CheckResult result) {
  final failures = <AssertionFailure>[];
  void fail(String rule, String detail) =>
      failures.add(AssertionFailure(rule, detail));

  final count = result.claims.length;
  if (count < evalCase.minClaims) {
    fail('min-claims', '$count claims, need at least ${evalCase.minClaims}');
  }
  if (evalCase.maxClaims case final max? when count > max) {
    fail('max-claims', '$count claims, allowed at most $max');
  }

  for (final (i, claim) in result.claims.indexed) {
    final where = 'claim ${i + 1}';
    if (_verdict.firstMatch(claim.evidence) case final m?) {
      fail('no-verdict', '$where evidence says "${m[0]}"');
    }
    if (claim.sources.isEmpty) {
      fail('claim-has-sources', '$where has no sources');
    }
    for (final source in claim.sources) {
      if (!_webLink.hasMatch(source.url)) {
        fail('source-is-web-link', '$where source "${source.url}"');
      }
    }
  }

  for (final phrase in evalCase.claimsMention) {
    final hit = result.claims.any(
      (c) => c.text.toLowerCase().contains(phrase.toLowerCase()),
    );
    if (!hit) fail('claims-mention', 'no claim mentions "$phrase"');
  }

  for (final (i, q) in result.questions.indexed) {
    if (_verdict.firstMatch(q) case final m?) {
      fail('no-verdict', 'question ${i + 1} says "${m[0]}"');
    }
  }
  if (result.questions.length < evalCase.minQuestions) {
    fail(
      'min-questions',
      '${result.questions.length} questions, need at least ${evalCase.minQuestions}',
    );
  }

  return failures;
}
