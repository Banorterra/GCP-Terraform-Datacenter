terraform {
  required_version = ">= 1.9"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    # google_project_service_identity (the Cloud SQL service agent) is only in google-beta.
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
    # time_sleep: waits for new service agents to reach IAM before granting them keys.
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}
