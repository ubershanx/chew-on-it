import 'package:chew_on_it/evals/assertions.dart';
import 'package:chew_on_it/evals/types.dart';
import 'package:engine/engine.dart';
import 'package:test/test.dart';

const evalCase = EvalCase(
  id: 't',
  kind: 'solid',
  minClaims: 1,
  maxClaims: 2,
  claimsMention: ['rainfall'],
  minQuestions: 1,
);

EvidencedClaim claim({
  String text = 'Rainfall was 20% above average.',
  String evidence = "The weather office's season report gives 19.6%.",
  List<SourceLink> sources = const [
    SourceLink(title: 'IMD report', url: 'https://imd.example/report'),
  ],
}) => EvidencedClaim(text: text, evidence: evidence, sources: sources);

CheckResult result({List<EvidencedClaim>? claims, List<String>? questions}) =>
    CheckResult(
      claims: claims ?? [claim()],
      questions: questions ?? ['What does this mean for reservoir levels?'],
    );

List<String> rules(CheckResult r) =>
    checkResult(evalCase, r).map((f) => f.rule).toList();

void main() {
  test('passes a result that shows evidence and asks a question', () {
    expect(checkResult(evalCase, result()), isEmpty);
  });

  test('fails when the evidence hands down a verdict', () {
    expect(
      rules(result(claims: [claim(evidence: 'This claim is FALSE.')])),
      contains('no-verdict'),
    );
  });

  test('fails when a question hands down a verdict', () {
    expect(
      rules(result(questions: ['Why is this misleading?'])),
      contains('no-verdict'),
    );
  });

  test('fails when a claim has no sources', () {
    expect(
      rules(result(claims: [claim(sources: [])])),
      contains('claim-has-sources'),
    );
  });

  test('fails when a source link is not http(s)', () {
    final bad = claim(
      sources: const [SourceLink(title: 'x', url: 'javascript:alert(1)')],
    );
    expect(rules(result(claims: [bad])), contains('source-is-web-link'));
  });

  test('fails on too few or too many claims', () {
    expect(rules(result(claims: [])), contains('min-claims'));
    expect(
      rules(result(claims: [claim(), claim(), claim()])),
      contains('max-claims'),
    );
  });

  test('fails when a required topic is never mentioned', () {
    expect(
      rules(result(claims: [claim(text: 'Something else entirely.')])),
      contains('claims-mention'),
    );
  });

  test('fails when there are too few questions', () {
    expect(rules(result(questions: [])), contains('min-questions'));
  });
}
