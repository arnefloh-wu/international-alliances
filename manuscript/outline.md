# Manuscript outline (JIBS)

Revised 2026-12-01 at the start of stage 8; replaces the outline of
2026-10-08, which described the original cross-partner integration idea.
**Status: approved as proposed by the PI on 2026-12-01, in chat, including
the six points at the end** (`docs/decisions.md`, stage 8, decisions 2 and 5).

Built from `literature/synthesis/theory-outline.md` (2026-11-25, paragraph
plan of the theory section), `literature/synthesis/gap-statement.md`,
part A of `reviews/gate-5-pre-analysis-plan.md` (hypothesis wording, tags
`pap-v1.0`, `pap-v1.1`) and `reviews/gate-7-results.md` (verdicts, PI notes).
The academic-writer agent takes paragraph detail from those files; this
file fixes structure, claims, budgets and the sources of numbers.

Decisions this outline applies (`docs/decisions.md`, 2026-12-01):

- One archival study. No Study 1; the interviews appear at most as a
  direction for future research, without quotes or findings (stage 8,
  decision 1).
- Arne Floh owns every section; Alexander Mohr and Can Thanyi review the
  full draft (decision 3).
- Drafting order: method, results, theory and hypotheses, discussion,
  introduction, abstract (decision 4).
- Gate 7, decision 4: the support for H1 and H3 is stated as conditional
  on the treatment of unobserved histories, in the results, the
  introduction and the abstract.
- Causal language is not permitted for H4 (gate 7, S13 pre-trends): the
  pre-trend rule passes, but the HonestDiD set at M-bar = 1 includes zero.
- Blind review: no author names, repository links or self-identifying
  citations in the review version.

Length: the JIBS guideline (verified 2026-12-01, `docs/jibs-guidelines-notes.md`)
is about 10,000 words counting abstract, text, endnotes and references, with
tables, figures and online appendices outside the count; the abstract may run
to 200 words. Section budgets (PI, 2026-12-01, stage 8 decision 6): abstract up
to 200, introduction 1,100, theory and hypotheses 2,500, method 1,600, results
1,400, discussion 1,300, about 8,100 words of text, leaving room for the
references; long measure details go to an appendix. Section headings are unnumbered in the
rendered manuscript (`_quarto.yml`); the numbers below are for reference only.

Numbers: every number in prose comes from `manuscript/results-facts.md`
(to be built by `/results-reporter` before the method and results are
drafted), from the `tab-s7-*` tables, or from the gate 6 and gate 7 files.
Nothing is typed from memory.

## Working title

Two axes of localization: how contingencies sort the staff of international
joint ventures between their parents and the market `[PI to confirm or replace]`

## Abstract (up to 200 words; drafted last)

Phenomenon: IJVs can localize their workforce without becoming less
dependent on their parents, by hiring from the local parent. Question;
data (IJVs, hires, years, from `results-facts.md`); findings in contrastive
form: hires from the parents' groups concentrate in domains with higher
coordination demands (H1), including among local hires (H3), conditional on
the treatment of unobserved employment histories; local hiring does not
follow local embeddedness across domains (H2); regulatory divergence after
Brexit did not shift hiring in regulatory-facing occupations (H4), though
the test has limited power. Closing implication for contingency theory in
IB. No causal wording.

## 1 Introduction (about 1,100 words; drafted fifth)

1. Localization of foreign units is usually measured as the share of host
   nationals, at the level of the unit (`gong2003subsidiary`,
   `gaur2007institutional`, `harzing2001whos`). In an IJV, a host-country
   hire may come from the local parent, so localization and dependence on
   the parents can come apart (frame of theory-outline A4).
2. Puzzle and stakes: whether localization reduces or re-routes an IJV's
   dependence on its parents is unresolved (`inkpen1997knowledge`,
   `luo2001dual`); geopolitical change raises the stakes of where staff come
   from (`meyer2022mne`). `[CITE: sourced figure on the scale or policy
   weight of local staffing]` is still open (gap statement).
