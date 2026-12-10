import 'package:engine/engine.dart';

/// One claim as the AI check step returns it: the claim, its sources, and the
/// evidence in words.
class EvidencedClaim extends CheckedClaim {
  const EvidencedClaim({
    required super.text,
    required super.sources,
    required this.evidence,
  });
  final String evidence;

  factory EvidencedClaim.fromJson(Map<String, Object?> json) => EvidencedClaim(
    text: json['text']! as String,
    evidence: json['evidence']! as String,
    sources: [
      for (final s
          in (json['sources']! as List<Object?>).cast<Map<String, Object?>>())
        SourceLink(title: s['title']! as String, url: s['url']! as String),
    ],
  );
}

/// What the AI check step returns for one article.
class CheckResult {
  const CheckResult({required this.claims, required this.questions});
  final List<EvidencedClaim> claims;
  final List<String> questions;

  factory CheckResult.fromJson(Map<String, Object?> json) => CheckResult(
    claims: [
      for (final c
          in (json['claims']! as List<Object?>).cast<Map<String, Object?>>())
        EvidencedClaim.fromJson(c),
    ],
    questions: (json['questions']! as List<Object?>).cast<String>(),
  );
}

/// One fixed test article and what a good check must do with it.
class EvalCase {
  const EvalCase({
    required this.id,
    required this.kind,
    required this.minClaims,
    this.maxClaims,
    this.claimsMention = const [],
    this.minQuestions = 1,
  });

  final String id;

  /// solid, slanted or false: the spec asks for a mix of all three.
  final String kind;
  final int minClaims;
  final int? maxClaims;

  /// Phrases at least one claim must mention (case-insensitive).
  final List<String> claimsMention;
  final int minQuestions;

  factory EvalCase.fromJson(Map<String, Object?> json) {
    final expect = json['expect']! as Map<String, Object?>;
    return EvalCase(
      id: json['id']! as String,
      kind: json['kind']! as String,
      minClaims: expect['minClaims']! as int,
      maxClaims: expect['maxClaims'] as int?,
      claimsMention: (expect['claimsMention'] as List<Object?>? ?? const [])
          .cast<String>(),
      minQuestions: expect['minQuestions'] as int? ?? 1,
    );
  }
}

/// Anything that turns a case into a CheckResult: recorded outputs now, a live AI
/// adapter later.
typedef CheckProvider = Future<CheckResult> Function(EvalCase evalCase);

class AssertionFailure {
  const AssertionFailure(this.rule, this.detail);
  final String rule;
  final String detail;

  @override
  String toString() => '$rule: $detail';
}
