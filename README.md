# Proiect Tehnologii Big Data – P1: MovieLens

**Echipă:** Echipa_C  
**Autori:** Pirvu Andrei-Catalin, Cercelaru Constantin-Catalin  
**Set de date:** [MovieLens 25M (GroupLens)](https://grouplens.org/datasets/movielens/)

---

## Arhitectura soluției

```mermaid
flowchart LR
  A[GroupLens ml-25m] --> B[PySpark ETL - Colab]
  B --> C[Parquet]
  C --> D[GCS]
  D --> E[BigQuery]
  E --> F[O3.1 - Power BI]
  C --> G[O3.2 - Spark MLlib ALS]
```

- **O1 – Colectare și pregătire (ETL):** Apache Spark (`PySpark`) în Google Colab → curățare și export în format columnar **Parquet**.
- **O2 – Stocare:** Google Cloud Storage (GCS) + **Google BigQuery** (`tbd-personal.movielens_db`), cu partiționare și clusterizare.
- **O3 – Scenarii de analiză:**
  - **Scenariul 1 (Finalizat):** Agregări în **BigQuery SQL** + dashboard interactiv în **Power BI** (`O3_analiza.pbix`).
  - **Scenariul 2 (În lucru):** Sistem de recomandare folosind **Spark MLlib (ALS)**.

---

## Structura repository-ului

| Fișier / folder | Conținut |
| :--- | :--- |
| `O1_MovieLens_ETL.ipynb` | Notebook Colab cu ETL-ul PySpark (O1) |
| `02_storage/` | `load_bigquery.sh`, `optimize.sql`, capturi de ecran (O2) |
| `O3_aggregate_tables.sql` | Scriptul BigQuery care creează tabelele agregate pentru Power BI (O3) |
| `O3_analiza.pbix` | Dashboard-ul Power BI (O3, Scenariul 1) |
| `screenshot diagrame.png`, `screenshot tabele.png` | Capturi ale dashboard-ului Power BI |

---

## Justificarea alegerilor tehnice

- **PySpark și formatul Parquet (O1):** Procesarea celor 25 de milioane de ratinguri în PySpark permite curățarea distribuită a datelor. Salvarea în format columnar **Parquet** oferă o reducere de **61,8%** a spațiului pe disc față de CSV și păstrează tipurile de date (inclusiv structuri `ARRAY`), evitând re-parsarea la încărcare.
- **Google BigQuery (O2):** Fiind o soluție *Big Data as a Service* serverless orientată pe coloane, BigQuery elimină necesitatea administrării unui cluster Hadoop și permite interogări analitice rapide direct pe volume mari de date.
- **Partiționare pe an și clusterizare după `movieId`:** Partiționarea după `DATE_TRUNC(rating_date, YEAR)` limitează scanarea la anii relevanți fără a depăși limita de 4.000 de partiții per tabel în BigQuery. Clusterizarea după `movieId` sortează blocurile din fiecare partiție, reducând drastic volumul de date citit la filtrările pe film.
- **Tabele agregate + Power BI (O3 – Scenariul 1):** Pre-agregarea în BigQuery într-un model **Star Schema** cu tabela de dimensiune `dim_genre` permite conectarea rapidă în Power BI și calculul corect al mediilor ponderate prin măsuri DAX, fără a importa 25 de milioane de rânduri brute.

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

Optimizarea reduce volumul de date procesate cu **99,94%** (de la 572,21 MB la 334,01 KB). Ca observație secundară, durata a scăzut de ~3,3 ori în rularea testată *(timpul de execuție variază însă între rulări)*. Interogarea returnează **1.844 voturi** și media
