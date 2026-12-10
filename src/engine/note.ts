/**
 * The reflection note: the one format every storage adapter writes.
 * Markdown with a front matter header, so it outlives the app.
 * Changing this shape is expensive: update the spec and the tests in the same PR.
 */

export interface SourceLink {
  title: string;
  url: string;
}

export interface CheckedClaim {
  text: string;
  sources: SourceLink[];
}

export interface ReflectionNote {
  title: string;
  source: { url: string; title?: string };
  /** ISO date, YYYY-MM-DD. */
  capturedOn: string;
  topics: string[];
  claims: CheckedClaim[];
  questions: string[];
  /** The user's own words. Never generated. */
  reflection: string;
}

const ISO_DATE = /^\d{4}-\d{2}-\d{2}$/;

// JSON strings are valid YAML scalars, so this escapes quotes and newlines safely.
const quote = (value: string): string => JSON.stringify(value);

export function renderNote(note: ReflectionNote): string {
  if (note.reflection.trim() === "") {
    throw new Error("A note needs the user's reflection; got an empty reflection.");
  }
  if (!ISO_DATE.test(note.capturedOn)) {
    throw new Error(`capturedOn must be YYYY-MM-DD; got ${quote(note.capturedOn)}.`);
  }

  const header = [
    "---",
    `title: ${quote(note.title)}`,
    `source: ${quote(note.source.url)}`,
    ...(note.source.title === undefined ? [] : [`source_title: ${quote(note.source.title)}`]),
    `date: ${note.capturedOn}`,
    `topics: [${note.topics.map(quote).join(", ")}]`,
    "---",
  ];

  const claims = note.claims.flatMap((claim) => [
    `- ${claim.text}`,
    ...(claim.sources.length === 0
      ? ["  - No sources found."]
      : claim.sources.map((s) => `  - [${s.title}](${s.url})`)),
  ]);

  const body = [
    `# ${note.title}`,
    "",
    "## Claims checked",
    "",
    ...(claims.length === 0 ? ["None."] : claims),
    "",
    "## Questions",
    "",
    ...(note.questions.length === 0 ? ["None."] : note.questions.map((q) => `- ${q}`)),
    "",
    "## My reflection",
    "",
    note.reflection,
    "",
  ];

  return [...header, "", ...body].join("\n");
}
