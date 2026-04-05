---
paths:
  - "Slides/**/*.tex"
  - "Quarto/**/*.qmd"
  - "Figures/**/*.tex"
  - "docs/**"
---

# Slide Workflow Rules (Consolidated)

## Beamer ↔ Quarto Sync

Every edit to a Beamer `.tex` MUST be synced to the corresponding Quarto `.qmd` (if it exists) in the same task. Do not wait to be asked.

Workflow: edit Beamer → edit Quarto → compile Beamer (3-pass xelatex) → render Quarto (`./scripts/sync_to_docs.sh LectureN`) → report done.

Skip sync when: Quarto file doesn't exist yet, change is LaTeX-only infrastructure, or explicitly told to skip.

## No Overlay Commands

Never use `\pause`, `\onslide`, `\only`, `\uncover`, or any overlay commands. Use multiple slides for progressive builds and color emphasis for attention.

## TikZ Visual Quality

- Labels must never overlap with curves, lines, dots, or other labels
- Solid dots/lines = observed; hollow circles/dashed = counterfactual
- Line weights: axes and data = `thick`; annotations = `thick` (not `very thick`); reference = `dashed, gray!40`
- Standard scale: `[scale=1.1]`; dot radius: `4pt`; min 0.2 units label clearance
- Beamer `.tex` is the authoritative TikZ source; copy verbatim to `extract_tikz.tex`

## Verification

**Quarto/HTML:** render via `sync_to_docs.sh`, verify images display, check for overflow, confirm environment parity.

**Beamer:** compile with xelatex, check for overfull hbox warnings.

**TikZ in HTML:** always convert PDF → SVG (`pdf2svg`), never use PNG for diagrams. Verify extract_tikz.tex matches current Beamer source.

**R output:** run script, verify output files exist with non-zero size, spot-check estimates.
