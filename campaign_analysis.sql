/* ============================================================
   PROJECT:    Bank Direct Marketing — Campaign Performance Analysis
   ROLE FIT:   Associate Campaign Insights Analyst — Vericast
   AUTHOR:     Derya Surek  |  linkedin.com/in/derya-surek
   DATE:       April 2026
   ------------------------------------------------------------
   DATASET:    UCI Bank Marketing (Portuguese bank, 11,162 customers)
   TABLE:      bank
   GOAL:       Identify conversion drivers, channel performance,
               and frequency effectiveness in a direct marketing
               campaign — translated into executive recommendations
               with a synthetic ROAS layer.
   ------------------------------------------------------------
   STRUCTURE:
     PHASE 1 — Exploration & Sanity Checks (Q1–Q4)
     PHASE 2 — Core Campaign Analytics (Q5–Q10)
     PHASE 3 — Storytelling & ROI Layer (Q11–Q15)
   ============================================================ */


-- ============================================================
-- PHASE 1 — EXPLORATION & SANITY CHECKS
-- ============================================================


-- Q1: Baseline conversion rate
SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) AS subscribed,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM bank;

/* INSIGHT (Q1):
   Baseline conversion = 47.38% (5,289 of 11,162). This is the
   *balanced* version of the dataset; production-grade direct
   marketing typically converts at 5–15%. Treated here as a
   relative benchmark for measuring segment lift, not as an
   absolute rate to project externally.
*/


-- Q2: Customer demographic profile
SELECT
    job,
    COUNT(*) AS customer_count,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM bank), 2) AS pct_of_total,
    ROUND(AVG(age), 1) AS avg_age,
    ROUND(AVG(balance), 0) AS avg_balance
FROM bank
GROUP BY job
ORDER BY customer_count DESC;

/* INSIGHT (Q2):
   Top 4 jobs (management, blue-collar, technician, admin) make up
   ~70% of the audience. Audience skews working-age (avg 39-40).
   Retired (n=778, 7%) is small but carries avg balance 2,417 —
   well above the audience-wide average — flagging a high-value,
   under-indexed segment to revisit in Phase 2.
*/


-- Q3: Contact channel distribution
SELECT
    contact AS channel,
    COUNT(*) AS contacts_made,
    SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) AS conversions,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM bank
GROUP BY contact
ORDER BY contacts_made DESC;

/* INSIGHT (Q3):
   Cellular (54.3%) and telephone (50.4%) convert at similar rates.
   "Unknown" channel (n=2,346, 21% of audience) converts at 22.6% —
   less than half the cellular rate. This is most likely a tracking /
   attribution gap rather than a real channel. Resolving it could
   surface real performance and free up budget.
*/


-- Q4: Monthly contact volume + conversion pattern
SELECT
    month,
    COUNT(*) AS contacts_made,
    SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) AS conversions,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM bank
GROUP BY month
ORDER BY contacts_made DESC;

/* INSIGHT (Q4):
   Classic effort/yield mismatch.
   - Highest-volume months: May (2,824 → 32.8%), Aug (1,519 → 45.3%),
     Jul (1,514 → 41.4%)
   - Highest-converting months: Mar (89.9%), Dec (90.9%),
     Sep (84.3%), Oct (82.4%) — all low-volume.
   The bank concentrates effort on the lowest-yielding months.
   Sample sizes in high-converting months are smaller, but the
   ~3x gap is too wide to be noise.
*/


-- ============================================================
-- PHASE 2 — CORE CAMPAIGN ANALYTICS
-- ============================================================


-- Q5: Frequency effectiveness — does more contact = more conversion?
SELECT
    campaign AS num_contacts,
    COUNT(*) AS customer_count,
    SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) AS conversions,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM bank
GROUP BY campaign
HAVING COUNT(*) >= 30
ORDER BY campaign;

/* INSIGHT (Q5):
   Marketing fatigue is immediate and severe.
   - 1 contact: 53.4% (above baseline)
   - 4 contacts: 41.1% (below baseline)
   - 8 contacts: 25%
   Each marginal contact past the 4th destroys value rather than
   creating it — a clean negative-incrementality signal.
   Recommendation: cap contact frequency at 4 and reallocate
   freed agent capacity to higher-yield audiences.
*/


-- Q6: Job × Education conversion matrix
SELECT
    job,
    education,
    COUNT(*) AS customer_count,
    SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) AS conversions,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM bank
GROUP BY job, education
HAVING COUNT(*) >= 50
ORDER BY conversion_rate_pct DESC;

