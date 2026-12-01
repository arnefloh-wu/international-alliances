---
name: paper-drafter
description: >
  Use this skill to plan and draft one section of the JIBS manuscript of the
  IJV staffing study (abstract, introduction, theory and hypotheses, study 1,
  method, results, discussion) from the project's approved materials, in
  Arne's voice as defined by the academic-writing skill. Triggers: "draft my
  introduction", "write the method section", "write the results", "write the
  discussion", "draft the abstract", "help me write the paper", or any
  request to produce manuscript text from research materials. It is the
  section guide of the academic-writer agent; the stage run with verification
  and review is `/write-section <section>`.
---

# Academic Paper Drafting

Customized on 2026-12-01 from the seminar template `4A-paper-drafter.md`
for the IJV staffing study (Floh, Mohr, Thanyi; target JIBS).

## What This Skill Does

Tells the writer, for each section of this paper, what the section has to
do, which approved files it may draw on, which gate must be approved first,
where its numbers come from, and which decisions belong to the PI. The prose
itself follows the `academic-writing` skill. Output is one complete section
in `manuscript/sections/<nn>-<section>.qmd`, polished enough for co-author
review.

The template builds a voice profile from writing samples, writes from a
generic research brief and literature review, and gives standard section
skeletons for experiments. Three things differ here:

- **The voice exists.** The `academic-writing` skill was built from two of
  Arne's own papers and two exemplars; its sections 1 and 2 (voice, measured
  style targets) are the voice profile. Step 0 of the template (build
  `voice-profile.md`) is replaced by loading that skill.
- **The sources are the project's gated files**, not a single literature
  review: the synthesis of stage 2, the pre-analysis plan of gate 5, the panel
  of gate 6, the results of gate 7. A section whose sources are not approved
  is not drafted.
- **The design is an archival panel**, not an experiment: no participants,
  manipulation checks or scale reliabilities. The method and results
  skeletons are rewritten for it.

Place in the workflow (`docs/workflow.md`): stage 8. The `academic-writer`
agent uses this skill inside `/write-section`, which also runs the
reference-manager and the internal-reviewer and writes
`reviews/gate-8-<section>.md`. The skill never approves a gate, never changes
a hypothesis or a verdict, and never edits files outside `manuscript/`.

---

## Customize This Skill (completed)

The **core** block is identical in all ten skills and was copied unchanged
from `.claude/skills/research-ideation/SKILL.md`. The **skill-specific**
block and the **extensions** apply only here.

```yaml
# ---------- CORE — identical in all ten skills ----------
field:                 international business
subfield:              international joint ventures: staffing, control and organizational design
target_venue:          Journal of International Business Studies
citation_style:        APA 7 in text; JIBS reference list (manuscript/csl/journal-of-international-business-studies.csl)
software:              R
replication_standard:  code-only package: scripts in code/R/ reproduce every table and figure from the licensed exports; Orbis, Revelio and BoardEx data are not shareable; pre-analysis plan fixed at gate 5

# ---------- SKILL-SPECIFIC — paper-drafter ----------
section_convention:    headed sections, unnumbered (manuscript/_quarto.yml: number-sections false); one Quarto file per section, assembled by manuscript/manuscript.qmd
hedging:               conventional and calibrated to the design (academic-writing skill, section 4; CLAUDE.md rule 4): associational for H1 to H3, no causal wording for H4 and C1 unless the plan's conditions hold, one hedge per claim
multi_study:           open: the qualitative study (stage 3) is set aside since 2026-11-23 and the mixed-method scope is to be revisited at stage 8 (docs/decisions.md, 2026-11-24); until the PI decides, the paper is drafted as a single archival study and Study 1 is not drafted
blind_review:          true: JIBS reviews anonymized (docs/jibs-guidelines-notes.md, "verify"); no author names, affiliations, acknowledgments, grant numbers or self-identifying citations in the review version
voice_sample_type:     Arne's own prior writing, already encoded in the academic-writing skill (two of his papers plus two exemplars)
voice_sample_path:     skill academic-writing:academic-writing (sections 1, 2 and 8 serve as the voice profile and the final checklist)

# ---------- EXTENSIONS (three-edit pattern, see the last section) ----------
evidence_gate:         a section is drafted only when the gates of its sources are approved (table in Step 1); results and discussion wait for gate 7, which is PENDING on 2026-12-01
outline_source:        literature/synthesis/theory-outline.md (revised 2026-11-25) and the gate 5 plan are the current plan of the paper; manuscript/outline.md (2026-10) still describes the cross-partner integration idea and is revised, with the PI's approval, before the first section is drafted
numbers_source:        every number in prose comes from a named file (results: manuscript/results-facts.md from /results-reporter and tab-s7-*; sample and measures: the gate 6 file, sample-construction logs, data/data-log.md); a number without a source becomes [DATA: what is needed]
word_budget:           about 10,000 to 12,000 words including references and tables (manuscript/outline.md; JIBS limit to verify); per-section budgets in Step 1, checked after each draft
```

