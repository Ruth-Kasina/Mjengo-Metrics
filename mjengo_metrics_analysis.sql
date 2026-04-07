-- ============================================================
--  Mjengo Metrics — Construction Cost & Resource Analysis
--  Author  : Ruth Kasina
--  Tool    : MySQL / PostgreSQL compatible
--  Dataset : 30 commercial construction projects (Kenya)
--  Purpose : Analyse construction costs, material usage,
--            budget adherence, labour spend, and cost overruns
--            to help contractors optimise resource allocation.
-- ============================================================


-- ============================================================
-- SECTION 0 : DATABASE & TABLE SETUP
-- ============================================================

CREATE DATABASE IF NOT EXISTS mjengo_metrics;
USE mjengo_metrics;

DROP TABLE IF EXISTS cost_breakdown;
DROP TABLE IF EXISTS projects;

CREATE TABLE projects (
    project_id          VARCHAR(10)     PRIMARY KEY,
    project_name        VARCHAR(100)    NOT NULL,
    location            VARCHAR(80),
    project_type        VARCHAR(50),
    contractor          VARCHAR(80),
    start_date          DATE,
    planned_end_date    DATE,
    actual_end_date     DATE,
    budget_kes          BIGINT          NOT NULL,
    actual_cost_kes     BIGINT          NOT NULL,
    cost_variance_kes   BIGINT,
    cost_overrun_pct    DECIMAL(5,1),
    timeline_status     VARCHAR(20),
    project_status      VARCHAR(20)
);

CREATE TABLE cost_breakdown (
    record_id           VARCHAR(10)     PRIMARY KEY,
    project_id          VARCHAR(10)     NOT NULL,
    project_name        VARCHAR(100),
    cost_category       VARCHAR(30)     NOT NULL,   -- Materials, Labour, Equipment, Overhead
    sub_category        VARCHAR(50)     NOT NULL,
    supplier_vendor     VARCHAR(80),
    quantity            DECIMAL(10,2),
    unit                VARCHAR(20),
    unit_cost_kes       DECIMAL(12,2),
    total_cost_kes      DECIMAL(14,2),
    FOREIGN KEY (project_id) REFERENCES projects(project_id)
);

-- NOTE: Import data from Mjengo_Metrics_Dataset.xlsx
--       (Project_Master → projects, Cost_Breakdown → cost_breakdown)
--       before running sections 1–7.


-- ============================================================
-- SECTION 1 : DATA EXPLORATION & QUALITY CHECKS
-- ============================================================

-- 1.1  Project portfolio overview
SELECT
    COUNT(*)                                        AS total_projects,
    COUNT(DISTINCT project_type)                    AS project_types,
    COUNT(DISTINCT contractor)                      AS contractors,
    SUM(budget_kes)                                 AS total_budgeted_kes,
    SUM(actual_cost_kes)                            AS total_actual_kes,
    SUM(actual_cost_kes) - SUM(budget_kes)          AS total_variance_kes,
    ROUND((SUM(actual_cost_kes) - SUM(budget_kes))
          * 100.0 / SUM(budget_kes), 1)             AS portfolio_overrun_pct,
    SUM(CASE WHEN project_status = 'Completed'
             THEN 1 ELSE 0 END)                     AS completed_projects,
    SUM(CASE WHEN project_status = 'In Progress'
             THEN 1 ELSE 0 END)                     AS active_projects
FROM projects;

-- 1.2  Check for NULLs
SELECT
    SUM(CASE WHEN project_id      IS NULL THEN 1 ELSE 0 END) AS null_id,
    SUM(CASE WHEN budget_kes      IS NULL THEN 1 ELSE 0 END) AS null_budget,
    SUM(CASE WHEN actual_cost_kes IS NULL THEN 1 ELSE 0 END) AS null_actual,
    SUM(CASE WHEN contractor      IS NULL THEN 1 ELSE 0 END) AS null_contractor
FROM projects;

-- 1.3  Projects with missing actual end dates (still active)
SELECT project_id, project_name, project_type, start_date,
       planned_end_date, project_status
FROM   projects
WHERE  actual_end_date IS NULL OR actual_end_date = 'In Progress'
ORDER BY planned_end_date;


-- ============================================================
-- SECTION 2 : BUDGET vs ACTUAL SPEND
-- ============================================================

-- 2.1  Budget vs actual by project — sorted by worst overrun
SELECT
    project_id,
    project_name,
    project_type,
    FORMAT(budget_kes, 0)                           AS budget_kes,
    FORMAT(actual_cost_kes, 0)                      AS actual_cost_kes,
    FORMAT(cost_variance_kes, 0)                    AS variance_kes,
    cost_overrun_pct,
    CASE
        WHEN cost_overrun_pct > 25  THEN 'Critical Overrun'
        WHEN cost_overrun_pct > 10  THEN 'Moderate Overrun'
        WHEN cost_overrun_pct > 0   THEN 'Minor Overrun'
        ELSE                             'Under Budget'
    END                                             AS overrun_category
