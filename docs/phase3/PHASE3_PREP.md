# Phase 3 Viva Prep — PaperSonar (DL3004)

> Study guide for Phase 3 evaluation. This document only states what was found in the repository/evidence files. Items I could not confirm are marked **NEEDS CONFIRMATION**.

## 1. Project in 60 seconds

- **Business domain:** Research & Innovation Intelligence. PaperSonar tracks scholarly publications, preprints, datasets, research software, authors, institutions, venues, citations, and related-output relationships to answer which research directions are worth attention and what evidence supports that claim. (Sources: `README.md`, `docs/phase3/INSIGHTS_REPORT.md`)
- **DBMS used:** Snowflake (live trial account `NI15271`, X-Small warehouse `WH_PAPERSONAR_ELT`, 60-second auto-suspend). No PostgreSQL/SQLite/local-database fallback for ingestion. (Sources: `README.md`, `docs/phase3/PHASE3_STATUS.md`, `docs/phase3/OPTIMIZATION_REPORT.md`)
- **Schema type:** Dimensional warehouse (star/snowflake-style with bridges). It has dimensions, facts, bridges, and conformed keys in `PROJECT_DW`; reporting views in `PROJECT_REPORTING`; audit in `PROJECT_AUDIT`; reference in `PROJECT_REF`. (Sources: `README.md`, `sql/07_reporting/04_phase3_reporting_views.sql`, `docs/phase3/END_TO_END_EVALUATION.md`)
- **Fact and dimension tables (from Phase 3 SQL/evidence):**
  - **Facts:** `FACT_RESEARCH_OUTPUT`, `FACT_OUTPUT_RELATION`, `FACT_CITATION_SNAPSHOT`, `FACT_OUTPUT_SOURCE_OBSERVATION` (`sql/10_analytics/*`, `sql/07_reporting/*`, `sql/06_facts/03_phase3_clustering.sql`).
  - **Dimensions:** `DIM_CATEGORY`, `DIM_AUTHOR`, `DIM_INSTITUTION`, `DIM_VENUE`, `DIM_OUTPUT_TYPE`, `DIM_ACCESS_STATUS`, `DIM_SOURCE`, `DIM_DATE` (seen in reporting/analytics SQL).
  - **Bridges:** `BRIDGE_OUTPUT_TOPIC_CATEGORY`, `BRIDGE_OUTPUT_AUTHOR`, `BRIDGE_AUTHOR_INSTITUTION` (seen in analytics/reporting SQL).
- **Approximate data size (published/live evidence):** 296,299 canonical research outputs, 220,501 classified, 75,798 unclassified, 265,968 citation observations, 101,257 outputs with resolved institution, 2,557,842 reference edges (94,912 induced inside corpus), 712,088 author-bridge rows and 193,786 institution-bridge rows mentioned in benchmark context. (Sources: `README.md`, `docs/phase3/PHASE3_STATUS.md`, `docs/phase3/OPTIMIZATION_REPORT.md`)

## 2. What we used (tools & tech)

| Tool/Tech | How it is used in project | Why (as found/stated) |
|---|---|---|
| **Snowflake** | Production DBMS; schemas `PROJECT_STAGING`, `PROJECT_BRONZE`, `PROJECT_SILVER`, `PROJECT_DW`, `PROJECT_REPORTING`, `PROJECT_AUDIT`, `PROJECT_REF`; SQL ELT, views, DQ, publication. | Single production target; no-cost trial/credits policy; strict ELT where transformations run in SQL. (`README.md`) |
| **SQL (Snowflake SQL)** | DDL, ELT, DQ, analytics, OLAP, reporting views, optimization benchmark/clustering experiment. | Reproducible, auditable, runs close to data; analytical layer marked `-- Deploy: manual` to avoid accidental credit burn. (`sql/10_analytics/*.sql`, `README.md`) |
| **Python** | Extraction/adapters, runner CLI, SQL deployment, tests, artifact generation scripts. | Deterministic extraction/upload/orchestration outside Snowflake; raw gzip NDJSON only. (`README.md`, `src/`, `scripts/`) |
| **Power BI (specification only)** | Three-page dashboard spec: Executive Overview, Detailed Analysis, Decision Page. | BI contract over reporting views; PBIX not in repo. (`docs/phase3/POWERBI_SPEC.md`) |
| **GitHub Actions** | `extract-load.yml`, `deploy-ci.yml`. | Scheduled/manual extraction and tested SQL deployment. (`README.md`) |
| **pytest/ruff** | 270 tests passing, ruff clean (README claim). | Quality gate for code/SQL contracts. (`README.md`) |

## 3. Analytical SQL

All analytical queries are in `sql/10_analytics/`, marked `-- Deploy: manual`, read-only, owned by `PAPERSONAR_REPORTER`. Evidence exports are under `docs/phase3/evidence/01_queries/`.

