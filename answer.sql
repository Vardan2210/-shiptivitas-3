-- Kanban board released 2018-06-02.
-- Daily active user = distinct user_id in login_history on that calendar day.
-- Days with no logins count as 0, so the before/after figure is an average
-- across every day in the period, not only days when someone logged in.

-- PART 1: Daily users, and the average daily users before and after the feature change

WITH RECURSIVE bounds AS (
  SELECT date(MIN(login_timestamp), 'unixepoch') AS start_day,
         date(MAX(login_timestamp), 'unixepoch') AS end_day
  FROM login_history
),
calendar AS (
  SELECT start_day AS day, end_day FROM bounds
  UNION ALL
  SELECT date(day, '+1 day'), end_day
  FROM calendar
  WHERE day < end_day
),
daily_users AS (
  SELECT date(login_timestamp, 'unixepoch') AS day,
         COUNT(DISTINCT user_id) AS daily_users
  FROM login_history
  GROUP BY date(login_timestamp, 'unixepoch')
),
series AS (
  SELECT c.day,
         COALESCE(d.daily_users, 0) AS daily_users,
         CASE
           WHEN c.day < '2018-06-02' THEN 'before'
           ELSE 'after'
         END AS period
  FROM calendar c
  LEFT JOIN daily_users d ON d.day = c.day
)
SELECT day,
       daily_users,
       period,
       ROUND(AVG(daily_users) OVER (PARTITION BY period), 2) AS period_avg_daily_users
FROM series
ORDER BY day;


-- PART 2: Number of status changes by card
-- The first history row for each card has an empty oldStatus. That row creates
-- the card in backlog, so it is not counted as a status change.

SELECT c.id AS card_id,
       c.name AS card_name,
       c.status AS current_status,
       COUNT(h.id) AS status_changes
FROM card c
LEFT JOIN card_change_history h
  ON h.cardID = c.id
 AND h.oldStatus IS NOT NULL
 AND h.oldStatus != ''
 AND h.oldStatus != h.newStatus
GROUP BY c.id, c.name, c.status
ORDER BY status_changes DESC, c.name;