Notes on four values:

- `multi_study` is the largest open structural decision. It changes the
  introduction (one or two studies), the theory section (whether the
  interviews ground the construct), and the method. Ask the PI before the
  introduction or theory section is drafted; record the answer in
  `docs/decisions.md`.
- `voice_sample_path`: the `academic-writer` agent file names the skill as
  `anthropic-skills:academic-writing`; the skill loads in this environment as
  `academic-writing:academic-writing`. Use the name that loads; the agent file
  should be corrected (proposed to the PI, not edited here).
- `blind_review`: anonymization also covers the repository. The manuscript
  must not cite the GitHub repository, name the dashboard or the replication
  package location, or describe the data work in a way that identifies the
  authors during review. A placeholder ("[repository link withheld for
  review]") replaces any such pointer.
- `outline_source`: the stale outline names hypotheses that no longer exist
  (H5, hierarchy as H3, "differentiated international integration" as the
  construct). Drafting from it would produce a paper for the original idea.

Where each value comes from:

| Value | Source in this repository |
|-------|---------------------------|
| Core block | `.claude/skills/research-ideation/SKILL.md` |
| `section_convention` | `manuscript/_quarto.yml`, `manuscript/manuscript.qmd` |
| `hedging` | `academic-writing` skill (section 4), `CLAUDE.md` rule 4, `reviews/gate-7-results.md` (S13 pre-trends) |
| `multi_study` | `docs/decisions.md` (2026-11-23, 2026-11-24), `CLAUDE.md` (design paragraph) |
| `blind_review` | `docs/jibs-guidelines-notes.md` (formatting, "Anonymized submission") |
| `voice_sample_*` | `academic-writing` skill, `.claude/agents/academic-writer.md` |
| `evidence_gate` | section table in `.claude/agents/academic-writer.md`, gate files in `reviews/` |
| `outline_source` | `literature/synthesis/theory-outline.md` (header), `manuscript/outline.md` |
| `numbers_source` | `CLAUDE.md` rules 1 and 5, `.claude/skills/results-reporter/SKILL.md` (Step 3) |
| `word_budget` | `manuscript/outline.md` (header), `docs/jibs-guidelines-notes.md` |

### Where your values change the output

| Section or step | What changes |
|-----------------|--------------|
| Step 0 — Voice | `voice_sample_type` and `voice_sample_path`: the academic-writing skill is loaded; no new voice profile is built |
| Step 1 — Readiness | `evidence_gate` decides whether the section may be drafted; `outline_source` decides which plan it follows; `multi_study` decides whether the structure has one study or two |
| All sections | `section_convention` sets headings and files; `citation_style` the citation form; `blind_review` strips identifying text |
| Introduction, theory | `hedging` sets claim strength; `outline_source` gives the paragraph plan |
| Method, results | `numbers_source` names the file for every number; `multi_study` adds or drops Study 1 |
| Discussion | `hedging` limits the reading of H4 and C1 |
| Step 3 — Check | `word_budget` compares the draft with its budget |

**The writer drafts from the project's files; it does not invent findings,
references, quotes or numbers.** A missing source becomes a `[CITE: ...]` or
`[DATA: ...]` marker and a line in the gate 8 file.

---

## Inputs (preset; ask the PI only for what is specific to the run)