| File | What it does | Business question answered (one line) | Evidence/output |
|---|---|---|---|
| `sql/10_analytics/01_topic_growth_share.sql` | Q01 computes topic works/corpus share by year (2023 vs 2025) with 30-work suppression; Q02 computes primary-topic share of classified 2021–2025 corpus with 30-work threshold. | Q01: Which topics grew or declined recently? Q02: Which topics take the largest share of recent research? | `Q01_topic_growth.csv`, `Q02_topic_share.csv` |
| `sql/10_analytics/02_citation_impact.sql` | Q03 picks latest citation snapshot per output and computes median/P90 cited-by count by primary category and publication year; Q04 ranks top 10 outputs by citation gain over selected window. | Q03: Which topics show stronger citation impact? Q04: Which papers gained the most citations in the selected window? | `Q03_citation_impact.csv`, `Q04_citation_gains.csv` |
| `sql/10_analytics/03_topic_intersections.sql` | Q05 self-joins category assignments to count unordered topic pairs, applies 100-parent/5-joint thresholds; companion query lists works at a selected intersection. | Q05: Which topic intersections have enough evidence to inspect? | `Q05_topic_intersections.csv`, `Q05_topic_intersection_works.csv` |
| `sql/10_analytics/04_venues_and_institutions.sql` | Q06 computes venue share within topic 2021–2025 and missing-venue share; Q07 sums fractional institution credit by topic/year; Q08 computes top-5 institution concentration excluding unknown institutions. | Q06: Which venues are most associated with a topic? Q07: Which institutions contribute to each topic? Q08: How concentrated is institutional participation? | `Q06_venues_by_topic.csv`, `Q07_institution_contribution.csv`, `Q08_institution_concentration.csv` |
| `sql/10_analytics/05_access_and_authors.sql` | Q09 computes open-access share over known access status and unknown-access share by topic/year/type at latest snapshot; Q10 counts distinct works per author in selected direction (2021–2025). | Q09: How does open access vary by topic and year? Q10: Which authors have repeated activity in a selected direction? | `Q09_open_access_by_topic.csv`, `Q10_repeat_author_activity.csv` |
| `sql/10_analytics/06_relationship_flow.sql` | Q11 counts induced citation pairs between primary topic communities (direction preserved), only resolved/admitted endpoints; companion lists edge-level citing/cited pairs. | Q11: Which selected topic communities cite one another? | `Q11_topic_citation_flow.csv`, `Q11_companion_citation_edges.csv` (per status/catalogue naming) |
| `sql/10_analytics/07_metadata_coverage.sql` | Q12 computes missing DOI/primary topic/venue/institution/known access percentages over eligible populations, 2021–2025. | Q12: Which comparisons are weakened by missing or unstable metadata? | `Q12_metadata_coverage.csv` |
| `sql/10_analytics/08_sensitivity_and_period.sql` | Q13 compares rankings by primary count, fractional allocation, and all assignments with 30-work low-volume band; Q14 compares 2025 vs 2026 through common month/day cutoff (Oct 31) using source-reported dates. | Q13: How sensitive is a shortlist to counting method? Q14: How does current partial year compare to same elapsed period last year? | `Q13_counting_sensitivity.csv`, `Q14_partial_year_comparison.csv` |
| `sql/10_analytics/09_rollup_cube.sql` | OLP1 ROLLUP(category, publication_year), OLP2 CUBE(output_type, primary_source), OLP3 GROUPING SETS over topic/access/year; emits `GROUPING_ID` and flags. | OLAP: How can we see member rows and subtotals/grand totals for taxonomy, type/source, and topic/access/year? | `OLP1_rollup_category_year.csv`, `OLP2_cube_output_type_source.csv`, `OLP3_grouping_sets_topic_access.csv` |
| `sql/10_analytics/10_optimization_benchmark.sql` | Four representative benchmark statements (BENCH1–BENCH4) for before/after clustering measurement; read-only. | Optimization: Do proposed clustering keys improve real query performance? | `BENCH*_before/after.csv`, `BENCH*_plan_before/after.csv`, `BENCH_TIMINGS.csv` |

## 4. OLAP queries

Source files: `sql/10_analytics/09_rollup_cube.sql`, `docs/phase3/OLAP_NOTES.md`, `docs/phase3/evidence/02_olap/*`.

### ROLLUP (OLP1)
- **Hierarchy used:** `CATEGORY_KEY -> PUBLICATION_YEAR -> all years` via `GROUP BY ROLLUP(CATEGORY_KEY, PUBLICATION_YEAR)`.
- **What output shows:** Member rows (category+year), subtotal per category (year grouped out), and grand total for whole classified corpus. Includes `WORKS`, `GROUPING_ID`, `IS_MEMBER`, `IS_SUBTOTAL`, `IS_GRAND_TOTAL`.
- **Why:** The question asks for category growth through time with category totals; ROLLUP matches this natural hierarchy. (`OLAP_NOTES.md`)

### CUBE (OLP2)
- **Dimensions used:** `OUTPUT_TYPE_NAME` x `PRIMARY_SOURCE_NAME` via `GROUP BY CUBE(OUTPUT_TYPE_NAME, PRIMARY_SOURCE_NAME)`.
- **What output shows:** Member rows, subtotal per output type, subtotal per source, and grand total. Flags: `IS_MEMBER`, `IS_TYPE_SUBTOTAL`, `IS_SOURCE_SUBTOTAL`, `IS_GRAND_TOTAL`.
- **Why:** Type and source have no natural hierarchy; we want both “all sources for a type” and “all types for a source” in one result. (`OLAP_NOTES.md`)

### GROUPING SETS (OLP3)
- **Dimensions/sets used:** `(CATEGORY_KEY, ACCESS_STATUS_NAME, PUBLICATION_YEAR)`, `(CATEGORY_KEY, ACCESS_STATUS_NAME)`, `(CATEGORY_KEY, PUBLICATION_YEAR)`, `(ACCESS_STATUS_NAME, PUBLICATION_YEAR)`, `(CATEGORY_KEY)`, `(PUBLICATION_YEAR)`, `()`.
- **What output shows:** Seven explicit aggregation levels with `GROUPING_ID` and flags for member/subtotals/grand total.
- **Why:** We only want useful cuts (detail, topic x access, topic x year, access x year, three single-dimension totals, grand total), not every possible cube cell. (`OLAP_NOTES.md`)

### ROLLUP vs CUBE in simple words (our example)
- **ROLLUP** is like a folder path: category -> year -> all years. It gives totals only along that path. In OLP1, you get each category-year, each category total, and one grand total.
- **CUBE** is like a grid: output type by source. It gives totals both ways: every type across all sources, every source across all types, plus grand total. In OLP2, you can read a row for `dataset` across all sources and also for `OPENALEX` across all types.

### Slice, dice, drill-down, pivot
- **Slice/dice:** Present in analytical queries by filters/windows (e.g., year windows, category filters, source/status/type). OLAP notes state Q14 as slice/dice in plain terms.
- **Drill-down:** Q05 companion and Q11 companion provide edge/work-level inspection; Q10 drills topic to author to work (as stated in query comments).
- **Pivot:** No explicit PIVOT SQL/operator found. **NEEDS CONFIRMATION** whether pivot was done in Power BI visuals/exports beyond normal matrix/chart behavior.

