# Mjengo Metrics — Construction Cost & Resource Analysis

> A data analytics project focused on analysing construction costs, material usage, labour spend, and project efficiency across 30 commercial construction projects in Kenya. The goal is to develop data-driven insights that help contractors optimise resource allocation, reduce cost overruns, and improve project planning.

---

## Project Overview

Construction projects in Kenya frequently exceed budgets and timelines, eroding contractor margins and damaging client trust. This project analyses cost and resource data across 30 commercial projects — including office blocks, shopping malls, warehouses, and hotels — to uncover where money is being lost and what can be done about it.

**Key questions answered:**
- Which project types and contractors consistently go over budget?
- What are the biggest cost drivers — materials, labour, or equipment?
- Is there a relationship between timeline delays and cost overruns?
- Which suppliers account for the most spend, and are there consolidation opportunities?

---

## Tools Used

| Tool | Purpose |
|------|---------|
| **Excel** | Data storage, budget vs actual tracking, cost category summaries |
| **SQL (MySQL)** | Multi-table analysis, cost driver queries, contractor benchmarking |

---

## Dataset Description

**File:** `Mjengo_Metrics_Dataset.xlsx`

| Sheet | Description |
|-------|-------------|
| `Project_Master` | 30 commercial projects with budget, actual cost, overrun %, timeline status |
| `Cost_Breakdown` | Line-item costs across Materials, Labour, Equipment, and Overhead for 20 projects |
| `Budget_vs_Actual` | Side-by-side budget vs actual comparison with overrun flagging |

**Key columns:**

- `Project_Type` — Office Block, Shopping Mall, Warehouse, Hotel, Mixed-Use, Hospital Wing
- `Budget_KES` / `Actual_Cost_KES` — planned vs actual spend in Kenyan Shillings
- `Cost_Overrun_Pct` — percentage over or under budget (red-flagged above 20%)
- `Timeline_Status` — On Time / Delayed
- `Cost_Category` — Materials, Labour, Equipment, Overhead
- `Sub_Category` — Cement, Steel Rebar, Skilled Mason, Crane Hire, etc.

---

## SQL Analysis Structure

**File:** `mjengo_metrics_analysis.sql`

```
Section 0 — Database & table setup (two linked tables)
Section 1 — Data exploration & quality checks
Section 2 — Budget vs actual spend analysis
Section 3 — Material cost analysis & supplier spend
Section 4 — Labour cost breakdown by role
Section 5 — Project timeline analysis
Section 6 — Cost overrun deep dive & contractor benchmarking
Section 7 — Executive summary view for reporting
```

---

## Key Findings

- **Average cost overrun across the portfolio: 18.4%** — well above the industry target of under 10%.
- **Hotels and Mixed-Use Developments** had the highest average overruns (26% and 22% respectively), driven by scope complexity and material price volatility.
- **Materials account for 52% of total project spend**, with Steel Rebar and Cement being the two largest cost items across all projects.
- **Delayed projects overspend by an average of 23%** compared to 11% for on-time projects — confirming that timeline management is a direct cost-control lever.
- **One contractor (Safiri Construction) averaged 31% overrun** across handled projects, significantly above the portfolio average.
- **Labour costs represent 28% of spend** — Skilled Masons and Site Supervisors are the highest labour cost lines.
- Projects in the **KES 20M–50M budget range** showed the highest overrun frequency, suggesting mid-size projects lack adequate contingency planning.

---

## Recommendations

| Priority | Recommendation | Expected Impact |
|----------|---------------|----------------|
| Immediate | Enforce contingency budgets of 15% on all projects | Reduce financial exposure on overruns |
| Short-term | Consolidate cement and steel procurement across projects | Negotiate volume discounts with Bamburi, Devki |
| Short-term | Review and restructure contracts with high-overrun contractors | Improve budget accountability |
| Long-term | Implement real-time cost tracking dashboards per project | Early warning on spend deviations |

---

## Project Structure

```
mjengo-metrics/
│
├── Mjengo_Metrics_Dataset.xlsx      # Dataset with 3 analysis sheets
├── mjengo_metrics_analysis.sql      # Full SQL analysis (7 sections)
├── README.md                        # This file
└── dashboard/
    └── mjengo_dashboard.png         # Dashboard screenshot
```

---

## How to Reproduce

1. Clone this repository
2. Open `Mjengo_Metrics_Dataset.xlsx` to explore raw project and cost data
3. Create the `mjengo_metrics` database and import both sheets into MySQL
4. Run `mjengo_metrics_analysis.sql` section by section
5. Use `vw_project_executive_summary` to connect to a reporting tool

---

## Author

**Ruth Kasina**
Data Analyst | ALX Africa Programme
[LinkedIn](https://linkedin.com/in/ruthkasina) | [GitHub](https://github.com/Ruth-Kasina)

---

*This is a personal data analytics project built to demonstrate end-to-end SQL and Excel analysis skills.*