| Input | Value |
|-------|-------|
| `section` | One of `abstract`, `introduction`, `theory`, `study1`, `method`, `results`, `discussion`, named by the PI or by `/write-section` |
| `voice_profile` | the `academic-writing` skill |
| `research_brief` | `docs/research-brief.md` (staffing by geographic and organizational origin), read together with the gate 5 plan, which supersedes it where they differ |
| `lit_review` | `literature/synthesis/` (gap statement, theory outline, memos by tier, concept matrix and bridge); keys only from `literature/references.bib` |
| `results_summary` | `manuscript/results-facts.md` (`/results-reporter`), `reviews/gate-7-results.md`, `manuscript/tables/tab-s7-*` |
| `codebook_path` | `data/codebook.md`, `reviews/gate-6-panel.md`, the sample-construction logs named there, `data/data-log.md` |
| `target_journal` | JIBS; `docs/jibs-guidelines-notes.md` |
| `existing_draft` | the section file in `manuscript/sections/`; the PI's own text is preserved (tighten, do not rewrite) |

---

## How to Invoke

One section per run, never the whole paper: "Use the paper-drafter skill.
section: method." Inside the workflow, run `/write-section method`, which
calls the `academic-writer` agent with this skill and then the
reference-manager and internal-reviewer. Revisions: "section: results,
revise", with the PI's comments or the gate 8 file named.

---

## Step 0 — Load the Voice

Invoke the `academic-writing` skill before writing a sentence and keep its
sections 1 (voice), 2 (measured style targets), 4 (claim calibration), 6
(words to avoid) and 8 (final checklist) in force. Do not build a second
voice profile, and do not soften its rules (no em dashes, no bullets in body
text, American spelling, mean sentence length of about 25 to 28 words). If a
draft drifts toward a generic register, reread sections 1 and 2 of that skill
and revise; if the skill itself seems to miss something about Arne's voice,
propose the change to the PI instead of working around it.

## Step 1 — Check Readiness

Before drafting, answer four questions in the gate 8 file; if any answer is
no, stop and say what is missing.

| Section | File | Gates that must be approved | Budget (words; proposed by the agent within the 10,000 to 12,000 total, for the PI to confirm) |
|---|---|---|---|
| Abstract | `00-abstract.qmd` | all sections drafted | about 150 (JIBS limit to verify) |
| Introduction | `01-introduction.qmd` | G2, G5; G7 for the findings paragraph | 1,200 to 1,500 |
| Theory and hypotheses | `02-theory-and-hypotheses.qmd` | G2, G5 | 3,000 to 3,500 |
| Study 1 (qualitative) | `03-study-1-qualitative.qmd` | G3 (not run; stage 3 set aside) | only if `multi_study` is decided yes |
| Method | `04-study-2-method.qmd` | G4, G5, G6 | 2,000 to 2,500 |
| Results | `05-results.qmd` | G7 | 1,800 to 2,200 |
| Discussion | `06-discussion.qmd` | G7 | 1,800 to 2,200 |

1. **Gates (`evidence_gate`).** Read the `Status:` line of each gate in the
   table. "APPROVED WITH CHANGES" counts as approved, and its PI notes are
   binding for the section. The PI may override a missing gate with "run
   anyway", recorded in `docs/decisions.md`.
2. **Plan (`outline_source`).** If `manuscript/outline.md` still describes
   the cross-partner integration idea, propose a revised outline built from
   `literature/synthesis/theory-outline.md`, the gate 5 hypotheses and the
   results, and wait for the PI before drafting.
3. **Structure (`multi_study`).** If the PI has not decided whether the paper
   reports one study or two, ask before drafting the introduction, theory or
   method.
4. **Numbers (`numbers_source`).** List the files the section will take
   numbers from. For results and discussion, `manuscript/results-facts.md`
   must exist (`/results-reporter`, Step 3).

## Step 2 — Draft the Section

Outline the moves first (academic-writing skill, section 7), then write the
prose. Section by section, for this paper:

### ABSTRACT

One paragraph in the moves of the academic-writing skill (phenomenon and
tension; "We examine..."; data with numbers; two to four contrastive
findings; closing implication). The data numbers (IJVs, hires, years) come
from the method section; the findings from the results section, worded as
they are calibrated there. Keywords: [AUTHOR DECISION: five to six keywords].
No citations.

### INTRODUCTION

Use the Gap × Importance × Method logic of the academic-writing skill. For
this paper:

- **Phenomenon and tension.** Who staffs an IJV: an IJV can localize its
  workforce without depending less on its parents (hiring from the local
  parent's workforce), and it can depend less on its parents without
  localizing. Two dimensions, geographic and organizational origin, and why
  they matter for IJVs in particular (several parents with their own
  resources and interests).
- **Gap.** From `literature/synthesis/gap-statement.md` in its narrowed form
  (G2 re-run, 2026-11-25); every "no prior research" claim bounded and
  evidenced, never stronger than the gap statement.
- **Question and design.** The research question of the brief; structural
  contingency theory as the anchor (`docs/theory-framework.md`); the panel
  with its numbers; the focal shock (S13, the end of UK-EU free movement) as
  a change in contingencies.
- **Findings and contributions.** After G7 only. Contributions numbered and
  tied to literatures; the findings paragraph names supported and
  unsupported predictions alike.

### THEORY AND HYPOTHESES

Follow `literature/synthesis/theory-outline.md` paragraph by paragraph and
`docs/theory-framework.md` strictly: structural contingency theory is the
main theory; the differentiated network and integration-responsiveness
appear as IB applications of the same logic, never as rival theories;
staffing, control and organizational-design work specify how staffing
reflects the contingencies; geopolitics is the context that changes them; no
microfoundations. Resource dependence theory enters as the rival account the
design checks, not as a complement (`docs/decisions.md`, 2026-11-24).

Hypotheses are copied in substance from `reviews/gate-5-pre-analysis-plan.md`
(tag `pap-v1.0`, amended in `pap-v1.1`): H1 (coordination dependence and
parent-origin hiring), H2 (local embeddedness and local hiring), H3
(coordination dependence and parent-origin hiring among local hires in IJVs
with a host-country parent), H4a and H4b (the shock in the regulatory domain,
stated first at the contingency level, then for S13), and C1. Each is
stated formally and in italics after its argument:

```
*Hypothesis 1 (H1): Across the domains of an IJV, the share of new hires who come from a parent's group is higher in domains with higher coordination dependence.*
```

The wording above shows the format only; take the wording from the plan, and
do not sharpen or soften a hypothesis to fit the results (`CLAUDE.md` rule 8;
the plan is binding).

### STUDY 1 (QUALITATIVE)

Not drafted while stage 3 is set aside. If the PI decides for two studies,
the section follows the academic-writing skill's qualitative findings moves
(claim, quote, interpretation, link to literature) with quotes only from
segment ids in `data/interviews/coding/` and within the consent terms, which
are still an open item (`docs/decisions.md`, 2026-10-02).

### METHOD

An archival panel; the template's participants, procedure and scale
reliabilities do not apply. Subsections, each drawing on the files named:

- **Sample.** IJV frame from Orbis and Capital IQ ownership, matched to
  Revelio through WRDS; frame rules, matching tiers, usability threshold and
  `core_main` (`data/codebook.md`, `reviews/gate-4-pilot.md`,
  `reviews/gate-6-panel.md`, the v2 sample-construction log). State what the
  frame cannot contain (dissolved and bought-out IJVs, entities without
  Revelio coverage).
- **Unit of analysis and outcomes.** IJV x domain x year hiring flows from
  2010; the staffing categories (local or international by geographic origin;
  parent-origin or independent by organizational origin; history not
  observed as its own class); entrants; stocks descriptive only.
- **Contingency scores.** O\*NET-based `coord_dependence` and
  `local_embeddedness` by domain, with the outside raters and `kim2003global`
  as validity checks (gate 5 plan, `docs/decisions.md`).
- **Shock.** S13, the exposure rule, the regulatory domain, timing and
  anticipation window.
- **Estimation and inference.** Poisson with the log denominator as offset,
  the fixed effects, two-way and dyad clustering, permutation and score
  bootstrap tests, Holm over the family, event study and HonestDiD; the
  robustness set by item number of the plan; the plan and its tags named as
  preregistration.
- **Departures from the plan.** Named here and tabled in the appendix
  (`/results-reporter`, Step 3).

Licensed data: no row, id, name or Revelio label in the prose; pooled counts
only, as in the gate files.

### RESULTS

Lead with the answer, then the statistics (academic-writing skill). For each
test, in the order of the plan: the prediction in one clause, the decisive
result with estimate, 95 percent interval, effect size and decisive p, the
Holm p, and the verdict in the plan's labels (support, partial support, no
support). Numbers only from `manuscript/results-facts.md`; tables and figures
by Quarto cross-reference to the script-written files. The pre-trend
evidence is reported before any H4 or C1 result, and its consequence for the
reading is said once and plainly. Robustness: what holds and what does not,
without upgrading a verdict. Secondary and exploratory results in their own
labeled subsection. Surprises named plainly with one explanation and a key
from `references.bib`, or a `[CITE: ...]` marker.