## 5. Reporting views

Source: `sql/07_reporting/04_phase3_reporting_views.sql`, `sql/07_reporting/05_phase3_view_labels.sql`, `sql/07_reporting/01_views.sql`, `docs/phase3/POWERBI_SPEC.md`.

### Why views instead of raw queries
- Views are the BI contract: they carry grain, labels, denominators, publication filter, and caveats so Power BI/report users do not re-derive metrics inconsistently.
- They enforce publication visibility (`PUBLISHED_BATCH` / published output contract) and are granted to `PAPERSONAR_REPORTER`. (Sources: `sql/07_reporting/01_views.sql`, `04_phase3_reporting_views.sql`, `POWERBI_SPEC.md`)

### Phase 3 reporting views (required set)

| View (real name) | Purpose | Grain / key tables joined | Who would use it | Power BI uses it? |
|---|---|---|---|---|
| `PAPERSONAR.PROJECT_REPORTING.VW_TOPIC_GROWTH` | Category growth/share by publication year, with corpus/classified denominators and unclassified coverage flag. | One row per category per publication year. Uses `VW_RESEARCH_OUTPUT`. | Analyst/manager reviewing topic landscape. | Yes, Page 1. (`POWERBI_SPEC.md`) |
| `PAPERSONAR.PROJECT_REPORTING.VW_OUTPUT_COVERAGE` | Source/year/output-type coverage: categorized outputs, missing DOI/venue/access, known access ratio. | One row per primary source per publication year per output type. Uses `VW_RESEARCH_OUTPUT`. | Data quality/BI reviewer. | Yes, Page 1. |
| `PAPERSONAR.PROJECT_REPORTING.VW_CITATION_COHORTS` | Citation cohort rows at output x snapshot date with topic/source/type/year context. | One row per published output per citation snapshot date. Joins `VW_CITATION_SNAPSHOT` and `VW_RESEARCH_OUTPUT`. | Analyst evaluating citation impact/cohorts. | Yes, Page 2. |
| `PAPERSONAR.PROJECT_REPORTING.VW_TOPIC_INTERSECTIONS` | Unordered category pairs with joint works, parent works, ratio, reportability thresholds. | One row per unordered category pair. Uses `BRIDGE_OUTPUT_TOPIC_CATEGORY`, `PUBLISHED_BATCH`. | Analyst looking for topic overlap. | Yes, Page 2. |
| `PAPERSONAR.PROJECT_REPORTING.VW_RESEARCH_COMMUNITY` | Institution x category x publication year community/concentration support with fractional credit. | One row per institution per category per publication year. Uses `VW_RESEARCH_OUTPUT`, `BRIDGE_OUTPUT_AUTHOR`, `BRIDGE_AUTHOR_INSTITUTION`, `DIM_INSTITUTION`, `PUBLISHED_BATCH`. | Research manager looking for institutions/collaboration concentration. | Yes, Page 3. |

### Supporting Phase 3/BI view

| View | Purpose | Tables joined | Who uses | Power BI |
|---|---|---|---|---|
| `PAPERSONAR.PROJECT_REPORTING.VW_CATEGORY_LABEL` | Category key-to-label lookup for pair view sides. | `DIM_CATEGORY`. | BI model builder. | Yes, lookup for pair labels (`POWERBI_SPEC.md`, `05_phase3_view_labels.sql`). |

### Other Phase 2 reporting views still relevant

`VW_PUBLISHED_BATCH`, `VW_RESEARCH_OUTPUT`, `VW_CITATION_SNAPSHOT`, `VW_SOURCE_OBSERVATION`, `VW_CATEGORY_COVERAGE`, `VW_PIPELINE_HEALTH` are defined in `sql/07_reporting/01_views.sql`. `POWERBI_SPEC.md` also imports `VW_RESEARCH_OUTPUT` for page 2 measures.

## 6. Materialized views

- **Did we use any deployed materialized view?** **No, not as a deployed/default Phase 3 deliverable.** 
- **Evidence:** `sql/07_reporting/02_physical_demos.sql` defines `MV_CITATION_BY_DAY` as `CREATE MATERIALIZED VIEW IF NOT EXISTS ...` but the file header says “Optional physical-design demonstrations... NOT applied by the default deploy. ... Deploy: manual”. No evidence in repo that it was deployed in production. **NEEDS CONFIRMATION** whether it was manually created in Snowflake account.
- **Suggested justification, verify it fits our project:** 
  1. The dataset/current workload was small enough that secure views and ad-hoc/manual analytics were sufficient; adding materialized refresh cost was not justified.
  2. Snowflake/materialized-view restrictions and maintenance/credit overhead were avoided during a trial-credit-constrained project.
  3. The team prioritized correct, auditable reporting views and measured optimization before committing to background-refresh objects.
- **When we WOULD use one in real world:** When a heavy aggregation (e.g., daily citation totals by source) is queried frequently by many dashboard users, and refresh/storage cost is lower than repeatedly scanning base facts.

**View vs materialized view (simple words):** A normal view is a saved query; it runs when you query it. A materialized view stores precomputed results physically and refreshes them, so reads can be faster but storage/refresh cost is added.

## 7. Partitioning

- **Did we implement explicit partitioning?** **No explicit user-defined partitioning DDL was found.**
- **Evidence:** No `CREATE TABLE ... PARTITION BY` found. The word `PARTITION BY` appears in window functions (`OVER (PARTITION BY ...)`) in analytics SQL, which is not table partitioning. Snowflake uses automatic micro-partitions; optimization report discusses micro-partition pruning. (`sql/10_analytics/*`, `docs/phase3/OPTIMIZATION_REPORT.md`)
- **Suggested justification, verify it fits our project:**
  1. Snowflake automatically manages micro-partitions, so manual partition DDL is not the normal Snowflake pattern.
  2. The corpus size (~296k outputs, relation fact ~2.6M rows as stated in SQL comments) did not justify extra physical complexity.
  3. The team tested clustering/pruning and found no gain; explicit physical redesign would add cost/risk without proven benefit.