/* INSIGHT (Q6):
   - Top performers: student × secondary (79.9%), retired × tertiary
     (72.1%), retired × secondary (65.9%), retired × primary (64.3%).
   - Retired customers convert above 64% across ALL education levels
     — a robust, education-independent signal.
   - Largest high-value pocket: management × tertiary (n=2,178,
     52.1%) — both above baseline AND high volume.
   - Worst performer: blue-collar × primary (n=694, 31.4%) —
     a large segment converting 16 points below baseline.
   This matrix is the heart of the budget-reallocation case.
*/


-- Q7: Age cohort analysis
SELECT
    CASE
        WHEN age < 30 THEN '1. Under 30'
        WHEN age BETWEEN 30 AND 44 THEN '2. 30-44'
        WHEN age BETWEEN 45 AND 59 THEN '3. 45-59'
        ELSE '4. 60+'
    END AS age_cohort,
    COUNT(*) AS customer_count,
    SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) AS conversions,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct,
    ROUND(AVG(balance), 0) AS avg_balance
FROM bank
GROUP BY age_cohort
ORDER BY age_cohort;

/* INSIGHT (Q7):
   Bimodal (U-shaped) age pattern:
   - Under 30: 59.8% conv | balance 1,172
   - 30-44: 42.9% conv (largest cohort, n=5,725, lowest yield)
   - 45-59: 42.0% conv
   - 60+: 76.9% conv | balance 2,721
   The 60+ cohort delivers ~1.8x baseline conversion AND ~2x
   the average balance, but represents only 7% of total audience.
   Strongest single-variable case for budget reallocation.
*/


-- Q8: Balance tier × conversion
SELECT
    CASE
        WHEN balance < 0 THEN '1. Negative'
        WHEN balance BETWEEN 0 AND 999 THEN '2. Low (0-999)'
        WHEN balance BETWEEN 1000 AND 4999 THEN '3. Mid (1k-5k)'
        WHEN balance BETWEEN 5000 AND 19999 THEN '4. High (5k-20k)'
        ELSE '5. Premium (20k+)'
    END AS balance_tier,
    COUNT(*) AS customer_count,
    SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) AS conversions,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM bank
GROUP BY balance_tier
ORDER BY balance_tier;

/* INSIGHT (Q8):
   - Negative balance: 30.5% (worst — likely overdrawn customers
     with no spare capital for term deposits)
   - Low to High: monotonic increase (44% → 55% → 58%)
   - Premium (20k+): 50.9% — slight dip vs High tier
   The Premium dip is plausibly a "wealth management already
   served" effect. Sample n=57 small — flag, don't conclude.
*/


-- Q9: Retargeting power — does prior campaign success matter?
SELECT
    poutcome AS previous_outcome,
    COUNT(*) AS customer_count,
    SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) AS conversions,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM bank
GROUP BY poutcome
ORDER BY conversion_rate_pct DESC;

/* INSIGHT (Q9):
   Retargeting prior converters is the highest-leverage tactic
   in the dataset.
   - Past success: 91.3% conversion (n=1,071)
   - Past failure: 50.3%
   - Unknown / cold list: 40.7% (n=8,326 = 75% of audience)
   Past converters convert at 2.24x the cold list rate.
   Even past failures outperform cold contacts (familiarity effect).
   Yet 75% of effort goes to cold prospects — clear case for
   retargeting-first budget allocation.
*/


-- Q10: Engagement proxy — call duration vs conversion
SELECT
    CASE
        WHEN duration < 60 THEN '1. < 1 min'
        WHEN duration BETWEEN 60 AND 179 THEN '2. 1-3 min'
        WHEN duration BETWEEN 180 AND 359 THEN '3. 3-6 min'
        WHEN duration BETWEEN 360 AND 599 THEN '4. 6-10 min'
        ELSE '5. 10+ min'
    END AS call_duration_bucket,
    COUNT(*) AS calls,
    SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) AS conversions,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM bank
GROUP BY call_duration_bucket
ORDER BY call_duration_bucket;

/* INSIGHT (Q10):
   The relationship looks monotonic and irresistible:
   <1 min → 1.3%, 10+ min → 85.1%. But this is the duration trap.
   Long calls do not CAUSE conversion — interested customers stay
   on the line, which produces both the long call AND the conversion.
   Duration is a downstream signal of interest, not a lever to pull.
   Wrong takeaway: "make agents talk longer."
   Right takeaway: filter audiences who hang up under 1 minute
   (n=715, 1.3% conversion) — they consume agent time without
   conversion potential.
*/


