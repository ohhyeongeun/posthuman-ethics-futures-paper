# Preprint Submission Checklist (`v0.1.0`)

**Manuscript:** *Posthuman Ethics and Speculative Governance: A Futures-Studies Analysis of Consciousness, Bioenhancement, AI Moral Status, and Cultural Heritage*  
**Author:** Hyeon-Geun Oh (`오현근`), Department of Land Management, College of Humanities and Social Sciences, Cheongju University  
**ORCID:** `https://orcid.org/0009-0007-6327-2520`  
**Target Date:** `2026-12-19`

## Content & Epistemic Hygiene
- [x] Strict epistemic boundary separating verified scholarship from speculative scenarios.
- [x] No validation of fictional "time-traveler," occult, "higher-dimensional controller," or literal prophecy claims.
- [x] Quantum interpretations treated without mysticism (Bell 1964, Everett 1957, Bohm 1952).
- [x] Explicit AI-assistance disclosure included in `paper/paper.tex`, `PAPER.md`, and `README.md`.

## Metadata & Licensing
- [x] Canonical author name, affiliation, and ORCID aligned across `paper/paper.tex`, `PAPER.md`, `README.md`, and `CITATION.cff`.
- [x] `CITATION.cff` uses single SPDX string `license: "CC-BY-4.0"`, `version: "0.1.0"`, `date-released: "2026-12-19"`.
- [x] Dual license (`CC-BY-4.0` paper/figures + `MIT` code) documented in `LICENSE` and `README.md`.

## Technical Build & Reproducibility
- [x] 23 verified citations in `paper/references.bib` (zero fabricated entries).
- [x] `paper/paper.tex` compiles cleanly with `pdflatex` + `bibtex` + `pdflatex` ×2 (0 errors, 0 undefined citations).
- [x] `simulations/verify_model.py` reproduces exact reported metrics deterministically.
- [x] `pytest -v simulations/verify_model.py` passes all 5 unit tests.

## Archival & Release Status
- [x] Published to GitHub (`ohhyeongeun/posthuman-ethics-futures-paper`, branch `main`).
- [ ] **Zenodo DOI release:** Intentionally deferred at `v0.1.0` per author instruction. Enable GitHub–Zenodo integration only after final peer feedback / pre-submission review.
- [ ] **arXiv / OSF / SocArXiv upload:** Prepare tarball containing `paper.tex`, `references.bib`, and compiled `paper.bbl` when ready to submit.