- **If data grew, what to partition/cluster on:** `FACT_OUTPUT_RELATION` by relation/time/access pattern or cluster by `(RELATION_TYPE, OUTPUT_SK)` (already tested conceptually), and `FACT_RESEARCH_OUTPUT` by `(PUBLICATION_YEAR, SOURCE_NAME)` were the tested candidates. In Snowflake terms, clustering/micro-partition pruning is the relevant lever. (`sql/06_facts/03_phase3_clustering.sql`)
- **Partitioning in simple words:** Partitioning splits a large table into smaller physical chunks by a key (like date), so queries can skip chunks they do not need.

## 8. Indexing & query optimization

### What was actually done
- **Traditional B-tree indexes:** **None found.** No `CREATE INDEX` statements in `sql/`. This is expected on Snowflake, which uses micro-partitions/pruning rather than user-managed B-tree indexes.
- **Clustering keys (physical optimization experiment):** Tested and **rolled back** on 2026-11-22. File: `sql/06_facts/03_phase3_clustering.sql`.
- **Optional demo objects (not default deploy):** `MV_CITATION_BY_DAY` and `DT_SOURCE_OBSERVATION_DAILY` in `sql/07_reporting/02_physical_demos.sql`.

### Clustering experiment (treated as optimization/indexing analogue in Snowflake)

| Name / object | Table | Column(s) | Type | Why | Outcome |
|---|---|---|---:|---|---|
| Clustering key on `FACT_RESEARCH_OUTPUT` | `PAPERSONAR.PROJECT_DW.FACT_RESEARCH_OUTPUT` | `(PUBLICATION_YEAR, SOURCE_NAME)` | Snowflake clustering key | Analytical statements filter by publication year and group by source; hoped to improve pruning. | Rolled back; no measured gain. |
| Clustering key on `FACT_OUTPUT_RELATION` | `PAPERSONAR.PROJECT_DW.FACT_OUTPUT_RELATION` | `(RELATION_TYPE, OUTPUT_SK)` | Snowflake clustering key | Citation flow filters relation type and joins on output key. | Rolled back; no measured gain. |
| Clustering key on `BRIDGE_OUTPUT_TOPIC_CATEGORY` | `PAPERSONAR.PROJECT_DW.BRIDGE_OUTPUT_TOPIC_CATEGORY` | `(OUTPUT_SK, CATEGORY_KEY)` | Snowflake clustering key | Topic intersection self-joins bridge on output key. | Rolled back; no measured gain. |

### EXPLAIN ANALYZE / before-after evidence

Real measured timings from `docs/phase3/evidence/03_optimization/BENCH_TIMINGS.csv`:

| Benchmark | Statement (file: `sql/10_analytics/10_optimization_benchmark.sql`) | Before compilation ms | Before queued provisioning ms | Before execution ms | Before total ms | After compilation ms | After queued provisioning ms | After execution ms | After total ms | Before rows | After rows |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| BENCH1 | Topic growth scan (Q01-style) | 1200 | 0 | 2 | 1200 | 524 | 69 | 1000 | 1600 | 81 | 81 |
| BENCH2 | Topic intersection self-join (Q05-style) | 616 | 74 | 531 | 1200 | 865 | 68 | 570 | 1500 | 4 | 4 |
| BENCH3 | Directed topic citation flow (Q11-style) | 437 | 0 | 789 | 1200 | 228 | 78 | 890 | 1200 | 725 | 725 |
| BENCH4 | Heaviest reporting view `VW_RESEARCH_COMMUNITY` count | 560 | 0 | 2 | 562 | 272 | 0 | 1600 | 1900 | 1 | 1 |

Plan evidence from `BENCH*_plan_before/after.csv` (EXPLAIN USING JSON captured as CSV content):
- **BENCH1:** `GlobalStats.partitionsTotal=0, partitionsAssigned=0, bytesAssigned=0` before and after (plan shows view/aggregate path).
- **BENCH3:** `GlobalStats.partitionsTotal=14, partitionsAssigned=13, bytesAssigned=52421120` before and after. Table scans include `FACT_OUTPUT_RELATION` (3/4 partitions, 24094720 bytes), `FACT_RESEARCH_OUTPUT` (4/4, 11284480), `PUBLISHED_BATCH` (1/1, 1536), `BRIDGE_OUTPUT_TOPIC_CATEGORY` (1/1, 5755904).
- **BENCH2/BENCH4 plan files:** present in evidence folder (`BENCH2_plan_before/after.csv`, `BENCH4_plan_before/after.csv`). I did not open all of them in detail; key numbers above come from `BENCH_TIMINGS.csv` and sample plan files. **NEEDS CONFIRMATION** for exact bytes/partitions summary of BENCH2 and BENCH4 unless you open those plan CSVs.

**NEEDS CONFIRMATION:** The SQL benchmark file says save `EXPLAIN ANALYZE ...` as `BENCHn_analyze_before/after.txt`, but no `.txt` analyze files were found in `docs/phase3/evidence/03_optimization/`; only CSV plans/timings/results were found. Therefore, I cannot provide EXPLAIN ANALYZE text-plan scan nodes/costs beyond the JSON plan summaries and timing CSV.

### Plain-English explanation of why speed changed (or didn't)
- The clustering change did **not** help. BENCH2 and BENCH3, the like-for-like measured statements, got slower (531->570 ms and 789->890 ms execution). BENCH1 and BENCH4 went from 2 ms to 1000/1600 ms execution, but those 2 ms runs were likely result-cache hits invalidated by DDL; optimization report says they are not like-for-like comparisons.
- Why no gain: data volume was still small for Snowflake to benefit, and clustering/rewrite overhead outweighed pruning benefit. The project rolled back clustering keys. (`docs/phase3/OPTIMIZATION_REPORT.md`, `sql/06_facts/03_phase3_clustering.sql`)

