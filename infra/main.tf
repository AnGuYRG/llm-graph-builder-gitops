terraform {
  required_version = ">= 1.8, < 2.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.40"
    }
  }
}
variable "project" { default = "project-d815a13d-b20d-454e-81d" }
variable "region" { default = "europe-west1" }
variable "confirm_paid_gke" {
  type    = bool
  default = false
  validation {
    condition     = var.confirm_paid_gke
    error_message = "GKE creates billable workloads; set confirm_paid_gke only after cost approval."
  }
}
provider "google" {
  project = var.project
  region  = var.region
}
data "google_project" "current" { project_id = var.project }
resource "google_project_service" "api" {
  for_each           = toset(["container.googleapis.com", "compute.googleapis.com", "iam.googleapis.com", "secretmanager.googleapis.com", "artifactregistry.googleapis.com", "aiplatform.googleapis.com"])
  service            = each.key
  disable_on_destroy = false
}
resource "google_compute_network" "gitops" {
  name                    = "graph-builder-gitops"
  auto_create_subnetworks = false
  depends_on              = [google_project_service.api]
}
resource "google_compute_subnetwork" "gitops" {
  name                     = "graph-builder-gitops"
  network                  = google_compute_network.gitops.id
  region                   = var.region
  ip_cidr_range            = "10.44.0.0/24"
  private_ip_google_access = true
  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = "10.45.0.0/16"
  }
  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = "10.46.0.0/20"
  }
}
resource "google_service_account" "nodes" {
  account_id   = "graph-builder-gke-nodes"
  display_name = "Graph Builder GitOps GKE node identity"
}
resource "google_project_iam_member" "node_role" {
  project = var.project
  role    = "roles/container.defaultNodeServiceAccount"
  member  = "serviceAccount:${google_service_account.nodes.email}"
}
resource "google_artifact_registry_repository_iam_member" "node_pull" {
  location   = var.region
  repository = "graph-builder"
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${google_service_account.nodes.email}"
}
resource "google_container_cluster" "gitops" {
  name                = "graph-builder-gitops"
  location            = var.region
  enable_autopilot    = true
  deletion_protection = true
  network             = google_compute_network.gitops.id
  subnetwork          = google_compute_subnetwork.gitops.id
  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }
  release_channel { channel = "REGULAR" }
  node_config { service_account = google_service_account.nodes.email }
  secret_manager_config { enabled = true }
  depends_on = [google_project_iam_member.node_role, google_artifact_registry_repository_iam_member.node_pull]
}
locals {
  workload = "principal://iam.googleapis.com/projects/${data.google_project.current.number}/locations/global/workloadIdentityPools/${var.project}.svc.id.goog/subject/ns/graph-builder-stage/sa/graph-builder"
}
resource "google_secret_manager_secret_iam_member" "aura" {
  secret_id  = "graph-builder-aura-managed"
  role       = "roles/secretmanager.secretAccessor"
  member     = local.workload
  depends_on = [google_container_cluster.gitops]
}
resource "google_project_iam_member" "vertex" {
  project    = var.project
  role       = "roles/aiplatform.user"
  member     = local.workload
  depends_on = [google_container_cluster.gitops]
}
output "cluster_name" { value = google_container_cluster.gitops.name }
