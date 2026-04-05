# Orchestrator Protocol

**After a plan is approved, the orchestrator takes over autonomously.**

## Default Loop (R scripts, simulations, research)

```
Plan approved → orchestrator activates
  │
  Step 1: IMPLEMENT — Execute plan steps
  Step 2: VERIFY — Run code, check outputs exist and are correct
  Step 3: SCORE — Quality gates (>= 80 to commit)
  │
  └── Pass? → Done. Fail? → Fix blocking issues, re-verify.
```

Verification: script runs without error, `set.seed` reproducibility, output files created at expected paths, tolerance checks pass.

## Full Multi-Agent Loop (slides, lectures, multi-format)

Use this when editing Beamer/Quarto slides with review agents:

```
Step 1: IMPLEMENT → Step 2: VERIFY (compile/render)
  → Step 3: REVIEW (run review agents by file type)
  → Step 4: FIX (critical → major → minor)
  → Step 5: RE-VERIFY → Step 6: SCORE
  └── Score >= threshold? YES → Done. NO → Loop (max 5 rounds).
```

## Limits

- Main loop: max 5 review-fix rounds
- Critic-fixer sub-loop: max 5 rounds
- Verification retries: max 2 attempts

## "Just Do It" Mode

When user says "just do it" / "handle it": skip final approval pause, auto-commit if score >= 80, still run full verify loop.
