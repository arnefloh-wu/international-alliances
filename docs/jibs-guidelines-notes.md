# JIBS submission notes

Working notes for the academic-writer and internal-reviewer agents. These
notes are a checklist to verify against the current JIBS author
guidelines on the Springer/Palgrave site before submission; they are not
a substitute for them. Items marked (verify) must be checked by the PI or
the reference-manager agent against the live guidelines.

## Structure JIBS reviewers expect

- Abstract: one paragraph, up to 200 words (verified 2026-12-01, see
  "Verified limits" below), no citations, no identifying information,
  states phenomenon, approach, data, findings, contribution.
- Introduction that states the research question, the gap in IB theory,
  and the theoretical contribution explicitly. JIBS editors reject papers
  whose contribution is empirical only; the paper must change how IB
  scholars think about alliance integration.
- Theory and hypotheses section organized by mechanism.
- Method section with transparent sampling, matching and measurement.
  For archival employment data, reviewers will ask about coverage bias,
  the construction of parent-origin indicators, and cell-size thresholds.
- Results with effect sizes, confidence intervals, robustness and
  identification checks (pre-trends, placebo shocks, alternative
  estimators).
- Discussion with theoretical contributions, managerial and policy
  implications (the "so what" for IB practice), limitations paired with
  future research.
- Mixed-method papers: JIBS has published guidance on mixed methods and
  qualitative rigor; Phase 1 must show a transparent coding procedure
  and explain exactly how it informed Phase 2 measurement.

## Verified limits (submission guidelines, checked 2026-12-01)

Source: JIBS submission guidelines, https://link.springer.com/journal/41267/submission-guidelines,
read on 2026-12-01 (the former Palgrave author pages redirect there).

- Length: articles with strong contributions about 10,000 words (about 30
  double-spaced pages, 11-point Times New Roman); narrower contributions
  about 7,000. The count includes the abstract, text, endnotes and
  references; tables, figures and online supplemental appendices can
  follow. Manuscripts considerably longer are returned without review.
  Research notes 4,000 to 6,000 words, everything included.
- Abstract page: title and an abstract of up to 200 words, no citations, no
  identifying information.
- Title page uploaded separately (authors, running title of at most 40
  characters, acknowledgments; acknowledgments appear nowhere else).
- Double-blind review: no self-revealing information; submitted versions
  and working papers are not posted where reviewers could find them.
- Three heading levels at most; footnotes sparingly; APA citation style
  with multiple citations in alphabetical order.
- Each hypothesis stated separately and numbered.
- Exact p-values rather than significance thresholds, and an explicit
  discussion of effect sizes ("What's in a p?" editorial).
- Numbers below 10 written out; leading zeros before decimal points.
- Tables and figures at the end, each on a new page, numbered in order of
  appearance, each introduced in the text, titles without acronyms; tables
  editable in Word, not pictures; long measure calculations in an appendix.
- Keywords: three to six, the first three from the JIBS keyword list.
- Generative AI: the submission system requires an AI use disclosure; uses
  beyond proofreading (literature screening, coding, analysis) need a
  substantive description of what was used, when, and how the output was
  validated (AIB guidelines).
- Data access (DART): a "comply or explain" data-sharing statement at
  submission and a cover-letter disclosure of any prior use of the data.

## Formatting (verify each)

- Reference style: JIBS house style, author-date, full journal names.
  Implemented by `manuscript/csl/journal-of-international-business-studies.csl`.
- Tables and figures at the end or in place per the guideline; each
  table self-contained with notes on estimator, fixed effects, clustering
  and significance conventions.
- Word count: about 10,000 words for an article with a strong contribution,
  about 7,000 for a narrower one; abstract, text, endnotes and references
  count; tables, figures and online appendices do not (verified 2026-12-01).
- Spelling: consistent American or British. This project uses American.
- Anonymized submission for review: no author-identifying statements in
  the main file.

## Reviewer expectations specific to this design

- Why IJVs rather than alliances in general, and what is lost.
- Why prior affiliation rather than nationality measures integration.
- Revelio coverage: who is missing (operational staff, non-LinkedIn
  countries) and how that biases the hierarchy results.
- Endogeneity of the shock to the dyad and the IJV; pre-trends.
- Multiple comparisons across functions; pre-registration-style
  pre-analysis plan in `reviews/gate-5-pre-analysis-plan.md`.
