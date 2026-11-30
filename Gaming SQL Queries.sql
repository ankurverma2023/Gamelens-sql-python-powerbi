
-- Project Name - Gaming-market-intelligence-sql-powerbi

-- End-to-end gaming analytics on 2M+ player reviews and 5,000 games using SQL Server, Power BI and Advanced Excel: revenue, pricing,
-- engagement and Twitch insights.

-- Topics/tags: sql-server power-bi data-analytics business-intelligence excel dax gaming-analytics star-schema case-study portfolio-project

IF DB_ID('GamingDW') IS NULL CREATE DATABASE GamingDW;
GO

USE GamingDW;
GO

DROP TABLE IF EXISTS dbo.Gaming_Master;
GO

CREATE TABLE dbo.Gaming_Master (
    review_id BIGINT, game_id INT, user_id INT, reviewer_country_code CHAR(2),
    review_date DATE, playtime_hours DECIMAL(8,1), recommended BIT,
    sentiment_score DECIMAL(5,3), helpful_votes INT, [language] NVARCHAR(20),
    received_for_free BIT, early_access_review BIT, review_year INT,
    review_quarter INT, review_year_month CHAR(7), review_is_weekend BIT,
    game_name NVARCHAR(150), release_date DATE, release_year INT,
    game_tier NVARCHAR(10), is_free_to_play BIT, base_price_usd DECIMAL(8,2),
    age_rating NVARCHAR(5), has_multiplayer BIT, supports_controller BIT,
    early_access BIT, metacritic_score DECIMAL(5,1), positive_review_pct DECIMAL(5,1),
    estimated_owners BIGINT, avg_playtime_hours DECIMAL(8,1), languages_supported INT,
    primary_genre NVARCHAR(50), secondary_genre NVARCHAR(50),
    publisher_name NVARCHAR(100), publisher_hq_country CHAR(2),
    publisher_tier NVARCHAR(10), publisher_founded_year INT,
    developer_name NVARCHAR(100), developer_team_size INT,
    platforms NVARCHAR(200), platform_count INT, tags NVARCHAR(500),
    total_units_sold BIGINT, total_revenue_usd DECIMAL(18,2),
    revenue_asia_pacific_usd DECIMAL(18,2), revenue_europe_usd DECIMAL(18,2),
    revenue_india_usd DECIMAL(18,2), revenue_japan_usd DECIMAL(18,2),
    revenue_latin_america_usd DECIMAL(18,2), revenue_middle_east_africa_usd DECIMAL(18,2),
    revenue_north_america_usd DECIMAL(18,2),
    avg_concurrent_players_90d INT, peak_concurrent_players_90d INT,
    avg_twitch_viewers_90d INT, peak_twitch_viewers_90d INT,
    discount_events INT, avg_discount_pct DECIMAL(5,1), max_discount_pct DECIMAL(5,1),
    reviewer_country NVARCHAR(50), reviewer_currency CHAR(3), reviewer_region NVARCHAR(50)
);
GO

BULK INSERT dbo.Gaming_Master
FROM 'E:\DATA ANALYST\SQL\SQL\New folder\Gaming\Gaming_Master_Dataset.csv'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    KEEPNULLS,
    BATCHSIZE = 500000,
    TABLOCK
);
GO


SELECT COUNT(*) AS total_rows FROM dbo.Gaming_Master;

SELECT * FROM DBO.Gaming_Master

-- Basics

SELECT TOP 10 * FROM DBO.Gaming_Master

-- Overall Counts

SELECT COUNT(*)                   AS total_reviews,
       COUNT(DISTINCT game_id)    AS total_games,
       COUNT(DISTINCT user_id)    AS total_users,
       MIN(review_date)           AS first_review,
       MAX(review_date)           AS last_review
FROM DBO.Gaming_Master

-- 3. WHERE + ORDER BY: 2025 ke recommended reviews, sabse zyada playtime wale

SELECT TOP 20 game_name, user_id, review_date, playtime_hours
FROM DBO.Gaming_Master
WHERE review_year = 2025 AND recommended = 1
ORDER BY playtime_hours DESC

-- 4. DISTINCT: kitne genres aur tiers hain

SELECT DISTINCT primary_genre FROM DBO.Gaming_Master ORDER BY primary_genre

-- 5. LIKE: naam me "Neon" wale games

SELECT game_name, game_tier, base_price_usd
FROM dbo.Gaming_Master
WHERE game_name LIKE '%Neon%'

-- 6. IN + BETWEEN

SELECT game_name, base_price_usd, game_tier
FROM dbo.Gaming_Master
WHERE game_tier IN ('AAA', 'AA')
  AND base_price_usd BETWEEN 30 AND 60

-- 7. NULL check: jin games ka Twitch data nahi hai

SELECT COUNT(*) AS games_without_twitch
FROM dbo.Gaming_Master
WHERE avg_twitch_viewers_90d IS NULL

-- 8. CASE: playtime buckets