### Indexes/optimizations chosen not to create
- **No traditional indexes:** Snowflake manages micro-partitions; B-tree index DDL not used/found.
- **Clustering keys rejected after measurement:** all three tested keys rolled back.
- **Materialized view / dynamic table:** kept as optional manual demos in `sql/07_reporting/02_physical_demos.sql`, not default deploy, because background refresh cost and need were not justified.

## 9. Power BI dashboard

Source: `docs/phase3/POWERBI_SPEC.md`. **No `.pbix`/`.pbit` file found in repository.** This section documents the spec, not a confirmed built PBIX.

### Connection mode
- **Import mode**, not DirectQuery. Why: corpus is ~296k outputs; Import avoids live Snowflake credit burn and keeps slicer/filter behavior fast. (`POWERBI_SPEC.md` section 4.1)

### Page 1 — Executive Overview: KPIs and trend
- **Title:** "Topic landscape and coverage". 
- **KPIs/cards:** `Published Outputs`, `Categorized Share`, `Unclassified Outputs`, `Median Cited By` (with caveat).
- **Trend/main visuals:** clustered column chart (`WORKS` by `CATEGORY_LABEL`, legend `PUBLICATION_YEAR` from `VW_TOPIC_GROWTH`); line chart for coverage over time (`CATEGORY_COVERAGE_RATIO` by `PUBLICATION_YEAR`, legend `PRIMARY_SOURCE_NAME` from `VW_OUTPUT_COVERAGE`); stacked bar by source/output type.
- **Slicers:** publication year, primary source, category (where applicable).

### Page 2 — Detailed Analysis: product, regional, customer segmentation visuals
- The course handout names "product, regional, customer segmentation"; **PaperSonar maps this to research domain** (per `COURSE_MAPPING.md` / spec). 
- **Actual Page 2:** "Citation impact and topic overlap". 
- **Visuals:** citation cohort distribution/summary by category and snapshot date (`VW_CITATION_COHORTS`), top cited outputs/table, topic intersection matrix/visual (`VW_TOPIC_INTERSECTIONS` with `VW_CATEGORY_LABEL`), reportable pair logic.
- **Segmentation equivalent:** by topic/category, publication year, output type, source, snapshot date; overlap gives topic-pair segmentation. No retail "product/region/customer" fields exist.

### Page 3 — Decision Page: recommended decision and evidence
- **Actual Page 3:** "Research community".
- **Visuals:** institution contribution/concentration by category/year (`VW_RESEARCH_COMMUNITY`), top institutions, concentration/share measures; unknown institutions excluded from ranking and flagged.
- **Decision/evidence:** spec and insights recommend cautious, evidence-backed direction choice; e.g. do not rank recent growth as reportable due small denominators, use reportable intersections and concentration caveats. The decision narrative is in `INSIGHTS_REPORT.md`/`INSIGHTS_DECK.pptx` and spec caveats. **NEEDS CONFIRMATION** exact final text of the Power BI Decision Page if PBIX was built separately.

### Measures/DAX, filters, slicers, relationships
- **Relationships:** Import model, one-to-many, single direction, no bidirectional relationships. Two single-direction relationships from `VW_CATEGORY_LABEL` to `VW_TOPIC_INTERSECTIONS` for pair side labels. `VW_RESEARCH_OUTPUT` imported for specific page 2 measures.
- **DAX/measures:** Spec section 8 has complete DAX catalogue (coverage/volume, topic growth, citation cohorts, topic overlap, community, formatting standards). I did not copy all DAX here; see `POWERBI_SPEC.md` section 8.
- **Filters/slicers:** page 1 year/source/category; page 2 snapshot-date single-select (checklist), category/year; page 3 category/year and unknown-institution handling. `IS_COVERAGE_CATEGORY = FALSE` used where appropriate.
- **Simple explanation:** Measures are formulas Power BI calculates on imported data; slicers let users filter; single-direction relationships prevent ambiguous filtering.

## 10. Business insights

From `docs/phase3/INSIGHTS_REPORT.md` and evidence (numbers as reported):

| Finding | Real numbers (from report) | Management decision/recommendation |
|---|---:|---|
| Taxonomy fixed coverage bottleneck | Coverage moved 1.92% -> 74.40%; OpenAlex 98.30%, arXiv 100%, Crossref 35.30%, Zenodo 34.33%. | Trust categorized analysis where coverage is good; treat low-coverage sources as source-metadata limits, not contract failures. |
| Recent growth not reportable | 2023 has 389 works, 2025 has 1,053 works; every growth row trips 30-work suppression. | Do not rank topic growth yet; wait for more recent-year data or widen/refresh corpus. |
| Topic overlap sparse but structured | Only 3 pairs clear 100-parent/5-joint thresholds: `ai-ml × health-sciences` (10 joint, 9.6% of smaller parent), `health-sciences × law` (9, 12.5%), `ai-ml × physics` (9, 0.2%). | Investigate only reportable pairs; sparse result is honest, not a missing chart. |
| Counting method changes ranking | Under fractional allocation ecology overtakes botany and ai-ml falls from 4th to 11th (Q13). | Publish both counting methods; do not make decision from one counting rule alone. |
| Institution concentration can be metadata artifact | One OpenAlex institution id holds 49,203 works (56.9% of institutional credit); physics-2026 top-5 concentration 99.24%. | Do not interpret concentration as real-world dominance without checking identifier/affiliation skew. |
| Open access is high but unknowns exist | Open access 90.42% of known-status outputs; 39,183 outputs unknown status reported separately. | Report OA with known denominator; keep unknowns visible. |

## 11. Likely viva questions with model answers

### OLAP & SQL

