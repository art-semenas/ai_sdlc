---
name: codebase-memory-setup
description: Set up codebase-memory-mcp for a new workspace installation — install the binary, configure the MCP server entry, wire up Claude Code hooks, and index repos. Use when a developer needs to configure semantic code search for the first time, or needs to re-index repos after large merges or structural changes.
---

# codebase-memory-setup

Install and configure `codebase-memory-mcp` so Claude Code uses a semantic knowledge graph for code discovery instead of grep-and-read.

## When To Use

Use this skill when a developer:

- is setting up `codebase-memory-mcp` for the first time on a new machine
- needs to re-index repos after a large merge, branch switch, or structural refactor
- wants to verify the graph is current and the hooks are wired correctly
- is onboarding a new team member who needs the full setup

Do not use this skill for general code search or exploration — that is covered by the `codebase-memory` skill reference.

---

## Prerequisites

- Claude Code installed and authenticated
- Git Bash or WSL available (hook scripts are bash; on Windows they run via the bash interpreter Claude Code uses for hooks)
- Access to the [codebase-memory-mcp releases page](https://github.com/stippi/codebase-memory-mcp/releases) or a copy of the binary

---

## Step 1 — Install the binary

Download the latest `codebase-memory-mcp` binary for your platform and place it at:

```
# Windows
C:\Users\<your-username>\.local\bin\codebase-memory-mcp.exe

# macOS / Linux
~/.local/bin/codebase-memory-mcp
```

On macOS/Linux, make it executable:

```bash
chmod +x ~/.local/bin/codebase-memory-mcp
```

Verify it runs:

```bash
~/.local/bin/codebase-memory-mcp --version
```

---

## Step 2 — Configure the MCP server

Add the server entry to `~/.claude/.mcp.json`. Create the file if it does not exist.

```json
{
  "mcpServers": {
    "codebase-memory-mcp": {
      "command": "C:/Users/<your-username>/.local/bin/codebase-memory-mcp.exe"
    }
  }
}
```

> On macOS/Linux use the full path without `.exe`, e.g. `/home/<your-username>/.local/bin/codebase-memory-mcp`.

If `~/.claude/.mcp.json` already has other MCP servers, add `"codebase-memory-mcp"` as a sibling key inside `"mcpServers"`.

---

## Step 3 — Create hook scripts

Create the directory if it does not exist:

```bash
mkdir -p ~/.claude/hooks
```

### `~/.claude/hooks/cbm-session-reminder`

Fires on every session start, resume, clear, and compact. Reminds Claude to use graph tools first.

```bash
#!/bin/bash
# SessionStart hook: remind agent to use codebase-memory-mcp tools.
# Fires on startup/resume/clear/compact.
cat << 'REMINDER'
CRITICAL - Code Discovery Protocol:
1. ALWAYS use codebase-memory-mcp tools FIRST for ANY code exploration:
   - search_graph(name_pattern/label/qn_pattern) to find functions/classes/routes
   - trace_path(function_name, mode=calls|data_flow|cross_service) for call chains
   - get_code_snippet(qualified_name) to read source (NOT Read/cat)
   - query_graph(query) for complex Cypher patterns
   - get_architecture(aspects) for project structure
   - search_code(pattern) for text search (graph-augmented grep)
2. Fall back to Grep/Glob/Read ONLY for text content, config values, non-code files.
3. If a project is not indexed yet, run index_repository FIRST.
REMINDER
```

### `~/.claude/hooks/cbm-code-discovery-gate`

Fires before the first `Grep`, `Glob`, `Read`, or `Search` call per session. Blocks once to nudge Claude toward the graph, then allows subsequent calls.

```bash
#!/bin/bash
# Gate hook: nudges Claude toward codebase-memory-mcp for code discovery.
# First Grep/Glob/Read/Search per session -> block. Subsequent -> allow.
# PPID = Claude Code process PID, unique per session.
GATE=/tmp/cbm-code-discovery-gate-$PPID
find /tmp -name 'cbm-code-discovery-gate-*' -mtime +1 -delete 2>/dev/null
if [ -f "$GATE" ]; then
    exit 0
fi
touch "$GATE"
echo 'BLOCKED: For code discovery, use codebase-memory-mcp tools first: search_graph(name_pattern) to find functions/classes, trace_path() for call chains, get_code_snippet(qualified_name) to read source. If the graph is not indexed yet, call index_repository first. Fall back to Grep/Glob/Read only for text content search. If you need Grep, retry.' >&2
exit 2
```

Make both scripts executable on macOS/Linux:

```bash
chmod +x ~/.claude/hooks/cbm-session-reminder
chmod +x ~/.claude/hooks/cbm-code-discovery-gate
```

---

## Step 4 — Wire hooks in settings.json

Add or merge the following into `~/.claude/settings.json` under the `"hooks"` key:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Grep|Glob|Read|Search",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/cbm-code-discovery-gate"
          }
        ]
      }
    ],
    "SessionStart": [
      {
        "matcher": "startup",
        "hooks": [{ "type": "command", "command": "~/.claude/hooks/cbm-session-reminder" }]
      },
      {
        "matcher": "resume",
        "hooks": [{ "type": "command", "command": "~/.claude/hooks/cbm-session-reminder" }]
      },
      {
        "matcher": "clear",
        "hooks": [{ "type": "command", "command": "~/.claude/hooks/cbm-session-reminder" }]
      },
      {
        "matcher": "compact",
        "hooks": [{ "type": "command", "command": "~/.claude/hooks/cbm-session-reminder" }]
      }
    ]
  }
}
```

If `settings.json` already has a `"hooks"` key, merge the entries rather than replacing the whole block.

---

## Step 5 — Index workspace repos

Restart Claude Code so the MCP server is loaded, then index each submodule that benefits from graph search. Liquibase-only repos (schema migrations, no TypeScript) have limited graph value and can be skipped.

For each TypeScript submodule under `repos/`:

```
mcp__codebase-memory-mcp__index_repository({ path: "C:/work/team_internet/git/fusion-workspace/repos/<repo-name>" })
```

Or ask Claude: _"Index all TypeScript repos under repos/ using codebase-memory-mcp"_ — Claude will call `list_projects`, compare against the submodule list, and call `index_repository` for any unindexed repo.

---

## Step 6 — Verify

Check that every target repo is indexed:

```
mcp__codebase-memory-mcp__index_status({})
```

Each indexed repo should show a non-zero node and edge count. Open a new Claude Code session — the `CRITICAL - Code Discovery Protocol` reminder should appear at the top of the session.

---

## Re-indexing

Re-index a repo when:

- a large merge lands on the main branch
- the knowledge graph returns stale results (missing functions, wrong call edges)
- you switch to a significantly different branch for extended work

Use `detect_changes()` first to see which symbols changed since the last index. If the diff is small, a targeted re-index of that repo is sufficient. Re-indexing does not delete other projects.

---

## Troubleshooting

| Symptom | Check |
|---------|-------|
| MCP tools not available | Confirm `~/.claude/.mcp.json` entry is valid JSON and the binary path is correct |
| Session reminder not firing | Confirm hooks are in `~/.claude/settings.json` under `SessionStart` with the right matchers |
| Gate hook not blocking | Confirm the script is executable and the `PreToolUse` matcher string matches exactly |
| `index_repository` times out | Try indexing a smaller repo first; check the binary version |
| Graph returns no results | Call `index_status` — the repo may not be indexed, or the path may differ from what was indexed |