SELECT CASE WHEN playtime_hours < 2  THEN '1. Under 2h'
            WHEN playtime_hours < 10 THEN '2. 2-10h'
            WHEN playtime_hours < 50 THEN '3. 10-50h'
            ELSE '4. 50h+' END AS playtime_bucket,
       COUNT(*) AS reviews
FROM dbo.Gaming_Master
GROUP BY CASE WHEN playtime_hours < 2  THEN '1. Under 2h'
              WHEN playtime_hours < 10 THEN '2. 2-10h'
              WHEN playtime_hours < 50 THEN '3. 10-50h'
              ELSE '4. 50h+' END
ORDER BY playtime_bucket;

-- 2. Aggregations (GROUP BY, HAVING)

-- 9. Genre-wise reviews aur positive % 
-- (BIT par AVG/SUM direct nahi chalta, isliye CAST zaroori hai)

SELECT primary_genre,
       COUNT(*) AS reviews,
       CAST(100.0 * SUM(CAST(recommended AS INT)) / COUNT(*) AS DECIMAL(5,1)) AS positive_pct,
       CAST(AVG(playtime_hours) AS DECIMAL(8,1)) AS avg_playtime
FROM dbo.Gaming_Master
GROUP BY primary_genre
ORDER BY reviews DESC;

-- 10. Top 10 most reviewed games

SELECT TOP 10 game_name, COUNT(*) AS reviews
FROM dbo.Gaming_Master
GROUP BY game_name
ORDER BY reviews DESC;

-- 11. HAVING: 500+ reviews wale games me sabse zyada positive

SELECT TOP 10 game_name, COUNT(*) AS reviews,
       CAST(100.0 * SUM(CAST(recommended AS INT)) / COUNT(*) AS DECIMAL(5,1)) AS positive_pct
FROM dbo.Gaming_Master
GROUP BY game_name
HAVING COUNT(*) >= 500
ORDER BY positive_pct DESC;

-- 12. Year-wise review trend

SELECT review_year, COUNT(*) AS reviews
FROM dbo.Gaming_Master
GROUP BY review_year
ORDER BY review_year;

-- 13. Region aur country-wise reviews

SELECT reviewer_region, reviewer_country, COUNT(*) AS reviews
FROM dbo.Gaming_Master
GROUP BY reviewer_region, reviewer_country
ORDER BY reviewer_region, reviews DESC;

-- 14. Tier-wise sentiment aur playtime

SELECT game_tier,
       COUNT(*) AS reviews,
       CAST(AVG(sentiment_score) AS DECIMAL(5,3)) AS avg_sentiment,
       CAST(AVG(playtime_hours) AS DECIMAL(8,1))  AS avg_playtime
FROM dbo.Gaming_Master
GROUP BY game_tier;

-- 3. Game-level analysis (vw_Game se, sahi SUM)

-- 15. Top 10 games by revenue

SELECT TOP 10 game_name, primary_genre, game_tier, total_revenue_usd
FROM dbo.Gaming_Master
ORDER BY total_revenue_usd DESC;

-- 16. Genre x Tier revenue (million USD)

SELECT primary_genre, game_tier,
       COUNT(*) AS games,
       CAST(SUM(total_revenue_usd) / 1000000 AS DECIMAL(12,1)) AS revenue_million
FROM dbo.Gaming_Master
GROUP BY primary_genre, game_tier
ORDER BY primary_genre, revenue_million DESC;

-- 17. Free-to-play vs Paid

SELECT CASE WHEN is_free_to_play = 1 THEN 'Free-to-Play' ELSE 'Paid' END AS model,
       COUNT(*) AS games,
       CAST(AVG(positive_review_pct) AS DECIMAL(5,1)) AS avg_positive_pct,
       CAST(AVG(total_revenue_usd) / 1000000 AS DECIMAL(10,2)) AS avg_revenue_million
FROM dbo.Gaming_Master
GROUP BY is_free_to_play;

-- 18. Top 10 publishers by revenue

SELECT TOP 10 publisher_name, publisher_tier,
       COUNT(*) AS games,
       CAST(SUM(total_revenue_usd) / 1000000 AS DECIMAL(12,1)) AS revenue_million
FROM dbo.Gaming_Master  
GROUP BY publisher_name, publisher_tier
ORDER BY SUM(total_revenue_usd) DESC;

-- 19. Price bands vs rating

SELECT CASE WHEN base_price_usd = 0 THEN '0. Free'
            WHEN base_price_usd < 10 THEN '1. Under $10'
            WHEN base_price_usd < 30 THEN '2. $10-30'
            WHEN base_price_usd < 60 THEN '3. $30-60'
            ELSE '4. $60+' END AS price_band,
       COUNT(*) AS games,
       CAST(AVG(positive_review_pct) AS DECIMAL(5,1)) AS avg_positive_pct,
       CAST(AVG(total_units_sold) AS DECIMAL(14,0)) AS avg_units
FROM dbo.Gaming_Master
GROUP BY CASE WHEN base_price_usd = 0 THEN '0. Free'
              WHEN base_price_usd < 10 THEN '1. Under $10'
              WHEN base_price_usd < 30 THEN '2. $10-30'
              WHEN base_price_usd < 60 THEN '3. $30-60'
              ELSE '4. $60+' END
