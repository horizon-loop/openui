---
"@openuidev/lang-core": patch
---

A prop typed with a described action or named type (`action().describe("…")`, `Format.describe("…")`) prints its name in the prompt signature (`ActionExpression`, `@OpenUrl`, `Format`), as its JSON Schema already `$ref`s it. It printed the expanded union, `{type: "open_url", url: string} | …`.
