SELECT 'movies'  AS tabel, COUNT(*) AS total_randuri 
FROM `tbd-personal.movielens_db.movies`
UNION ALL 
SELECT 'ratings' AS tabel, COUNT(*) AS total_randuri
FROM `tbd-personal.movielens_db.ratings`
UNION ALL 
SELECT 'tags' AS tabel, COUNT(*) AS total_randuri 
FROM `tbd-personal.movielens_db.tags`;

CREATE OR REPLACE TABLE `tbd-personal.movielens_db.ratings_partitioned`
PARTITION BY DATE_TRUNC(rating_date, YEAR)
CLUSTER BY movieId AS 
SELECT *
FROM `tbd-personal.movielens_db.ratings`;

-- Varianta A: Tabel nepartiționat
SELECT COUNT(*) AS nr_voturi, ROUND(AVG(rating), 2) AS media
FROM `tbd-personal.movielens_db.ratings`
WHERE rating_date BETWEEN '2018-01-01' AND '2018-12-31'AND movieId = 1;

-- Varianta B: Tabel partiționat + clusterizat
SELECT COUNT(*) AS nr_voturi, ROUND(AVG(rating), 2) AS media
FROM `tbd-personal.movielens_db.ratings_partitioned`
WHERE rating_date BETWEEN '2018-01-01' AND '2018-12-31'AND movieId = 1;