1. **Q: What analytical SQL did you actually write?**  
   **A:** We wrote 10 SQL files in `sql/10_analytics/`: `01_topic_growth_share.sql` to `08_sensitivity_and_period.sql` for Q01–Q14, `09_rollup_cube.sql` for OLP1–OLP3, and `10_optimization_benchmark.sql` for BENCH1–BENCH4. All are read-only, `-- Deploy: manual`, and run as `PAPERSONAR_REPORTER`. Each query maps to an evidence CSV in `docs/phase3/evidence/01_queries/` or `02_olap/`/`03_optimization/`. (Source: `sql/10_analytics/*`, `METRIC_CATALOGUE.md`)

2. **Q: What does ROLLUP do in your project?**  
   **A:** In `09_rollup_cube.sql` OLP1, we used `GROUP BY ROLLUP(CATEGORY_KEY, PUBLICATION_YEAR)`. It gives member rows (category+year), a subtotal per category across all years, and one grand total. We also output `GROUPING_ID`, `IS_MEMBER`, `IS_SUBTOTAL`, and `IS_GRAND_TOTAL` so subtotals are not mistaken for real rows. (Source: `sql/10_analytics/09_rollup_cube.sql`)

3. **Q: What does CUBE do in your project?**  
   **A:** In OLP2 we used `GROUP BY CUBE(OUTPUT_TYPE_NAME, PRIMARY_SOURCE_NAME)`. It produces member rows, subtotals per output type, subtotals per source, and a grand total. We used CUBE because type and source have no natural hierarchy and we wanted both directions of totals. (Source: `09_rollup_cube.sql`, `OLAP_NOTES.md`)

4. **Q: Why did you also use GROUPING SETS?**  
   **A:** OLP3 uses `GROUPING SETS` over topic, access status, and publication year. We chose it because we wanted only seven useful aggregation levels, not every possible combination. It makes the report explicit and avoids unnecessary rows. (Source: `09_rollup_cube.sql`, `OLAP_NOTES.md`)

5. **Q: How do you prevent someone from misreading subtotal rows as data rows?**  
   **A:** Every OLAP query returns `GROUPING_ID` and explicit boolean flags like `IS_MEMBER`, `IS_SUBTOTAL`, `IS_GRAND_TOTAL` (and specific subtotal flags in OLP2/OLP3). We also use `GROUPING()` in selections. This makes aggregate rows visible and labeled. (Source: `09_rollup_cube.sql`)

6. **Q: What is one business question your SQL answers?**  
   **A:** Q05 asks which topic intersections have enough evidence to inspect. `03_topic_intersections.sql` self-joins `BRIDGE_OUTPUT_TOPIC_CATEGORY`, counts joint works for unordered pairs, and applies thresholds: at least 100 parent works and 5 joint works. The result prevents us from calling tiny overlaps meaningful. (Source: `03_topic_intersections.sql`, `INSIGHTS_REPORT.md`)

7. **Q: Did you use window functions?**  
   **A:** Yes. For example Q03 uses `ROW_NUMBER() OVER (PARTITION BY snapshot.OUTPUT_SK ORDER BY ...)` to pick the latest snapshot per output; Q02 uses window sums for classified totals; Q08 uses `SUM(...) OVER` and `ROW_NUMBER()` for concentration ranking. We used them because they compute rankings/denominators without losing row context. (Source: `02_citation_impact.sql`, `01_topic_growth_share.sql`, `04_venues_and_institutions.sql`)

### Views & Materialized Views

8. **Q: Which reporting views did you create for Phase 3?**  
   **A:** The main Phase 3 views are `VW_TOPIC_GROWTH`, `VW_OUTPUT_COVERAGE`, `VW_CITATION_COHORTS`, `VW_TOPIC_INTERSECTIONS`, and `VW_RESEARCH_COMMUNITY` in `sql/07_reporting/04_phase3_reporting_views.sql`. We also created `VW_CATEGORY_LABEL` in `05_phase3_view_labels.sql` for BI labeling. All are secure views granted to `PAPERSONAR_REPORTER`. (Source: `04_phase3_reporting_views.sql`, `05_phase3_view_labels.sql`)

9. **Q: Why use views instead of raw SQL in Power BI?**  
   **A:** Views are the BI contract. They already apply the publication filter, define grain, include labels/denominators, and carry caveats. That means Power BI users do not rewrite metric logic differently and accidentally include unpublished or wrongly aggregated data. (Source: `POWERBI_SPEC.md`, `04_phase3_reporting_views.sql`)

10. **Q: What is the grain of `VW_TOPIC_INTERSECTIONS`?**  
    **A:** One row per unordered category pair. It includes `CATEGORY_KEY_A`, `CATEGORY_KEY_B`, `JOINT_WORKS`, parent works, ratio, `IS_REPORTABLE`, and thresholds. This grain matches the pair-level overlap question. (Source: `04_phase3_reporting_views.sql`)

11. **Q: Did you create any materialized view?**  
    **A:** Not as a deployed/default deliverable. `sql/07_reporting/02_physical_demos.sql` defines optional `MV_CITATION_BY_DAY`, but the file says manual only and not applied by default deploy. I found no evidence it was deployed in production. (Source: `02_physical_demos.sql`)

12. **Q: Why didn’t you use a materialized view?**  
    **A:** Suggested justification, verify it fits our project: the current dataset/workload did not prove a need; background refresh would consume trial credits; and our secure views were enough for the Phase 3 reporting contract. A materialized view would be useful if the same heavy aggregation was queried very often by many users. (Source: `02_physical_demos.sql`, `COST_LOG.md` context, `OPTIMIZATION_REPORT.md`)

13. **Q: What is the difference between a view and a materialized view?**  
    **A:** A view is a saved SQL query that runs when queried. A materialized view stores precomputed results physically and can be faster to read, but it needs storage and refresh. In our project, reporting views were used; the materialized view was only an optional demo. (Source: `01_views.sql`, `02_physical_demos.sql`)

### Partitioning

