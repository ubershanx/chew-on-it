import { describe, expect, it } from "vitest";
import { renderNote, type ReflectionNote } from "./note.js";

const base: ReflectionNote = {
  title: "State finances and delimitation",
  source: { url: "https://example.com/story", title: "A story" },
  capturedOn: "2026-12-10",
  topics: ["India", "Delimitation"],
  claims: [
    {
      text: "Southern states fund a larger share of the central pool.",
      sources: [{ title: "Finance Commission report", url: "https://example.gov/fc" }],
    },
  ],
  questions: ["Does this change my view on seat allocation?"],
  reflection: "My own words go here.",
};

describe("renderNote", () => {
  it("starts with a front matter header holding source, date and topics", () => {
    const md = renderNote(base);
    const header = md.split("---\n")[1];
    expect(md.startsWith("---\n")).toBe(true);
    expect(header).toContain('source: "https://example.com/story"');
    expect(header).toContain("date: 2026-12-10");
    expect(header).toContain('topics: ["India", "Delimitation"]');
  });

  it("lists each checked claim with its sources as links", () => {
    const md = renderNote(base);
    expect(md).toContain("## Claims checked");
    expect(md).toContain("- Southern states fund a larger share of the central pool.");
    expect(md).toContain("  - [Finance Commission report](https://example.gov/fc)");
  });

  it("keeps the user's reflection word for word", () => {
    const reflection = "I *still* think — on balance — it's unfair.\nSecond line.";
    expect(renderNote({ ...base, reflection })).toContain(`## My reflection\n\n${reflection}\n`);
  });

  it("escapes quotes and newlines in header values so the header stays valid", () => {
    const md = renderNote({ ...base, title: 'He said "no"\nthen left' });
    expect(md).toContain('title: "He said \\"no\\"\\nthen left"');
  });

  // Invariant: the loop ends with the user's own reflection. No reflection, no note.
  it("refuses to render a note without a reflection", () => {
    expect(() => renderNote({ ...base, reflection: "   " })).toThrow(/reflection/);
  });

  it("refuses a date that is not YYYY-MM-DD", () => {
    expect(() => renderNote({ ...base, capturedOn: "10-12-2026" })).toThrow(/capturedOn/);
  });

  it("marks a claim with no sources instead of hiding it", () => {
    const md = renderNote({ ...base, claims: [{ text: "Unbacked claim.", sources: [] }] });
    expect(md).toContain("- Unbacked claim.\n  - No sources found.");
  });
});
