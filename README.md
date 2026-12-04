# movielens
# Proiect Tehnologii Big Data – P1: MovieLens
 
**Echipă:** Echipa_C  
**Autori:** [Nume Membru 1], [Nume Membru 2], [Nume Membru 3]  
**Set de date:** [MovieLens 25M (GroupLens)](https://grouplens.org/datasets/movielens/)
 
---
 
## Arhitectura soluției
 
- **O1 – Colectare și pregătire (ETL):** Apache Spark (`PySpark`) în Google Colab → curățare și export în format columnar **Parquet**.
- **O2 – Stocare:** Google Cloud Storage (GCS) + **Google BigQuery** (`tbd-personal.movielens_db`), cu partiționare și clusterizare.
- **O3 – Scenarii de analiză:** Analiză exploratorie (BigQuery SQL), vizualizare interactivă (**Looker Studio**) și sistem de recomandare (**Spark MLlib – ALS**).
 
---
 
## Obiectivul 1 – Colectare și pregătire (Finalizat)
 
Fișier: `O1_MovieLens_ETL.ipynb`
 
### Transformări aplicate în PySpark
- **`movies.csv` (62.423 înregistrări):** extragerea anului (`release_year`) din titlu prin regex, curățarea titlului (`clean_title`) și împărțirea genurilor în `genres_array`.
- **`ratings.csv` (25.000.095 înregistrări):** eliminarea valorilor nule sau invalide (în afara `[0.5, 5.0]`) și conversia `timestamp` în `rating_timestamp`, `rating_date` și `rating_year`.
- **`tags.csv` (1.093.360 înregistrări):** normalizarea textului (`lower`, `trim`), eliminarea valorilor goale și conversia datei (`tag_date`).
 
### Eficiența formatului Parquet
- `ml-25m/ratings.csv`: **647 MB**
- `processed/ratings.parquet`: **247 MB** *(reducere de ~62% a spațiului pe disc)*
 
---
 
## Obiectivul 2 – Stocare și optimizare în BigQuery (Finalizat)
 
Folder: `02_storage/` (`load_bigquery.sh`, `optimize.sql`, `screenshots/`)
 
Fișierele Parquet au fost urcate în Google Cloud Storage și încărcate în dataset-ul `movielens_db` din **Google BigQuery** (`movies`, `ratings`, `tags`), folosind `--parquet_enable_list_inference=true` pentru a păstra coloana `genres_array` ca tip `ARRAY` (`REPEATED STRING`).
 
Pentru optimizarea interogărilor pe cele 25 de milioane de ratinguri, am creat tabelul `ratings_partitioned`, **partiționat pe an** după `rating_date` și **clusterizat după `movieId`**.
 
### Benchmark de performanță (`2018`, `movieId = 1`)
 
| Tabel interogat | Bytes procesați | Bytes facturați | Durată |
| :--- | :---: | :---: | :---: |
| `movielens_db.ratings` (nepartiționat) | **572.21 MB** | 573 MB | 709 ms |
| `movielens_db.ratings_partitioned` (partiționat + clusterizat) | **334.01 KB** | 10 MB | 213 ms |
 
Optimizarea reduce volumul de date scanate cu **99,94%** și timpul de execuție de peste **3 ori**, returnând exact același rezultat (**1.844 voturi**, media **3.91**).
 
### Capturi de ecran (O2)
 
1. **Tabel nepartiționat (`ratings`) – 572.21 MB procesați, 709 ms:**
   ![Query nepartiționat](02_storage/screenshots/01_query_nepartitionat.png)
 
2. **Tabel optimizat (`ratings_partitioned`) – 334.01 KB procesați, 213 ms:**
   ![Query partiționat](02_storage/screenshots/02_query_partitionat.png)
 
3. **Confirmarea rezultatului (1.844 voturi, media 3.91) și structura `movielens_db`:**
   ![Rezultat query](02_storage/screenshots/03_rezultat_query.png)
 
---
 
## Instrucțiuni de rulare
 
1. **O1 (ETL):** Deschide `O1_MovieLens_ETL.ipynb` în Google Colab și rulează toate celulele (**Runtime → Run all**) pentru a descărca setul de date și a genera fișierele `.parquet` în `processed/`.
2. **O2 (Stocare):** Autentifică sesiunea Colab în Google Cloud, rulează `02_storage/load_bigquery.sh` (setând `PROJECT_ID`), apoi execută `02_storage/optimize.sql` în BigQuery SQL Editor.
 
---
 
## Referințe
- F. Maxwell Harper and Joseph A. Konstan. 2015. *The MovieLens Datasets: History and Context.* ACM Transactions on Interactive Intelligent Systems (TiiS) 5, 4: 19:1–19:19. https://doi.org/10.1145/2827872
