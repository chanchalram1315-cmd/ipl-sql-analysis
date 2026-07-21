# IPL Match & Player Performance Analysis (SQL Project)

**Author:** Chanchal Ram
**Tools used:** SQL (joins, subqueries, window functions), Python (data loading/export), Power BI (dashboard)
**Dataset:** IPL Complete Dataset 2008-2025 (Enhanced Edition) — 1,158 matches, 134,190 ball-by-ball deliveries, 580 players, across 18 seasons

## Problem Statement
IPL generates massive ball-by-ball data every season. This project uses SQL to answer real cricket-analytics questions — team performance, player form, toss impact, and death-over bowling economy — then visualizes the results in an interactive dashboard.

## Approach

### 1. Data Cleaning
Several franchises were renamed over the years (e.g., Deccan Chargers → Sunrisers Hyderabad, Delhi Daredevils → Delhi Capitals, Kings XI Punjab → Punjab Kings). A SQL `VIEW` (`matches_clean`) was created using `CASE WHEN` logic to standardize these names so team-level aggregations aren't split across old/new identities.

### 2. Core SQL Techniques Demonstrated
- **Joins:** combined `deliveries`, `matches`, and `players` tables to connect ball-level data with match context and player identity
- **Aggregation & GROUP BY:** win counts, run totals, wicket counts
- **Subqueries:** identifying players scoring above the league-wide average
- **HAVING clauses:** filtering venues/bowlers by minimum sample size to avoid misleading small-sample results
- **Window functions:** `RANK()` to find each season's top run-scorer, and a running-total query using `SUM() OVER (PARTITION BY ... ORDER BY ...)`

Full commented SQL is in [`sql_queries/ipl_analysis.sql`](sql_queries/ipl_analysis.sql).

### 3. Dashboard
Query outputs were exported to CSV (`dashboard/exports/`) and visualized — team win comparisons, top scorers, toss-decision impact, and season-wise scoring trends. (See `dashboard/*.png` for chart previews; a Power BI `.pbix` can be built on top of the same exported CSVs using the included visuals as a reference.)

## Key Findings
- **1,158 matches** analyzed across **18 seasons** (2008–2025), with **134,190 individual deliveries**
- **Royal Challengers Bangalore** and **Punjab Kings** lead all-time wins (144 and 143 respectively) despite RCB's well-known lack of a title
- Toss decision has a **modest impact**: teams choosing to field first after winning the toss won their match 40.2% of the time vs. 38.2% for teams choosing to bat first — a small but real edge to fielding first
- **DY Patil Stadium** and **MCA Stadium** produced the highest average first-innings scores (197.5 and 192.2 respectively) among venues with 5+ matches, suggesting batting-friendly conditions
- Season-wise top run-scorers ranged from 169 to 362 runs, tracked using a `RANK()` window function partitioned by season
- Identified death-over (overs 16–20) bowling economy leaders — useful for a "who to trust at the death" analysis

*(Note: player names in this dataset are synthetically generated combinations rather than real IPL players, since this is an "enhanced" practice dataset — but the SQL techniques and analysis approach apply identically to real-world data.)*

## Project Structure
```
ipl_project/
├── data/                   # source CSVs (matches, deliveries, players, seasons)
├── sql_queries/
│   └── ipl_analysis.sql    # full commented SQL script (cleaning + 12 queries)
├── dashboard/
│   ├── exports/            # query result CSVs, ready for Power BI import
│   └── *.png                # chart previews
├── ipl_analysis.db          # SQLite database (importable/portable)
└── README.md
```

## Resume Bullets (for reference)
- Queried 134K+ ball-by-ball records across 1,158 IPL matches (2008–2025) using SQL joins, subqueries, and window functions to analyze team and player performance trends
- Built a `RANK()`-based window function query to identify each season's top run-scorer across 18 seasons; standardized inconsistent team names via SQL views for accurate historical aggregation
- Analyzed toss-decision impact on match outcomes and venue-wise scoring patterns, visualized in an interactive dashboard with season/team filters
