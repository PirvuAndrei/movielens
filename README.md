# Proiect Tehnologii Big Data – P1: MovieLens
 
**Echipă:** Echipa_C  
**Autori:** Pirvu Andre-Catalin, Cercelaru Constantin-Catalin  
**Set de date:** [MovieLens 25M (GroupLens)](https://grouplens.org/datasets/movielens/)
 
---
 
## Arhitectura soluției
 
```mermaid
flowchart LR
  A[GroupLens ml-25m] --> B[PySpark ETL - Colab]
  B --> C[Parquet]
  C --> D[GCS]
  D --> E[BigQuery]
  E --> F[O3 - Analiză și Vizualizare]
```
 
- **O1 – Colectare și pregătire (ETL):** Apache Spark (`PySpark`) în Google Colab → curățare și export în format columnar **Parquet**.
- **O2 – Stocare:** Google Cloud Storage (GCS) + **Google BigQuery** (`tbd-personal.movielens_db`), cu partiționare și clusterizare.
- **O3 – Scenarii de analiză (în lucru):** Analiză exploratorie (BigQuery SQL) + vizualizare interactivă (**Looker Studio**) și sistem de recomandare (**Spark MLlib – ALS**).
 
---
 
## Justificarea alegerilor tehnice
 
- **PySpark și formatul Parquet (O1):** Procesarea celor 25 de milioane de ratinguri în PySpark permite curățarea distribuită a datelor. Salvarea în format columnar **Parquet** oferă o reducere de **61,8%** a spațiului pe disc față de CSV și păstrează tipurile de date (inclusiv structuri `ARRAY`), evitând re-parsarea la încărcare.
- **Google BigQuery (O2):** Fiind o soluție *Big Data as a Service* serverless orientată pe coloane, BigQuery elimină necesitatea administrării unui cluster Hadoop și permite interogări analitice rapide direct pe volume mari de date.
- **Partiționare pe an și clusterizare după `movieId`:** Partiționarea după `DATE_TRUNC(rating_date, YEAR)` limitează scanarea la anii relevanți fără a depăși limita de 4.000 de partiții per tabel în BigQuery. Clusterizarea după `movieId` sortează blocurile din fiecare partiție, reducând drastic volumul de date citit la filtrările pe film.
 
---
 
## Obiectivul 1 – Colectare și pregătire (Finalizat)
 
Fișier: `O1_MovieLens_ETL.ipynb`
 
### Transformări aplicate în PySpark
- **`movies.csv` (62.423 înregistrări):** extragerea anului (`release_year`) din titlu prin regex, curățarea titlului (`clean_title`) și împărțirea genurilor în `genres_array`.
- **`ratings.csv` (25.000.095 înregistrări):** eliminarea valorilor nule sau invalide (în afara `[0,5; 5,0]`) și conversia `timestamp` în `rating_timestamp`, `rating_date` și `rating_year`.
- **`tags.csv` (1.093.360 înregistrări):** normalizarea textului (`lower`, `trim`), eliminarea valorilor goale și conversia datei (`tag_date`).
 
### Eficiența formatului Parquet
- `ml-25m/ratings.csv`: **647 MB**
- `processed/ratings.parquet`: **247 MB** *(reducere de **61,8%** a spațiului pe disc)*
 
---
 
## Obiectivul 2 – Stocare și optimizare în BigQuery (Finalizat)
 
Folder: `02_storage/` (`load_bigquery.sh`, `optimize.sql`, `screenshots/`)
 
Fișierele Parquet au fost urcate în Google Cloud Storage și încărcate în dataset-ul `movielens_db` din **Google BigQuery** (`movies`, `ratings`, `tags`), folosind `--parquet_enable_list_inference=true` pentru a păstra coloana `genres_array` ca tip `ARRAY` (`REPEATED STRING`). Integritatea datelor a fost verificată prin `SELECT COUNT(*)` pe toate cele trei tabele.
 
Pentru optimizarea interogărilor pe cele 25 de milioane de ratinguri, am creat tabelul `ratings_partitioned`, **partiționat pe an** după `rating_date` și **clusterizat după `movieId`**.
 
### Benchmark de performanță (`2018`, `movieId = 1`)
 
| Tabel interogat | Bytes procesați | Bytes facturați | Durată *(orientativă)* |
| :--- | :---: | :---: | :---: |
| `movielens_db.ratings` (nepartiționat) | **572,21 MB** | 573 MB | 709 ms |
| `movielens_db.ratings_partitioned` (partiționat + clusterizat) | **334,01 KB** | 10 MB | 213 ms |
 
Optimizarea reduce volumul de date procesate cu **99,94%** (de la 572,21 MB la 334,01 KB). Ca observație secundară, durata a scăzut de ~3,3 ori în rularea testată *(timpul de execuție variază însă între rulări)*. Interogarea returnează **1.844 voturi** și media **3,91**.
 
### Capturi de ecran (O2)
 
1. **Tabel nepartiționat (`ratings`) – 572,21 MB procesați (709 ms):**
   ![Query nepartiționat](02_storage/screenshots/01_query_nepartitionat.png)
 
2. **Tabel optimizat (`ratings_partitioned`) – 334,01 KB procesați (213 ms):**
   ![Query partiționat](02_storage/screenshots/02_query_partitionat.png)
 
3. **Rezultatul interogării (1.844 voturi, media 3,91) și structura `movielens_db`:**
   ![Rezultat query](02_storage/screenshots/03_rezultat_query.png)
 
---
 
## Obiectivul 3 – Scenarii de analiză (În lucru)
 
Urmează implementarea a două scenarii distincte (câte unul per membru): analiză exploratorie în **BigQuery SQL** cu dashboard **Looker Studio** și un sistem de recomandare folosind **Spark MLlib (ALS)**.
 
---
 
## Instrucțiuni de rulare
 
1. **O1 (ETL):** Deschide `O1_MovieLens_ETL.ipynb` în Google Colab și rulează toate celulele (**Runtime → Run all**) pentru a descărca setul de date și a genera fișierele `.parquet` în folderul `processed/`.
2. **O2 (Stocare):** Autentifică sesiunea în Google Cloud, setează variabila `PROJECT_ID` în `02_storage/load_bigquery.sh` și rulează scriptul **din directorul care conține folderul `processed/`**. Apoi execută `02_storage/optimize.sql` în BigQuery SQL Editor.
 
---
 
## Referințe
- F. Maxwell Harper and Joseph A. Konstan. 2015. *The MovieLens Datasets: History and Context.* ACM Transactions on Interactive Intelligent Systems (TiiS) 5, 4: 19:1–19:19. https://doi.org/10.1145/2827872
