# PaperSonar Power BI dashboard

Native Power BI Desktop project imported from the user-saved Desktop version.
The three pages cover topic landscape and coverage, citation impact and topic
overlap, and research community. Report definitions are PBIR; the semantic
model is TMDL, with the supported `Report Measures` table name.

## Open and refresh

1. Export the seven views named below from `PAPERSONAR.PROJECT_REPORTING` as
   complete CSV files with headers. Keep the view name as each filename.
2. Place them in this project's `Data` folder and run `OPEN_POWERBI.cmd`.
   Alternatively, run `Prepare_Project.ps1 -DataFolder "<your export folder>"`.
3. In Power BI Desktop, Refresh / Apply changes, then Save.

Required files: `VW_TOPIC_GROWTH.csv`, `VW_OUTPUT_COVERAGE.csv`,
`VW_CITATION_COHORTS.csv`, `VW_TOPIC_INTERSECTIONS.csv`,
`VW_RESEARCH_COMMUNITY.csv`, `VW_CATEGORY_LABEL.csv`, and
`VW_RESEARCH_OUTPUT.csv`.

The launcher sets the required `DataFolder` parameter locally; no machine path
or credential is committed. Data refresh uses local CSVs and does not query
Snowflake. Source CSV exports, PBIX files, `.pbi` caches and local settings are
excluded from Git. The six small lookup CSVs are the saved dashboard's slicer
lookups; regenerate them alongside newer exports when years, sources, output
types, category labels or snapshot dates change.

See [the Power BI specification](../POWERBI_SPEC.md) for the reporting contract.
Native project import does not claim new Snowflake acceptance results, corpus
counts, screenshots, or a newly verified Desktop refresh.
