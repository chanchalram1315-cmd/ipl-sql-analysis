/* ============================================================
   IPL SQL ANALYSIS PROJECT (2008-2025)
   Tables: matches, deliveries, players, seasons
   Author: Chanchal Ram
   ============================================================ */

/* ------------------------------------------------------------
   STEP 1: DATA CLEANING
   Standardize team names that were rebranded over the years
   (Deccan Chargers -> Sunrisers Hyderabad,
    Delhi Daredevils -> Delhi Capitals,
    Kings XI Punjab  -> Punjab Kings)
   ------------------------------------------------------------ */
DROP VIEW IF EXISTS matches_clean;
CREATE VIEW matches_clean AS
SELECT
    match_id, season, match_number, stage, date, venue, city,
    CASE team1
        WHEN 'Deccan Chargers' THEN 'Sunrisers Hyderabad'
        WHEN 'Delhi Daredevils' THEN 'Delhi Capitals'
        WHEN 'Kings XI Punjab' THEN 'Punjab Kings'
        ELSE team1 END AS team1,
    CASE team2
        WHEN 'Deccan Chargers' THEN 'Sunrisers Hyderabad'
        WHEN 'Delhi Daredevils' THEN 'Delhi Capitals'
        WHEN 'Kings XI Punjab' THEN 'Punjab Kings'
        ELSE team2 END AS team2,
    toss_winner, toss_decision,
    first_innings_score, first_innings_wickets, first_innings_overs,
    second_innings_score, second_innings_wickets, second_innings_overs,
    result,
    CASE winner
        WHEN 'Deccan Chargers' THEN 'Sunrisers Hyderabad'
        WHEN 'Delhi Daredevils' THEN 'Delhi Capitals'
        WHEN 'Kings XI Punjab' THEN 'Punjab Kings'
        ELSE winner END AS winner,
    win_by, win_margin, player_of_match, is_day_night
FROM matches;

/* Check for nulls / no-result matches */
SELECT result, COUNT(*) AS cnt
FROM matches_clean
GROUP BY result;


/* ------------------------------------------------------------
   STEP 2: BASIC QUERIES (GROUP BY, JOIN)
   ------------------------------------------------------------ */

-- Q1. Total matches won by each team (all seasons)
SELECT winner AS team, COUNT(*) AS total_wins
FROM matches_clean
WHERE winner IS NOT NULL AND winner != ''
GROUP BY winner
ORDER BY total_wins DESC;

-- Q2. Top 10 run-scorers overall (join deliveries + players)
SELECT p.player_name, SUM(CAST(d.batsman_runs AS INT)) AS total_runs
FROM deliveries d
JOIN players p ON d.striker = p.player_name
GROUP BY p.player_name
ORDER BY total_runs DESC
LIMIT 10;

-- Q3. Top 10 wicket-takers overall
SELECT d.bowler, COUNT(*) AS total_wickets
FROM deliveries d
WHERE d.is_wicket = 'True'
  AND d.dismissal_type NOT IN ('run out', 'retired hurt')
GROUP BY d.bowler
ORDER BY total_wickets DESC
LIMIT 10;

-- Q4. Toss decision impact: win % when toss winner also wins the match
SELECT toss_decision,
       COUNT(*) AS total_matches,
       SUM(CASE WHEN toss_winner = winner THEN 1 ELSE 0 END) AS toss_winner_won,
       ROUND(100.0 * SUM(CASE WHEN toss_winner = winner THEN 1 ELSE 0 END) / COUNT(*), 2) AS win_pct
FROM matches_clean
WHERE winner IS NOT NULL AND winner != ''
GROUP BY toss_decision;


/* ------------------------------------------------------------
   STEP 3: INTERMEDIATE QUERIES (subqueries, HAVING)
   ------------------------------------------------------------ */