14. **Q: Did you implement partitioning?**  
    **A:** No explicit table partitioning DDL was found. I saw `PARTITION BY` inside window functions, but that is not table partitioning. Snowflake handles micro-partitions automatically. (Source: SQL search, `OPTIMIZATION_REPORT.md`)

15. **Q: Why no explicit partitioning?**  
    **A:** Suggested justification, verify it fits our project: Snowflake already micro-partitions data automatically; our corpus size was manageable; and we focused on measured optimization. We tested clustering instead and rolled it back when it did not help. (Source: `03_phase3_clustering.sql`, `OPTIMIZATION_REPORT.md`)

16. **Q: If the data grew 100x, what would you partition/cluster?**  
    **A:** I would focus on the largest/highest-cost tables, especially `FACT_OUTPUT_RELATION` and maybe `FACT_RESEARCH_OUTPUT`. The project already tested clustering keys `(RELATION_TYPE, OUTPUT_SK)` and `(PUBLICATION_YEAR, SOURCE_NAME)`. At larger scale, I would re-measure before applying. (Source: `03_phase3_clustering.sql`, `OPTIMIZATION_REPORT.md`)

17. **Q: What is partitioning in simple words?**  
    **A:** Partitioning means splitting a big table into smaller physical pieces based on a key, like date or region. The database can then skip pieces not needed by a query. In Snowflake, micro-partitioning is automatic, and clustering can influence pruning. (Source: `OPTIMIZATION_REPORT.md`)

### Indexing & Performance

18. **Q: Did you create indexes?**  
    **A:** I found no `CREATE INDEX` statements in SQL. Instead, we ran a Snowflake clustering-key experiment on three tables and measured it with BENCH1–BENCH4. The clustering keys were rolled back because they did not improve performance. (Source: SQL search, `03_phase3_clustering.sql`, `BENCH_TIMINGS.csv`)

19. **Q: Why no traditional indexes in Snowflake?**  
    **A:** Snowflake usually relies on micro-partitions, pruning, and clustering rather than user-managed B-tree indexes like some row-store databases. So we used the Snowflake-relevant optimization approach: test clustering and measure before/after. (Source: `OPTIMIZATION_REPORT.md`, Snowflake behavior as implied by project design)

20. **Q: What did your optimization benchmark show?**  
    **A:** BENCH2 execution went 531ms to 570ms and BENCH3 went 789ms to 890ms, both worse after clustering. BENCH1 and BENCH4 had 2ms before but those were likely cache hits; after they were 1000ms and 1600ms. Because the measured like-for-like statements got worse, we rolled back. (Source: `BENCH_TIMINGS.csv`, `OPTIMIZATION_REPORT.md`)

21. **Q: Why can a 2ms before run be misleading?**  
    **A:** It can be a result-cache hit, meaning Snowflake reused previous results instead of doing full work again. After DDL like clustering changes, caches can be invalidated. That is why the report treats BENCH1/BENCH4 2ms as not like-for-like. (Source: `OPTIMIZATION_REPORT.md`)

22. **Q: Which query was the heaviest?**  
    **A:** The benchmark identifies BENCH3 (directed topic citation flow, Q11-style) as a large join over `FACT_OUTPUT_RELATION` (~2.6M rows) and BENCH4 as the heaviest reporting view `VW_RESEARCH_COMMUNITY`. BENCH2 is also expensive because it self-joins the category bridge. (Source: `10_optimization_benchmark.sql`, `OPTIMIZATION_REPORT.md`)

23. **Q: Why didn’t you keep the clustering keys anyway?**  
    **A:** Because we measured them and they did not help. Keeping them would add rewrite/maintenance cost without performance benefit at current scale. The project documents the negative result honestly and says to revisit when `FACT_OUTPUT_RELATION` passes about 25M rows. (Source: `03_phase3_clustering.sql`, `OPTIMIZATION_REPORT.md`)

### Power BI

24. **Q: Is there a Power BI PBIX in the repo?**  
    **A:** No `.pbix` or `.pbit` file was found in the repository. The deliverable present is `docs/phase3/POWERBI_SPEC.md`, which gives the three-page build sheet, data contract, relationships, visuals, DAX catalogue, and caveats. (Source: repo search, `POWERBI_SPEC.md`)

25. **Q: What connection mode did your Power BI spec choose?**  
    **A:** Import mode, not DirectQuery. The reason is that the corpus is small enough to import (~296k outputs) and Import avoids live Snowflake credit burn while keeping slicers fast. (Source: `POWERBI_SPEC.md`)

26. **Q: What are the three Power BI pages?**  
    **A:** Page 1 is “Topic landscape and coverage” (executive overview). Page 2 is “Citation impact and topic overlap” (detailed analysis). Page 3 is “Research community” (decision/community view). These map the course’s required page intent to PaperSonar’s research domain. (Source: `POWERBI_SPEC.md`, `COURSE_MAPPING.md`)

27. **Q: How does Power BI avoid wrong aggregations in your design?**  
    **A:** It uses the reporting views as the contract, single-direction one-to-many relationships, no bidirectional relationships, and DAX measures defined in the spec. For example, pair labels come through `VW_CATEGORY_LABEL` with two single-direction relationships. (Source: `POWERBI_SPEC.md` sections 3, 4, 8)

### Business Decision / Phase 1-2 connection

28. **Q: What management decision does your Phase 3 support?**  
    **A:** It supports cautious research-direction decisions. The evidence says: do not rank recent growth because 2023/2025 are too small, focus on reportable intersections and coverage-aware metrics, and be careful with concentration metrics affected by metadata skew. (Source: `INSIGHTS_REPORT.md`)

29. **Q: Why didn’t you claim a “trending topic”?**  
    **A:** Because the recent-year denominators are too small (389 works in 2023, 1,053 in 2025) and every growth row hit the 30-work suppression rule. The project reports “not yet reportable” instead of making an unstable claim. (Source: `INSIGHTS_REPORT.md`, `01_topic_growth_share.sql`)