### DISCUSSION

The moves of the academic-writing skill (restatement with numbers; numbered
contributions; synthesis; numbered implications naming the actor;
limitations paired with conditional research directions). For this paper:
the contributions follow from what the results support (H1 and H3 as
associations within the IJV-year), and the unsupported predictions (H2, H4,
C1) are discussed as findings, not explained away. Limitations that must
appear: Revelio coverage and missing histories (with the bounds), the survivor
frame, incorporation date as formation, the power of the pre-trend test, and
O\*NET scores as generic rather than parent-specific coordination (gate 2
decision 4). No new results in the discussion.

## Step 3 — Check and Record

Run the academic-writing skill's final checklist, then this skill's quality
checks below. Write the section's comment block (sources, citation keys, open
markers), and in `reviews/gate-8-<section>.md` the word count against the
budget, the mean sentence length (`code/R/functions/style_check.R`), every
claim whose calibration was uncertain, every `[CITE: ...]`, `[DATA: ...]` and
`[AUTHOR DECISION: ...]` marker, and any departure from the outline. Missing
keys go to `manuscript/missing-citations.md` for the reference-manager.

---

## Quality Checks

- [ ] The academic-writing skill was loaded before drafting, and its final checklist passes (no em dashes, no bullets in body text, no avoid-list words, American spelling, sentence length on target)
- [ ] `evidence_gate`: every gate the section depends on was approved (or the PI's override is recorded); results and discussion were not drafted before gate 7
- [ ] `outline_source`: the section follows the current plan (theory outline, gate 5 hypotheses), not the 2026-10 outline of the original idea
- [ ] `multi_study`: the structure matches the PI's decision; Study 1 was not drafted while stage 3 is set aside
- [ ] Hypotheses match the gate 5 plan in substance, each formally stated and numbered; none was reworded to fit the results
- [ ] `numbers_source`: every number names its file in the comment block or the gate 8 file; no number was typed from memory; missing ones are `[DATA: ...]`
- [ ] Every citation key exists in `literature/references.bib`; missing ones are `[CITE: ...]` and listed in `manuscript/missing-citations.md`
- [ ] `hedging`: associational language for H1 to H3; no causal wording for H4 or C1 while the plan's conditions fail; no verdict upgraded by a robustness result
- [ ] `blind_review`: the review version contains no author-identifying text, acknowledgment, repository link or self-identifying citation
- [ ] `word_budget`: the word count is recorded against the section's budget
- [ ] The theory hierarchy of `docs/theory-framework.md` holds: contingency theory as the main theory, no microfoundations, resource dependence as the rival account
- [ ] No licensed row, id, name or Revelio label appears in the prose

---

## Common Failure Modes to Avoid

- **Drafting the old paper.** `manuscript/outline.md` and early memos describe cross-partner integration; the paper is about staffing by geographic and organizational origin.
- **Results before the gate.** A results paragraph drafted from the dashboard or the gate 7 file before the PI decides gate 7 has to be rewritten when a decision changes a number or a label.
- **Writing the discussion around the supported hypotheses only.** Four of the six family tests (H2, H4a, H4b, C1) are not supported; reviewers read their treatment closely.
- **Causal drift.** "The shock led IJVs to..." is not available for H4; neither is "coordination dependence drives parent-origin hiring" for H1.
- **Rewriting Arne's text.** In revise mode, preserve his argument, terms and citations; tighten only.

---

## Extending the Template (Exercise 4A Part 2)

Adding a field takes three edits, and all three matter:

1. Add the key to the **skill-specific block**.
2. Add a row to **Where your values change the output**, naming the step it affects.
3. Add a line to **Quality Checks**, so the new behavior is verified, not assumed.

Four fields were added this way on 2026-12-01: `evidence_gate` and
`outline_source` (Step 1), `numbers_source` (method and results) and
`word_budget` (Step 3). They have not been tested yet. Test each twice, once
set and once as a placeholder; if the output is the same, the skill is
ignoring the field.

Further candidates: `reviewer_persona` (the internal-reviewer agent already
plays a demanding JIBS reviewer in `/write-section` step 3);
`coauthor_sections` (which sections Alexander Mohr or Can Thanyi draft, once
recorded in `docs/decisions.md`; the agent then marks those files `DRAFT FOR
<name>`); `contribution_statement_style` (where the contributions are stated;
the academic-writing skill already numbers them in the introduction and the
discussion).