ORDER BY price_band;


-- 4. Intermediate (CTE, Window Functions, Subquery)

-- 20. Har genre ke Top 3 games by revenue (ROW_NUMBER + PARTITION BY)

SELECT primary_genre, game_name, total_revenue_usd, rn AS rank_in_genre
FROM (
    SELECT primary_genre, game_name, total_revenue_usd,
           ROW_NUMBER() OVER (PARTITION BY primary_genre ORDER BY total_revenue_usd DESC) AS rn
    FROM dbo.Gaming_Master
) x
WHERE rn <= 3
ORDER BY primary_genre, rn;

-- 21. CTE: genre ka revenue share %

WITH g AS (
    SELECT primary_genre, SUM(total_revenue_usd) AS rev
    FROM dbo.Gaming_Master
    GROUP BY primary_genre
)
SELECT primary_genre,
       CAST(rev / 1000000 AS DECIMAL(12,1)) AS revenue_million,
       CAST(100.0 * rev / SUM(rev) OVER () AS DECIMAL(5,2)) AS revenue_share_pct
FROM g
ORDER BY rev DESC;

-- 22. LAG: month-over-month review growth

WITH m AS (
    SELECT review_year_month, COUNT(*) AS reviews
    FROM dbo.Gaming_Master
    GROUP BY review_year_month
),
p AS (
    SELECT review_year_month, reviews,
           LAG(reviews) OVER (ORDER BY review_year_month) AS prev_reviews
    FROM m
)
SELECT review_year_month, reviews, prev_reviews,
       CAST(100.0 * (reviews - prev_reviews) / NULLIF(prev_reviews, 0) AS DECIMAL(6,1)) AS mom_pct
FROM p
ORDER BY review_year_month;

-- 23. Running total: yearly reviews ka cumulative count

WITH y AS (
    SELECT review_year, COUNT(*) AS reviews
    FROM dbo.Gaming_Master
    GROUP BY review_year
)
SELECT review_year, reviews,
       SUM(reviews) OVER (ORDER BY review_year ROWS UNBOUNDED PRECEDING) AS running_total
FROM y
ORDER BY review_year;

-- 24. Subquery: average se zyada rating wale AAA games

SELECT game_name, positive_review_pct, total_revenue_usd
FROM dbo.Gaming_Master
WHERE game_tier = 'AAA'
  AND positive_review_pct > (SELECT AVG(positive_review_pct) FROM dbo.Gaming_Master)
ORDER BY positive_review_pct DESC;

-- 25. Twitch viewers per 100 players (top 10 games jinke dono data hain)

SELECT TOP 10 game_name, avg_concurrent_players_90d, avg_twitch_viewers_90d,
       CAST(100.0 * avg_twitch_viewers_90d / NULLIF(avg_concurrent_players_90d, 0) AS DECIMAL(6,2)) AS viewers_per_100_players
FROM dbo.Gaming_Master
WHERE avg_twitch_viewers_90d IS NOT NULL AND avg_concurrent_players_90d IS NOT NULL
ORDER BY viewers_per_100_players DESC;

-- 26. Genre me rank: har genre me rating ke hisaab se games ka percentile (NTILE)

SELECT primary_genre, game_name, positive_review_pct,
       NTILE(4) OVER (PARTITION BY primary_genre ORDER BY positive_review_pct DESC) AS quartile
FROM dbo.Gaming_Master


-- Views

CREATE OR ALTER VIEW dbo.vw_Game AS      
SELECT DISTINCT game_id, game_name, release_year, game_tier, is_free_to_play, base_price_usd,
       positive_review_pct, avg_playtime_hours, primary_genre, publisher_name, publisher_tier,
       total_units_sold, total_revenue_usd, avg_concurrent_players_90d, avg_twitch_viewers_90d,
       avg_discount_pct
FROM dbo.Gaming_Master;
GO

CREATE OR ALTER VIEW dbo.vw_Game_Region AS   -- ek row = ek game x ek region
WITH g AS (SELECT DISTINCT game_id, revenue_north_america_usd, revenue_europe_usd, revenue_asia_pacific_usd,
           revenue_japan_usd, revenue_india_usd, revenue_latin_america_usd, revenue_middle_east_africa_usd
           FROM dbo.Gaming_Master)
SELECT g.game_id, r.region, r.revenue_usd
FROM g CROSS APPLY (VALUES ('North America', g.revenue_north_america_usd), ('Europe', g.revenue_europe_usd),
    ('Asia-Pacific', g.revenue_asia_pacific_usd), ('Japan', g.revenue_japan_usd), ('India', g.revenue_india_usd),
    ('Latin America', g.revenue_latin_america_usd), ('Middle East & Africa', g.revenue_middle_east_africa_usd)) r(region, revenue_usd);
GO

SELECT * FROM DBO.vw_Game

SELECT * FROM DBO.vw_Game_Region