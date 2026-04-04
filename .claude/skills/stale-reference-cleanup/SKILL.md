---
name: stale-reference-cleanup
description: |
  Clean up hardcoded figure/table/equation references from an old document structure
  (e.g., dissertation chapter numbering) when the paper is being restructured.
  Use when: R code or documentation has "Fig 3.X", "Table 3.X", "eq. 3.XX",
  "Chapter 3" references from an old numbering scheme that no longer applies.
author: Claude Code Academic Workflow
version: 1.0.0
---

# Stale Reference Cleanup — Old Numbering to Descriptive Labels

## Problem

When a paper evolves from one structure to another (e.g., dissertation chapter
to standalone paper), hardcoded numbered references ("Fig 3.4", "Table 3.2",
"eq. 3.16") become stale. They confuse readers of the code and console output,
and will be wrong once the new paper assigns its own numbering.

## Context / Trigger Conditions

- R code `cat()` output shows "Generating Fig 3.4..." but there is no Fig 3.4
  in the current paper
- Code comments reference "Chapter 3" or "eq. 3.XX" from a previous document
- Paper was restructured (sections renumbered, content moved between sections)
- User sees numbered references during `Rscript` execution and asks about them

## Solution: Three-Layer Approach

### Layer 1: Console output (`cat()` / `message()`) — Use descriptive labels

Replace numbered references with what the figure/table actually shows:

```r
# BEFORE (stale):
cat("  Generating Fig 3.4 (PDFs and temporal differences)...\n")

# AFTER (descriptive):
cat("  Generating DGP densities + CDF differences...\n")
```

**Rationale:** Console output is user-facing. Users shouldn't need to know old
numbering to understand what's running.

### Layer 2: Code comments — Descriptive label + old number for traceability

```r
# BEFORE (stale):
# Fig 3.6: Bias plots (9 EPS files, one per method x treatment intensity)

# AFTER (traceable):
# Bias plots (9 EPS files, one per method x treatment intensity; v4: Fig 3.6)
```

**Rationale:** Code comments serve developers. The `(v4: Fig 3.6)` suffix lets
you trace back to the original document when needed, but the descriptive label
is the primary identifier.

### Layer 3: File headers — Use paper-agnostic descriptions + document pointers

```r
# BEFORE (stale):
# Implements the variance formula from equations (3.16)-(3.20) in chapter 3

# AFTER (agnostic):
# Implements the variance formula from Corollary 1 (Theorem 3.1 in Exploration 001)
# See: explorations/001_inference_derivation/tex/inference_derivation_detailed.tex
```

**Rationale:** Header comments should point to the authoritative source, not a
numbered reference that will change.

## Systematic Execution

### Step 1: Find all references

```bash
# Search for old chapter/figure/table patterns
grep -rn "Fig 3\.\|Table 3\.\|eq\. 3\.\|Chapter 3\|chapter 3" scripts/R/ explorations/ --include="*.R"
```

### Step 2: Categorize

- **cat()/message() calls** — Layer 1 (descriptive only, remove number)
- **Section header comments** — Layer 2 (descriptive + old number)
- **File header / docstring** — Layer 3 (paper-agnostic + document pointer)

### Step 3: Apply edits

Work file by file. Use `replace_all: false` for unique strings, or targeted
line-by-line edits for repeated patterns.

### Step 4: Verify no stale output remains

```bash
# Verify no numbered references leak into console output
grep -rn 'cat(.*Fig 3\.\|cat(.*Table 3\.' scripts/R/ explorations/ --include="*.R"
# Should return: No matches found
```

## What NOT to Change

- **Output filenames** (e.g., `fig_3_9_coverage.pdf`) — these are functional
  identifiers, not display text. Rename only when the new paper assigns final
  figure numbers.
- **Frozen/archived files** — don't touch `paper/ARCHIVE_v4/` or similar.
- **RDS variable names** — internal data structures don't need renaming.

## Example

Full session produced these changes across 8 R files:

| Layer | Before | After |
|-------|--------|-------|
| cat() | `"Generating Fig 3.6 (bias plots)..."` | `"Generating bias plots..."` |
| Comment | `# Fig 3.6: Bias plots (9 EPS)` | `# Bias plots (9 EPS; v4: Fig 3.6)` |
| Header | `# equations (3.16)-(3.20) in chapter 3` | `# Corollary 1 (Theorem 3.1 in Exploration 001)` |