FROM projects
ORDER BY cost_overrun_pct DESC;

-- 2.2  Summary: how many projects fall in each overrun category?
SELECT
    CASE
        WHEN cost_overrun_pct > 25  THEN 'Critical Overrun (>25%)'
        WHEN cost_overrun_pct > 10  THEN 'Moderate Overrun (10–25%)'
        WHEN cost_overrun_pct > 0   THEN 'Minor Overrun (0–10%)'
        ELSE                             'Under Budget'
    END                                             AS overrun_category,
    COUNT(*)                                        AS projects,
    ROUND(AVG(cost_overrun_pct), 1)                AS avg_overrun_pct,
    SUM(cost_variance_kes)                          AS total_extra_spend_kes
FROM projects
GROUP BY overrun_category
ORDER BY AVG(cost_overrun_pct) DESC;

-- 2.3  Average overrun by project type
SELECT
    project_type,
    COUNT(*)                                        AS projects,
    ROUND(AVG(budget_kes), 0)                       AS avg_budget_kes,
    ROUND(AVG(actual_cost_kes), 0)                  AS avg_actual_kes,
    ROUND(AVG(cost_overrun_pct), 1)                 AS avg_overrun_pct,
    SUM(cost_variance_kes)                          AS total_variance_kes
FROM projects
GROUP BY project_type
ORDER BY avg_overrun_pct DESC;


-- ============================================================
-- SECTION 3 : MATERIAL COST ANALYSIS
-- ============================================================

-- 3.1  Total spend by cost category across all projects
SELECT
    cost_category,
    COUNT(*)                                        AS line_items,
    ROUND(SUM(total_cost_kes), 0)                   AS total_spend_kes,
    ROUND(SUM(total_cost_kes) * 100.0 /
          SUM(SUM(total_cost_kes)) OVER(), 1)       AS pct_of_total_spend
FROM cost_breakdown
GROUP BY cost_category
ORDER BY total_spend_kes DESC;

-- 3.2  Top 10 most expensive material sub-categories
SELECT
    sub_category,
    cost_category,
    COUNT(*)                                        AS records,
    ROUND(SUM(total_cost_kes), 0)                   AS total_spend_kes,
    ROUND(AVG(unit_cost_kes), 0)                    AS avg_unit_cost_kes
FROM cost_breakdown
WHERE cost_category = 'Materials'
GROUP BY sub_category, cost_category
ORDER BY total_spend_kes DESC
LIMIT 10;

-- 3.3  Material cost per project — which projects spent most on materials?
SELECT
    cb.project_id,
    cb.project_name,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Materials'
                   THEN cb.total_cost_kes ELSE 0 END), 0) AS materials_spend_kes,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Labour'
                   THEN cb.total_cost_kes ELSE 0 END), 0) AS labour_spend_kes,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Equipment'
                   THEN cb.total_cost_kes ELSE 0 END), 0) AS equipment_spend_kes,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Overhead'
                   THEN cb.total_cost_kes ELSE 0 END), 0) AS overhead_spend_kes,
    ROUND(SUM(cb.total_cost_kes), 0)                AS total_recorded_spend_kes
FROM cost_breakdown cb
GROUP BY cb.project_id, cb.project_name
ORDER BY materials_spend_kes DESC;

-- 3.4  Supplier spend analysis — which vendors receive most?
SELECT
    supplier_vendor,
    COUNT(DISTINCT project_id)                      AS projects_supplied,
    COUNT(*)                                        AS line_items,
    ROUND(SUM(total_cost_kes), 0)                   AS total_spend_kes,
    ROUND(AVG(total_cost_kes), 0)                   AS avg_per_order_kes
FROM cost_breakdown
GROUP BY supplier_vendor
ORDER BY total_spend_kes DESC;


-- ============================================================
-- SECTION 4 : LABOUR COST ANALYSIS
-- ============================================================

-- 4.1  Labour cost breakdown by role
SELECT
    sub_category                                    AS labour_role,
    COUNT(*)                                        AS records,
    ROUND(SUM(quantity), 0)                         AS total_days_worked,
    ROUND(AVG(unit_cost_kes), 0)                    AS avg_daily_rate_kes,
    ROUND(SUM(total_cost_kes), 0)                   AS total_labour_cost_kes
FROM cost_breakdown
WHERE cost_category = 'Labour'
GROUP BY sub_category
ORDER BY total_labour_cost_kes DESC;

-- 4.2  Labour as % of total project cost
SELECT
    p.project_id,
    p.project_name,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Labour'
                   THEN cb.total_cost_kes ELSE 0 END), 0)   AS labour_cost_kes,
    p.actual_cost_kes,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Labour'
                   THEN cb.total_cost_kes ELSE 0 END)
          * 100.0 / p.actual_cost_kes, 1)                   AS labour_pct_of_total