-- ============================================================
-- PHASE 3 — STORYTELLING & ROI LAYER
-- ============================================================
--
-- METHODOLOGY: SYNTHETIC SPEND ASSUMPTIONS
-- The UCI Bank Marketing dataset does not include spend or
-- revenue figures. To translate the analytical findings from
-- Phases 1–2 into business impact, the following synthetic
-- assumptions are introduced, based on commonly cited industry
-- benchmarks for outbound telemarketing in retail banking.
--
-- These assumptions are clearly synthetic; absolute ROAS figures
-- should be read as relative comparisons between segments,
-- not as production estimates.
--
--   Cost per contact attempt:        $5  (labor + infrastructure)
--   Revenue per term-deposit signup: $500 (assumed annual LTV)
--   Total spend per customer = 5 × campaign (contacts in this run)
--   Revenue per customer     = 500 if deposit = 'yes', else 0
--
-- ROAS = Revenue / Spend. > 1.0 = profitable; < 1.0 = loss.
-- ============================================================


-- Q11: Overall campaign economics
SELECT
    SUM(5.0 * campaign) AS total_spend_usd,
    SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) AS total_revenue_usd,
    SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) - SUM(5.0 * campaign) AS net_profit_usd,
    ROUND(
        SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) * 1.0 /
        NULLIF(SUM(5.0 * campaign), 0),
    2) AS roas
FROM bank;

/* INSIGHT (Q11):
   Total spend: $139,995  |  Total revenue: $2,644,500
   Net profit: $2,504,505 |  Blended ROAS: 18.89x
   Strong aggregate, but this number conceals a wide spread
   between top and bottom segments (see Q13/Q15). The headline
   for the memo is not the 18.9x — it is the SPREAD inside it.
*/


-- Q12: ROAS by contact frequency — pricing the diminishing returns
SELECT
    campaign AS num_contacts,
    COUNT(*) AS customer_count,
    SUM(5.0 * campaign) AS spend_usd,
    SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) AS revenue_usd,
    SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) - SUM(5.0 * campaign) AS net_profit_usd,
    ROUND(
        SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) * 1.0 /
        NULLIF(SUM(5.0 * campaign), 0),
    2) AS roas
FROM bank
GROUP BY campaign
HAVING COUNT(*) >= 30
ORDER BY campaign;

/* INSIGHT (Q12):
   ROAS by contact count:
     1 contact:  53.38   (peak)
     2:          23.13   (-57% vs prior)
     3:          15.59
     4:          10.28
     5:          7.35
     8:          3.13
     13:         1.54    (near breakeven)
   Every contact is technically profitable (ROAS > 1), but the
   honest framing is OPPORTUNITY COST: $5 spent on a 13th
   contact returns $1.54 — the same $5 spent on a fresh first
   contact returns $53.38. Capping at 4 contacts redirects
   diminishing-return spend toward fresh, high-yield outreach.
*/


-- Q13: ROAS by job × education segment
SELECT
    job,
    education,
    COUNT(*) AS customer_count,
    SUM(5.0 * campaign) AS spend_usd,
    SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) AS revenue_usd,
    ROUND(
        SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) * 1.0 /
        NULLIF(SUM(5.0 * campaign), 0),
    2) AS roas,
    ROUND(100.0 * SUM(CASE WHEN deposit = 'yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM bank
GROUP BY job, education
HAVING COUNT(*) >= 50
ORDER BY roas DESC;

/* INSIGHT (Q13):
   Top 5 ROAS segments:
     student × secondary    38.92  ($1,940 spend)
     unemployed × tertiary  38.10
     retired × tertiary     34.95
     retired × secondary    32.50
     student × unknown      32.09
   Bottom 5 ROAS segments:
     self-employed × secondary  11.08
     blue-collar × primary      11.49  ($9,485 spend, n=694)
     housemaid × primary        11.75
     blue-collar × unknown      13.41
     entrepreneur × secondary   14.21
   Spread: 3.5x between best and worst.
   Largest leakage: blue-collar × primary absorbs $9,485 at
   only 11.49 ROAS — same dollars deployed to student × secondary
   (38.92 ROAS) would yield ~3.4x the revenue.
   Largest legitimate scale segment: management × tertiary
   (n=2,178, ROAS 20.16) — above blended average AND high volume.
*/


-- Q14: ROAS by retargeting outcome
SELECT
    poutcome AS previous_outcome,
    COUNT(*) AS customer_count,
    SUM(5.0 * campaign) AS spend_usd,
    SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) AS revenue_usd,
    ROUND(
        SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) * 1.0 /
        NULLIF(SUM(5.0 * campaign), 0),
    2) AS roas
FROM bank
GROUP BY poutcome
ORDER BY roas DESC;

