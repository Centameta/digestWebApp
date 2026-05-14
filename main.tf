terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

provider "google" {
  project = "digestwebapp"
  region  = "us-central1"
}

# 1. Enable Required APIs
locals {
  services = [
    "run.googleapis.com",
    "sqladmin.googleapis.com",
    "aiplatform.googleapis.com",
    "secretmanager.googleapis.com",
    "cloudscheduler.googleapis.com",
    "pubsub.googleapis.com"
  ]
}

resource "google_project_service" "apis" {
  for_each           = toset(local.services)
  service            = each.key
  disable_on_destroy = false
}

# 2. Service Account for Cloud Run
resource "google_service_account" "cloud_run_sa" {
  account_id   = "rust-digest-service-sa"
  display_name = "Service Account for Rust Digest Cloud Run"
  depends_on   = [google_project_service.apis]
}

# 3. Secret Manager for GitHub Token
resource "google_secret_manager_secret" "github_token" {
  secret_id = "github-personal-access-token"
  replication {
    auto {}
  }
  depends_on = [google_project_service.apis]
}

# 4. Cloud SQL (PostgreSQL)
resource "google_sql_database_instance" "instance" {
  name             = "rust-digest-db-instance"
  region           = "us-central1"
  database_version = "POSTGRES_15"
  settings {
    tier = "db-f1-micro" # Lowest cost tier
  }
  deletion_protection = false 
  depends_on          = [google_project_service.apis]
}

resource "google_sql_database" "database" {
  name     = "rust_digest_db"
  instance = google_sql_database_instance.instance.name
}

# 5. Pub/Sub Topic for Trigger
resource "google_pubsub_topic" "daily_trigger" {
  name       = "daily-rust-digest-trigger"
  depends_on = [google_project_service.apis]
}

# 6. Cloud Run Service (V2)
resource "google_cloud_run_v2_service" "rust_service" {
  name     = "rust-digest-service"
  location = "us-central1"
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.cloud_run_sa.email
    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello" # Placeholder
      env {
        name  = "DB_INSTANCE_CONNECTION_NAME"
        value = google_sql_database_instance.instance.connection_name
      }
      env {
        name  = "GITHUB_TOKEN_SECRET_ID"
        value = google_secret_manager_secret.github_token.secret_id
      }
      volume_mounts {
        name       = "cloudsql"
        mount_path = "/cloudsql"
      }
    }
    volumes {
      name = "cloudsql"
      cloud_sql_instance {
        instances = [google_sql_database_instance.instance.connection_name]
      }
    }
  }

  depends_on = [google_project_service.apis, google_sql_database_instance.instance]
}

# 7. Cloud Scheduler Job
resource "google_cloud_scheduler_job" "daily_job" {
  name      = "daily-rust-digest-job"
  schedule  = "0 9 * * *"
  time_zone = "UTC"

  pubsub_target {
    topic_name = google_pubsub_topic.daily_trigger.id
    data       = base64encode("trigger-run")
  }

  depends_on = [google_project_service.apis]
}

# 8. IAM Permissions for AI and Database
resource "google_project_iam_member" "ai_user" {
  project = "digestwebapp"
  role    = "roles/aiplatform.user"
  member  = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

resource "google_project_iam_member" "sql_client" {
  project = "digestwebapp"
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

resource "google_secret_manager_secret_iam_member" "secret_accessor" {
  secret_id = google_secret_manager_secret.github_token.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}
