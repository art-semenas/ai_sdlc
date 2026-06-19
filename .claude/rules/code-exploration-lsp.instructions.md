# LSP Code Intelligence

After `codebase-memory-mcp` or `Grep`/`Glob` has narrowed a location to a specific file and line, use the `LSP` tool for type-level intelligence rather than reading wider file ranges.

## When to reach for LSP

| Goal | LSP operation |
|---|---|
| Confirm the type or signature at a position | `hover` |
| Jump to where a symbol is defined | `goToDefinition` |
| Find all call sites / usages | `findReferences` |
| List all implementations of an interface | `goToImplementation` |
| See what calls a function | `incomingCalls` |
| See what a function calls | `outgoingCalls` |
| List all symbols exported by a file | `documentSymbol` |

## Required workflow

1. Use `codebase-memory-mcp` search or `Grep` to identify the file path and approximate line.
2. Use `Read` only to confirm the exact line and character offset of the symbol.
3. Call `LSP` with the precise `filePath`, `line`, and `character`.

Do not read large file ranges to infer types or references when an LSP call can answer the question directly.

## Notes

- `LSP` requires a running TypeScript language server. All repos in this workspace have `tsconfig.json` so TypeScript works out of the box.
- Line and character are **1-based** (same as editor line numbers).
- `ToolSearch` with `query: "select:LSP"` must be called once per session to load the schema before the first LSP call.