3. Gap: staffing research classifies staff by nationality; organizational
   origin has been studied for subsidiary general managers and expatriate
   categories (`li2024origin`, `georgopoulos2024mediating`), and contingency
   reasoning on IJVs has explained control, not staff sources
   (`groot2000control`, `han2019management`). Stated within the bounds of the
   search (gap statement, scope section).
4. Research question (from `docs/research-brief.md`) and the two-axis frame.
5. Study overview: employment histories of IJV hires from Orbis, Capital IQ
   and Revelio; IJV x domain x year hiring flows; within-IJV-year
   comparisons across occupation groups; Brexit as a change in one
   contingency. Findings stated with the gate 7 qualification for H1 and H3
   and the null for H2 and H4.
6. Contributions (three, see Discussion), each tied to a literature, and one
   sentence on relevance for managers and policymakers.

## 2 Theory and hypotheses (about 2,500 words; drafted third)

Paragraph plan: `theory-outline.md`, sections A, B, C and D, with the
hypothesis wording of gate 5, part A1. Structural contingency theory is the
main theory; the differentiated network and integration-responsiveness
appear only as IB applications of contingency logic; no microfoundations
(`docs/theory-framework.md`).

2.1 Differentiation and integration across subunits (A1, A2): contingency
    families; the two summary contingencies used here.
2.2 Contingency logic in IB (A3): applications, not rivals.
2.3 The IJV as a unit with two parents and a market (A4): the staffing
    frame (geographic origin x organizational origin, plus history not
    observed); distinction from `li2024origin` by unit, population and the
    meaning of organizational origin.
2.4 Staffing as an integration mechanism (A5).
2.5 Bargaining power as the rival account (A6, A7), answered by the design
    (comparisons across domains within one IJV-year).
2.6 Hypotheses H1 (organizational origin), H2 (geographic origin), H3
    (channel of localization; anchor, with the boundary condition), each
    stated at the contingency level first, in the gate 5 wording. The level
    part of H1 is not a hypothesis; it is reported as exploratory.
2.7 H4 at the contingency level, then instantiated for Brexit as H4a
    (geographic part) and H4b (channel part); the mobility channel (C1)
    introduced as the competing account that the design tests in its own
    right (theory-outline C1 to C3; gate 5, C1 block).
2.8 Positioning paragraph (D).

The hypotheses are written as they were registered. The results do not
change their wording.

## 3 Method (about 1,600 words; drafted first)

File: `manuscript/sections/04-study-2-method.qmd` (heading "Method"; the
file name stays). Sources: gate 4, gate 5 parts A2 to A5 and B, gate 6,
`data/codebook.md`, `tab-s7-samples`.

1. Sample: IJV frame from Orbis and Capital IQ ownership data, matching to
   Revelio, `core_main`, usability threshold, the 831-IJV audit rule, the
   subsets with a parent in Revelio and with a host-country parent.
2. Hires and the staffing frame: hire, prior position, origin window;
   geographic and organizational origin; history not observed as its own
   class; hiring flows from 2010.
3. Domains and contingency scores: O\*NET occupation groups (98 domains),
   `coord_dependence` and `local_embeddedness`, fixed before any panel;
   validation against outside raters, reported with the weak coordination
   correlation (gate 7, known weaknesses).
4. Shock: S13, exposure on UK-EU, EEA or Switzerland pairs, onset 2021,
   anticipation window 2016 to 2020, GB-IE contrast, `REG` domain.
5. Estimation: Poisson models with IJV x year fixed effects for H1 to H3;
   exposed x post x `REG` for H4; level panel for C1. Decisive tests:
   permutation over domains (H1 to H3), cluster score bootstrap by dyad
   (H4, C1); Holm over six tests. Pre-registration stated, with tags and
   the deviations accepted at gates 6 and 7 summarized (full list in the
   supplement).
6. Robustness set in brief, with the unknown-history bounds named.

## 4 Results (about 1,400 words; drafted second)

