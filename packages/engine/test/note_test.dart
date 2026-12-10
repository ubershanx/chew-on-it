import 'package:engine/engine.dart';
import 'package:test/test.dart';

final base = ReflectionNote(
  title: 'State finances and delimitation',
  source: const NoteSource(url: 'https://example.com/story', title: 'A story'),
  capturedOn: '2026-12-10',
  topics: const ['India', 'Delimitation'],
  claims: const [
    CheckedClaim(
      text: 'Southern states fund a larger share of the central pool.',
      sources: [
        SourceLink(
          title: 'Finance Commission report',
          url: 'https://example.gov/fc',
        ),
      ],
    ),
  ],
  questions: const ['Does this change my view on seat allocation?'],
  reflection: 'My own words go here.',
);

void main() {
  group('renderNote', () {
    test(
      'starts with a front matter header holding source, date and topics',
      () {
        final md = renderNote(base);
        final header = md.split('---\n')[1];
        expect(md, startsWith('---\n'));
        expect(header, contains('source: "https://example.com/story"'));
        expect(header, contains('date: 2026-12-10'));
        expect(header, contains('topics: ["India", "Delimitation"]'));
      },
    );

    test('lists each checked claim with its sources as links', () {
      final md = renderNote(base);
      expect(md, contains('## Claims checked'));
      expect(
        md,
        contains('- Southern states fund a larger share of the central pool.'),
      );
      expect(
        md,
        contains('  - [Finance Commission report](https://example.gov/fc)'),
      );
    });

    test("keeps the user's reflection word for word", () {
      const reflection =
          "I *still* think — on balance — it's unfair.\nSecond line.";
      expect(
        renderNote(base.copyWith(reflection: reflection)),
        contains('## My reflection\n\n$reflection\n'),
      );
    });

    test(
      'escapes quotes and newlines in header values so the header stays valid',
      () {
        final md = renderNote(base.copyWith(title: 'He said "no"\nthen left'));
        expect(md, contains(r'title: "He said \"no\"\nthen left"'));
      },
    );

    // Invariant: the loop ends with the user's own reflection. No reflection, no note.
    test('refuses to render a note without a reflection', () {
      expect(
        () => renderNote(base.copyWith(reflection: '   ')),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('reflection'),
          ),
        ),
      );
    });

    test('refuses a date that is not YYYY-MM-DD', () {
      expect(
        () => renderNote(base.copyWith(capturedOn: '10-12-2026')),
        throwsA(
          isA<ArgumentError>().having((e) => e.name, 'name', 'capturedOn'),
        ),
      );
    });

    test('marks a claim with no sources instead of hiding it', () {
      final md = renderNote(
        base.copyWith(
          claims: const [CheckedClaim(text: 'Unbacked claim.', sources: [])],
        ),
      );
      expect(md, contains('- Unbacked claim.\n  - No sources found.'));
    });
  });
}