/* INSIGHT (Q14):
   ROAS by previous campaign outcome:
     Success:  52.44  ($9,325 spend = 7%  of total)
     Failure:  26.66
     Other:    25.73
     Unknown:  14.97  ($113,115 spend = 81% of total)
   Past converters deliver 3.5x the cold-list ROAS. Even past
   FAILURES outperform cold contacts (familiarity effect).
   Yet 81% of spend goes to the cold list, the lowest-yielding
   pool. Shifting 10-15% of cold-list budget toward "success"
   retargeting represents the single highest-leverage tactical
   move identified in the analysis.
*/


-- Q15: Budget reallocation simulation
-- "If we cut the bottom-30% ROAS segments and held spend constant,
-- what would happen?"
WITH segment_roas AS (
    SELECT
        job,
        education,
        COUNT(*) AS n,
        SUM(5.0 * campaign) AS spend,
        SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) AS revenue,
        SUM(CASE WHEN deposit = 'yes' THEN 500 ELSE 0 END) * 1.0 /
            NULLIF(SUM(5.0 * campaign), 0) AS roas
    FROM bank
    GROUP BY job, education
    HAVING COUNT(*) >= 50
),
ranked AS (
    SELECT *,
        NTILE(10) OVER (ORDER BY roas) AS roas_decile
    FROM segment_roas
)
SELECT
    CASE WHEN roas_decile <= 3 THEN 'Bottom 30% (CUT candidates)'
         WHEN roas_decile >= 8 THEN 'Top 30% (DOUBLE DOWN)'
         ELSE 'Middle 40% (HOLD)'
    END AS budget_action,
    COUNT(*) AS num_segments,
    SUM(n) AS total_customers,
    ROUND(SUM(spend), 0) AS total_spend_usd,
    ROUND(SUM(revenue), 0) AS total_revenue_usd,
    ROUND(SUM(revenue) * 1.0 / NULLIF(SUM(spend), 0), 2) AS blended_roas
FROM ranked
GROUP BY budget_action
ORDER BY blended_roas DESC;

/* INSIGHT (Q15):
   Decile-based reallocation framework:
     Top 30% (DOUBLE DOWN):  9 segments | 1,378 cust | $14,385 spend | ROAS 32.26
     Middle 40% (HOLD):     12 segments | 6,947 cust | $87,535 spend | ROAS 18.83
     Bottom 30% (CUT):       9 segments | 2,334 cust | $31,070 spend | ROAS 13.50
   Top tier delivers 2.4x the ROAS of bottom tier.
   The reallocation case: $31,070 currently absorbed by bottom-tier
   segments, deployed at top-tier rates, would translate to a
   directional revenue lift in the hundreds of thousands of dollars.
   Realistic caveat: top-tier audience size is finite, so the
   full theoretical lift is not capturable, but even partial
   reallocation produces meaningful incremental revenue.
   Memo headline:
   "Reallocating spend from the bottom-30% ROAS decile toward
   top-tier segments presents a directional opportunity to lift
   blended ROAS by 30%+."
*/


-- ============================================================
-- END OF PHASE 3
--
-- CROSS-CUTTING THEMES FOR EXECUTIVE MEMO:
--
-- 1. The bank pushes hardest where yield is lowest.
--    (May/Aug volume vs Mar/Dec yield; 4+ contacts;
--     blue-collar × primary as largest low-converting segment.)
--
-- 2. Hidden high-value pockets are systematically under-targeted.
--    (60+ cohort: 77% conv, 2x balance, 7% audience share;
--     prior-success retargeting: 91% conv, ~10% of effort.)
--
-- 3. Engagement is filtered, not manufactured.
--    (Duration = result, not driver; "unknown" channel masks
--     real performance and inflates total spend.)
--
-- TOP 3 RECOMMENDATIONS FOR HYPOTHETICAL CMO:
--
--   a) Cap contact frequency at 4. Beyond this, conversion drops
--      below baseline; freed agent capacity should be redirected
--      to retargeting and high-yield segments.
--
--   b) Reallocate spend toward 60+ and prior-success retargeting
--      pools. These deliver ~1.8–2.2x baseline conversion at
--      higher balance levels but currently absorb a small share
--      of total contact effort.
--
--   c) Resolve the "unknown" channel attribution gap. 21% of the
--      audience tracks here, converting at half the cellular rate.
--      Either a tracking issue (fixable) or real underperformance
--      (cuttable). Both paths free up budget.
--
-- NEXT: I have created a Tableau Public dashboard to visualize these findings
--       for stakeholder communication.
-- ============================================================