-- Q5. Players who scored above the overall average runs per player
SELECT p.player_name, SUM(CAST(d.batsman_runs AS INT)) AS total_runs
FROM deliveries d
JOIN players p ON d.striker = p.player_name
GROUP BY p.player_name
HAVING total_runs > (
    SELECT AVG(runs) FROM (
        SELECT SUM(CAST(batsman_runs AS INT)) AS runs
        FROM deliveries
        GROUP BY striker
    )
)
ORDER BY total_runs DESC
LIMIT 15;

-- Q6. Venues with the highest average first-innings score (min 5 matches)
SELECT venue,
       COUNT(*) AS matches_played,
       ROUND(AVG(CAST(first_innings_score AS INT)), 1) AS avg_first_innings_score
FROM matches_clean
GROUP BY venue
HAVING matches_played >= 5
ORDER BY avg_first_innings_score DESC
LIMIT 10;

-- Q7. Team win % when batting first vs. batting second
SELECT
  CASE WHEN winner = team1 THEN 'Batted First' ELSE 'Batted Second' END AS batting_order_when_won,
  COUNT(*) AS wins
FROM matches_clean
WHERE winner IS NOT NULL AND winner != ''
  AND (
       (winner = team1 AND toss_decision = 'bat' AND toss_winner = team1)
    OR (winner = team2 AND toss_decision = 'bat' AND toss_winner = team2)
    OR (winner = team1 AND toss_decision = 'field' AND toss_winner = team2)
    OR (winner = team2 AND toss_decision = 'field' AND toss_winner = team1)
  )
GROUP BY batting_order_when_won;


/* ------------------------------------------------------------
   STEP 4: ADVANCED QUERIES (window functions)
   ------------------------------------------------------------ */

-- Q8. Season-wise top run-scorer using RANK()
WITH season_runs AS (
    SELECT m.season, p.player_name, SUM(CAST(d.batsman_runs AS INT)) AS total_runs
    FROM deliveries d
    JOIN matches m ON d.match_id = m.match_id
    JOIN players p ON d.striker = p.player_name
    GROUP BY m.season, p.player_name
),
ranked AS (
    SELECT season, player_name, total_runs,
           RANK() OVER (PARTITION BY season ORDER BY total_runs DESC) AS rnk
    FROM season_runs
)
SELECT season, player_name, total_runs
FROM ranked
WHERE rnk = 1
ORDER BY season;

-- Q9. Running total of a specific player's runs across a season (example player)
SELECT m.season, d.match_id, m.date,
       SUM(CAST(d.batsman_runs AS INT)) AS runs_in_match,
       SUM(SUM(CAST(d.batsman_runs AS INT))) OVER (
           PARTITION BY m.season ORDER BY m.date
       ) AS running_total_runs
FROM deliveries d
JOIN matches m ON d.match_id = m.match_id
WHERE d.striker = (SELECT player_name FROM players ORDER BY player_name LIMIT 1)
GROUP BY m.season, d.match_id, m.date
ORDER BY m.season, m.date;

-- Q10. Best economy-rate bowlers in death overs (overs 16-20), min 15 balls bowled
SELECT bowler,
       COUNT(*) AS balls_bowled,
       SUM(CAST(total_runs AS INT)) AS runs_conceded,
       ROUND(SUM(CAST(total_runs AS INT)) * 6.0 / COUNT(*), 2) AS economy_rate
FROM deliveries
WHERE CAST(over AS INT) BETWEEN 16 AND 20
GROUP BY bowler
HAVING balls_bowled >= 15
ORDER BY economy_rate ASC
LIMIT 10;

-- Q11. Closest matches (won by smallest run margin) - "chases best under pressure"
SELECT winner, COUNT(*) AS close_wins
FROM matches_clean
WHERE win_by = 'runs' AND CAST(win_margin AS INT) <= 10
GROUP BY winner
ORDER BY close_wins DESC
LIMIT 10;

-- Q12. Season summary: matches, avg first innings score, total sixes/fours (from seasons table)
SELECT season, total_matches, champion, avg_first_innings_score, total_sixes, total_fours
FROM seasons
ORDER BY season;
