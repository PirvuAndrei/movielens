%%bash
set -e
 
PROJECT_ID="tbd-personal"
BUCKET_NAME="movielens-tbd-${PROJECT_ID}"
 
gcloud config set project "$PROJECT_ID"
gcloud services enable storage.googleapis.com bigquery.googleapis.com
 
gcloud storage buckets create "gs://${BUCKET_NAME}" --location=US || true
gcloud storage cp -r processed/movies.parquet "gs://${BUCKET_NAME}/processed/"
gcloud storage cp -r processed/ratings.parquet "gs://${BUCKET_NAME}/processed/"
gcloud storage cp -r processed/tags.parquet "gs://${BUCKET_NAME}/processed/"
 
bq --location=US mk -d -f "${PROJECT_ID}:movielens_db"
 
bq load --replace --source_format=PARQUET --parquet_enable_list_inference=true "${PROJECT_ID}:movielens_db.movies" "gs://${BUCKET_NAME}/processed/movies.parquet/*.parquet"
bq load --replace --source_format=PARQUET --parquet_enable_list_inference=true "${PROJECT_ID}:movielens_db.ratings" "gs://${BUCKET_NAME}/processed/ratings.parquet/*.parquet"
bq load --replace --source_format=PARQUET --parquet_enable_list_inference=true "${PROJECT_ID}:movielens_db.tags" "gs://${BUCKET_NAME}/processed/tags.parquet/*.parquet"
 
bq ls "${PROJECT_ID}:movielens_db"