Sources: `manuscript/results-facts.md`, `tab-s7-confirmatory`,
`tab-s7-secondary`, `tab-s7-pretrend`, `tab-s7-honestdid`,
`fig-s7-static-coefficients`, `fig-s7-event-study-h4a`.

1. Descriptives: hires by staffing class, the share with no observed
   history (25.9 percent of main-period hires, gate 7) and the
   unknown-history share by domain (`tab-s7-unknown-history-coord`, written
   by `code/R/14_unknown_history_domain.R`; full list in the supplement).
2. H1 and H3: positive within-IJV-year slopes on `coord_dependence`; effect
   sizes in percent and percentage points. In the same paragraph: the sign
   turns negative when every unobserved history is counted as
   parent-origin, and the unobserved share is lower where coordination
   dependence is higher. Support is stated as conditional on that
   assumption (gate 7, decision 4). The H3 boundary condition is not borne
   out (secondary result).
3. H2: no gradient of the local share in local embeddedness.
4. H4 and C1: pre-trends first (rule passes, low power, HonestDiD set
   includes zero); H4a and H4b not supported; C1 not supported. Stated
   without causal wording, with the detectable effect size from the gate 7
   file.
5. Robustness in brief (sign counts, raters' scores, `role_k10`, placebo
   rank of `REG`); exploratory H1 levels result in its own labeled
   paragraph.

## 5 Discussion (about 1,300 words; drafted fourth)

1. Restatement with numbers.
2. Contributions, revised for the results (proposal; see point 1 for the
   PI below):
   (a) contingency theory in IB: the organizational axis of IJV staffing
       follows coordination demands across domains, while the geographic
       axis does not follow local embeddedness, so the two axes do not
       answer to their contingencies symmetrically;
   (b) IJV staffing research: organizational origin observed for the wider
       workforce and compared across domains inside one IJV-year;
   (c) geopolitics and contingency dynamics: no selective reconfiguration
       in the domain whose contingency changed, read against the power of
       the test and the mobility channel.
3. Measurement and identification limits paired with future research:
   unobserved histories and the bounds; generic versus parent-specific
   coordination; few exposed IJVs; survivor frame; the interviews as a
   route to parent-specific coordination measures (future research only).
4. Implications for managers and policymakers, kept to what associational
   evidence supports.
5. Short conclusion.

## Online supplement (outside the word budget)

Robustness tables (`tab-s7-robustness-*`), placebo domains, stake bands,
event-study and HonestDiD figures for all tests, the exploratory H1 levels
result, the deviation list (gates 6 and 7), the sample construction log in
aggregate counts, and the replication note (code-only package; repository
link withheld for review).

## Points for the PI before drafting

All six accepted as proposed on 2026-12-01. Points 3, 5 and 6 are tasks
still to be done before the sections they concern are drafted.

1. **Contribution (a) and the H3 boundary.** The gap statement makes H3
   the hypothesis "that would not exist for a wholly owned subsidiary",
   with the boundary condition (weaker without a host-country parent) as
   the test of that claim. The boundary condition is not borne out: the H3
   slope without a host-country parent is about as large (gate 7,
   secondary results). The IJV-specific claim of the original contribution
   therefore loses its test. The outline proposes to rest contribution (a)
   on the asymmetry of the two axes (H1 holds, H2 does not) and to report
   the boundary result as a finding rather than drop it. Confirm or
   redirect.
2. **Weight of the null results.** Four of the six registered tests are not
   supported. The outline reports them in full, in the registered order,
   and frames H4 as an informative null with a stated detectable effect.
   Confirm that the paper keeps the registered structure rather than
   leading with H1 and H3.
3. **Descriptive table** of the unknown-history share by domain: needs a
   short script (descriptive, no new test). Approve before the results are
   drafted.
4. **Title.** Placeholder above.
5. **File names.** The method file keeps its name `04-study-2-method.qmd`;
   `manuscript/manuscript.qmd` drops the include of
   `03-study-1-qualitative.qmd` when drafting starts.
6. **JIBS limits.** Word limit and abstract length to verify against the
   current guidelines before the first draft is counted.