30. **Q: How does Phase 3 depend on Phase 1 and Phase 2?**  
    **A:** Phase 1 defined business questions, grains, metrics, and suppression rules. Phase 2 built the Snowflake warehouse, ELT, DQ, publication gate, and conformed model. Phase 3 reused those contracts to run analytical SQL, OLAP, reporting views, optimization measurement, and BI/insight deliverables. (Source: `README.md`, `PHASE3_STATUS.md`, `METRIC_CATALOGUE.md`)

31. **Q: Why did your OLAP not use the retail example names from the handout?**  
    **A:** The course handout examples are retail demos; PaperSonar is a research-intelligence project. We mapped the same techniques to our domain: categories/topics instead of products, sources/output types instead of store/channel, and citation/community metrics instead of revenue. (Source: `COURSE_MAPPING.md`, `09_rollup_cube.sql`)

32. **Q: What is one limitation you would honestly tell the instructor?**  
    **A:** The Power BI PBIX file is not in the repo, and clustering optimization was tested but gave no gain so it was rolled back. Also, recent-year growth is not reportable due small denominators, and some sources have metadata coverage limits. I would present these as honest evidence limits, not hide them. (Source: repo search, `OPTIMIZATION_REPORT.md`, `INSIGHTS_REPORT.md`)

## 12. Weak spots & gaps

| Weak spot / gap | Why it matters | Honest answer to give |
|---|---|---|
| No `.pbix`/`.pbit` in repo | Cannot prove dashboard was built from file alone. | “We have a complete Power BI spec (`POWERBI_SPEC.md`) with pages, visuals, DAX, relationships, and caveats; PBIX is not committed here.” |
| No traditional `CREATE INDEX` | Handout asks for indexing; Snowflake differs. | “We did not create B-tree indexes because Snowflake uses micro-partitions. We tested clustering keys as the physical optimization and rolled them back after measurement.” |
| No explicit table partitioning DDL | Handout asks for partitioning. | “No explicit partition DDL; Snowflake micro-partitions automatically. We evaluated clustering/pruning and documented where partitioning/clustering would matter at larger scale.” |
| No deployed materialized view | Handout asks for materialized view. | “`MV_CITATION_BY_DAY` exists only as optional manual demo in `02_physical_demos.sql`, not default deploy. We avoided background refresh cost and had no proven need.” |
| EXPLAIN ANALYZE `.txt` files not found | Harder to show full before/after text plans. | “We have `BENCH_TIMINGS.csv` and `BENCH*_plan_before/after.csv` with JSON plan stats; benchmark SQL mentions analyze txt files, but those txt files are not in evidence folder.” **NEEDS CONFIRMATION** where they were stored. |
| Recent-year growth not reportable | Business question answer is limited. | “That is an honest result: 2023/2025 denominators are too small, so suppression rule fired.” |
| Affiliation metadata skewed/sparse | Institution concentration can be misleading. | “One OpenAlex institution id dominates credit; we disclose it and exclude unknowns from ranking.” |
| Some evidence files not deeply re-opened in this prep | Minor risk of missing a detail. | “I relied on committed reports/SQL and key evidence files; if asked for a specific row-level number, I will open the exact CSV in `docs/phase3/evidence/`.” |

## 13. Quick cheat sheet

### One-line glossary

| Term | One-line meaning |
|---|---|
| **OLAP** | Analyzing data from multiple angles with aggregations like totals, subtotals, and breakdowns. |
| **ROLLUP** | OLAP aggregation along a hierarchy, producing level-by-level subtotals and a grand total. |
| **CUBE** | OLAP aggregation across all combinations of selected dimensions, including subtotals in every direction. |
| **GROUPING SETS** | OLAP syntax where you explicitly list which subtotal combinations you want. |
| **Materialized view** | A saved query whose result is stored physically and refreshed, trading freshness/maintenance for faster reads. |
| **Partitioning** | Splitting large table data into physical chunks by a key so queries can skip irrelevant chunks. |
| **Clustering key (Snowflake)** | A physical ordering hint that can improve micro-partition pruning for common filters. |
| **Index** | A structure that helps find rows faster; in Snowflake we did not use traditional B-tree indexes. |
| **Execution plan** | The database’s step-by-step plan for running a query, showing operations, partitions/bytes, etc. |
| **KPI** | A key performance indicator: a small number that quickly shows status or performance. |
| **Star schema** | A warehouse model with a central fact table connected to dimension tables. |
| **Snowflake schema** | A star-like model where some dimensions are normalized/split further; PaperSonar also uses bridges. |
| **Secure view** | A view that hides underlying definition/details and enforces controlled access. |
| **DQ gate** | Data-quality checks that block publication when critical rules fail. |

### 10 most important numbers/facts to memorize

1. **296,299** canonical published outputs across 5 sources/batches.
2. **74.40%** categorized coverage (from 1.92% before taxonomy v3).
3. **67 categories / 10 domains**, 63 populated.
4. **2,557,842** reference edges; **94,912** induced inside corpus.
5. **14 analytical questions (Q01–Q14)** + **3 OLAP analyses (OLP1–OLP3)** + **4 optimization benchmarks (BENCH1–BENCH4)**.
6. **5 Phase 3 reporting views**: `VW_TOPIC_GROWTH`, `VW_OUTPUT_COVERAGE`, `VW_CITATION_COHORTS`, `VW_TOPIC_INTERSECTIONS`, `VW_RESEARCH_COMMUNITY`.
7. **2023 = 389 works, 2025 = 1,053 works**; growth rows suppressed by 30-work rule.
8. **Only 3 reportable topic pairs** pass 100-parent/5-joint thresholds.
9. **Clustering rolled back**: BENCH2 531->570 ms, BENCH3 789->890 ms execution (worse); BENCH1/BENCH4 2ms before were cache-hit-like.
10. **No PBIX, no deployed materialized view, no explicit partitioning DDL, no B-tree indexes** found; Power BI delivered as spec (`POWERBI_SPEC.md`).
