-- Obiectivul 3 – Scenariul 1: Tabele agregate (Star Schema) pentru Power BI
-- Proiect: tbd-personal | Dataset: movielens_db
 
-- 1. KPI-uri globale (1 rand, FARA UNNEST)
CREATE OR REPLACE TABLE `tbd-personal.movielens_db.agg_kpi_global` AS
SELECT
  COUNT(*) AS total_ratings,
  (SELECT COUNT(*) FROM `tbd-personal.movielens_db.movies`) AS total_movies,
  ROUND(AVG(rating), 4) AS global_avg_rating
FROM `tbd-personal.movielens_db.ratings_partitioned`;
 
 
-- 2. Dimensiunea de genuri (sursa unica pentru slicer in Power BI)
CREATE OR REPLACE TABLE `tbd-personal.movielens_db.dim_genre` AS
SELECT DISTINCT
  COALESCE(NULLIF(NULLIF(TRIM(raw_genre), '(no genres listed)'), ''), 'Necunoscut') AS genre
FROM `tbd-personal.movielens_db.movies` m
LEFT JOIN UNNEST(m.genres_array) AS raw_genre
ORDER BY genre;
 
 
-- 3. Activitate si note pe anul ratingului × gen (stocheaza sume, nu medii)
CREATE OR REPLACE TABLE `tbd-personal.movielens_db.agg_year_genre` AS
WITH ratings_by_year_movie AS (
  SELECT
    rating_year,
    movieId,
    COUNT(*) AS n_ratings,
    SUM(rating) AS sum_rating
  FROM `tbd-personal.movielens_db.ratings_partitioned`
  GROUP BY 1, 2
)
SELECT
  r.rating_year,
  COALESCE(NULLIF(NULLIF(TRIM(raw_genre), '(no genres listed)'), ''), 'Necunoscut') AS genre,
  SUM(r.n_ratings) AS n_ratings,
  SUM(r.sum_rating) AS sum_rating
FROM ratings_by_year_movie r
JOIN `tbd-personal.movielens_db.movies` m ON r.movieId = m.movieId
LEFT JOIN UNNEST(m.genres_array) AS raw_genre
GROUP BY 1, 2
ORDER BY 1, 2;
 
 
-- 4. Note pe deceniul lansarii filmului × gen (exclude filmele fara an)
CREATE OR REPLACE TABLE `tbd-personal.movielens_db.agg_release_decade` AS
WITH ratings_by_movie AS (
  SELECT
    movieId,
    COUNT(*) AS n_ratings,
    SUM(rating) AS sum_rating
  FROM `tbd-personal.movielens_db.ratings_partitioned`
  GROUP BY 1
)
SELECT
  CAST(FLOOR(m.release_year / 10) * 10 AS INT64) AS release_decade,
  COALESCE(NULLIF(NULLIF(TRIM(raw_genre), '(no genres listed)'), ''), 'Necunoscut') AS genre,
  SUM(r.n_ratings) AS n_ratings,
  SUM(r.sum_rating) AS sum_rating
FROM ratings_by_movie r
JOIN `tbd-personal.movielens_db.movies` m ON r.movieId = m.movieId
LEFT JOIN UNNEST(m.genres_array) AS raw_genre
WHERE m.release_year IS NOT NULL
GROUP BY 1, 2
ORDER BY 1, 2;
 
 
-- 5. Top filme (prag >= 5.000 voturi calculat in CTE inainte de UNNEST)
CREATE OR REPLACE TABLE `tbd-personal.movielens_db.agg_top_movies` AS
WITH movie_stats AS (
  SELECT
    movieId,
    COUNT(*) AS n_ratings,
    ROUND(AVG(rating), 4) AS avg_rating
  FROM `tbd-personal.movielens_db.ratings_partitioned`
  GROUP BY 1
  HAVING COUNT(*) >= 5000
)
SELECT
  m.movieId,
  m.clean_title,
  m.release_year,
  COALESCE(NULLIF(NULLIF(TRIM(raw_genre), '(no genres listed)'), ''), 'Necunoscut') AS genre,
  s.n_ratings,
  s.avg_rating
FROM movie_stats s
JOIN `tbd-personal.movielens_db.movies` m ON s.movieId = m.movieId
LEFT JOIN UNNEST(m.genres_array) AS raw_genre
ORDER BY s.avg_rating DESC, s.n_ratings DESC;
 
 
-- 6. Cele mai polarizante filme (prag >= 1.000 voturi inainte de UNNEST)
CREATE OR REPLACE TABLE `tbd-personal.movielens_db.agg_polarizing_movies` AS
WITH movie_stats AS (
  SELECT
    movieId,
    COUNT(*) AS n_ratings,
    ROUND(AVG(rating), 4) AS avg_rating,
    ROUND(STDDEV(rating), 4) AS stddev_rating
  FROM `tbd-personal.movielens_db.ratings_partitioned`
  GROUP BY 1
  HAVING COUNT(*) >= 1000
)
SELECT
  m.movieId,
  m.clean_title,
  m.release_year,
  COALESCE(NULLIF(NULLIF(TRIM(raw_genre), '(no genres listed)'), ''), 'Necunoscut') AS genre,
  s.n_ratings,
  s.avg_rating,
  s.stddev_rating
FROM movie_stats s
JOIN `tbd-personal.movielens_db.movies` m ON s.movieId = m.movieId
LEFT JOIN UNNEST(m.genres_array) AS raw_genre
ORDER BY s.stddev_rating DESC, s.n_ratings DESC;
 
 
-- Verificari automate de integritate
SELECT 'agg_kpi_global' AS tabel, COUNT(*) AS randuri FROM `tbd-personal.movielens_db.agg_kpi_global`
UNION ALL SELECT 'dim_genre', COUNT(*) FROM `tbd-personal.movielens_db.dim_genre`
UNION ALL SELECT 'agg_year_genre', COUNT(*) FROM `tbd-personal.movielens_db.agg_year_genre`
UNION ALL SELECT 'agg_release_decade', COUNT(*) FROM `tbd-personal.movielens_db.agg_release_decade`
UNION ALL SELECT 'agg_top_movies', COUNT(*) FROM `tbd-personal.movielens_db.agg_top_movies`
UNION ALL SELECT 'agg_polarizing_movies', COUNT(*) FROM `tbd-personal.movielens_db.agg_polarizing_movies`;
 
SELECT * FROM `tbd-personal.movielens_db.agg_kpi_global`;
 
SELECT
  MIN(rating_year) AS an_min,
  MAX(rating_year) AS an_max,
  COUNTIF(genre = 'Necunoscut') AS randuri_necunoscut
FROM `tbd-personal.movielens_db.agg_year_genre`;