FROM projects p
LEFT JOIN cost_breakdown cb ON p.project_id = cb.project_id
GROUP BY p.project_id, p.project_name, p.actual_cost_kes
ORDER BY labour_pct_of_total DESC;


-- ============================================================
-- SECTION 5 : PROJECT TIMELINE ANALYSIS
-- ============================================================

-- 5.1  On-time vs delayed breakdown
SELECT
    timeline_status,
    COUNT(*)                                        AS projects,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_share,
    ROUND(AVG(cost_overrun_pct), 1)                AS avg_cost_overrun_pct
FROM projects
WHERE project_status = 'Completed'
GROUP BY timeline_status;

-- 5.2  Do delayed projects cost more?
SELECT
    timeline_status,
    ROUND(AVG(budget_kes), 0)                       AS avg_budget_kes,
    ROUND(AVG(actual_cost_kes), 0)                  AS avg_actual_kes,
    ROUND(AVG(cost_overrun_pct), 1)                 AS avg_overrun_pct,
    COUNT(*)                                        AS projects
FROM projects
WHERE project_status = 'Completed'
GROUP BY timeline_status;

-- 5.3  Average project duration planned vs actual
SELECT
    project_type,
    ROUND(AVG(DATEDIFF(planned_end_date, start_date)), 0)   AS avg_planned_days,
    ROUND(AVG(DATEDIFF(actual_end_date, start_date)), 0)    AS avg_actual_days,
    ROUND(AVG(DATEDIFF(actual_end_date, planned_end_date)), 0) AS avg_delay_days
FROM projects
WHERE project_status = 'Completed'
  AND actual_end_date NOT IN ('In Progress')
GROUP BY project_type
ORDER BY avg_delay_days DESC;


-- ============================================================
-- SECTION 6 : COST OVERRUN DEEP DIVE
-- ============================================================

-- 6.1  Worst overrun projects — full profile
SELECT
    project_id, project_name, project_type, contractor,
    FORMAT(budget_kes, 0)               AS budget_kes,
    FORMAT(actual_cost_kes, 0)          AS actual_cost_kes,
    FORMAT(cost_variance_kes, 0)        AS extra_spend_kes,
    cost_overrun_pct,
    timeline_status,
    project_status
FROM projects
WHERE cost_overrun_pct > 20
ORDER BY cost_overrun_pct DESC;

-- 6.2  Contractor performance — who stays on budget?
SELECT
    contractor,
    COUNT(*)                                        AS projects_handled,
    ROUND(AVG(cost_overrun_pct), 1)                AS avg_overrun_pct,
    SUM(CASE WHEN cost_overrun_pct > 15
             THEN 1 ELSE 0 END)                    AS projects_over_15pct,
    ROUND(AVG(budget_kes), 0)                       AS avg_project_budget_kes,
    SUM(cost_variance_kes)                          AS total_extra_spend_kes
FROM projects
GROUP BY contractor
ORDER BY avg_overrun_pct DESC;

-- 6.3  Cost overrun vs project size (budget brackets)
SELECT
    CASE
        WHEN budget_kes < 20000000  THEN 'Small (<20M KES)'
        WHEN budget_kes < 50000000  THEN 'Medium (20M–50M KES)'
        ELSE                             'Large (>50M KES)'
    END                                             AS project_size,
    COUNT(*)                                        AS projects,
    ROUND(AVG(cost_overrun_pct), 1)                AS avg_overrun_pct,
    SUM(CASE WHEN timeline_status = 'Delayed'
             THEN 1 ELSE 0 END)                    AS delayed_count
FROM projects
GROUP BY project_size
ORDER BY AVG(budget_kes);


-- ============================================================
-- SECTION 7 : SUMMARY VIEWS FOR REPORTING
-- ============================================================

-- 7.1  Executive summary view
CREATE OR REPLACE VIEW vw_project_executive_summary AS
SELECT
    p.project_id,
    p.project_name,
    p.project_type,
    p.contractor,
    p.budget_kes,
    p.actual_cost_kes,
    p.cost_overrun_pct,
    p.timeline_status,
    p.project_status,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Materials'
                   THEN cb.total_cost_kes ELSE 0 END), 0)   AS materials_kes,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Labour'
                   THEN cb.total_cost_kes ELSE 0 END), 0)   AS labour_kes,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Equipment'
                   THEN cb.total_cost_kes ELSE 0 END), 0)   AS equipment_kes,
    ROUND(SUM(CASE WHEN cb.cost_category = 'Overhead'
                   THEN cb.total_cost_kes ELSE 0 END), 0)   AS overhead_kes
FROM projects p
LEFT JOIN cost_breakdown cb ON p.project_id = cb.project_id
GROUP BY p.project_id, p.project_name, p.project_type, p.contractor,
         p.budget_kes, p.actual_cost_kes, p.cost_overrun_pct,
         p.timeline_status, p.project_status;

SELECT * FROM vw_project_executive_summary
ORDER BY cost_overrun_pct DESC;
