terraform {
  required_providers {
    kubernetes = {
      source = "hashicorp/kubernetes"
    }
  }
}

provider "kubernetes" {
  config_path = "~/.kube/config"
}

# 0. Persistance (PVC)
# Obligatoire pour la "persistance volume" demandée dans le sujet
resource "kubernetes_persistent_volume_claim" "db_pvc" {
  metadata {
    name = "postgres-pvc"
  }
  spec {
    access_modes = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = "1Gi"
      }
    }
  }
}

# 1. Base de données (Avec Persistance)
resource "kubernetes_deployment" "db" {
  metadata { name = "notes-db" }
  spec {
    replicas = var.replicas
    selector { match_labels = { app = "notes-db" } }
    template {
      metadata { labels = { app = "notes-db" } }
      spec {
        container {
          image = "postgres:13"
          name  = "postgres"
          env {
            name  = "POSTGRES_USER"
            value = var.db_user
          }
          env {
            name  = "POSTGRES_PASSWORD"
            value = var.db_password
          }
          env {
            name  = "POSTGRES_DB"
            value = var.db_name
          }
          # Montage du volume pour la persistance
          volume_mount {
            mount_path = "/var/lib/postgresql/data"
            name       = "postgres-storage"
          }
        }
        # Lien avec le PVC créé plus haut
        volume {
          name = "postgres-storage"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim.db_pvc.metadata.0.name
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "db" {
  metadata { name = "notes-db" }
  spec {
    selector = { app = "notes-db" }
    port {
      port        = 5432
      target_port = 5432
    }
  }
}

resource "kubernetes_secret" "db_credentials" {
  metadata { name = "notes-db-secret" }
  string_data = {
    DB_HOST     = kubernetes_service.db.metadata[0].name
    DB_NAME     = var.db_name
    DB_USER     = var.db_user
    DB_PASSWORD = var.db_password
  }
}

# 2. API Backend
resource "kubernetes_deployment" "api" {
  metadata { name = "notes-api" }
  spec {
    replicas = var.replicas
    selector { match_labels = { app = "notes-api" } }
    template {
      metadata { labels = { app = "notes-api" } }
      spec {
        container {
          image = "notes-api:latest"
          name  = "api"
          image_pull_policy = "Never" # Important pour Minikube local
          env {
            name = "DB_HOST"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.db_credentials.metadata[0].name
                key  = "DB_HOST"
              }
            }
          }
          env {
            name = "DB_NAME"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.db_credentials.metadata[0].name
                key  = "DB_NAME"
              }
            }
          }
          env {
            name = "DB_USER"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.db_credentials.metadata[0].name
                key  = "DB_USER"
              }
            }
          }
          env {
            name = "DB_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.db_credentials.metadata[0].name
                key  = "DB_PASSWORD"
              }
            }
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "api" {
  metadata { name = "notes-api" }
  spec {
    selector = { app = "notes-api" }
    port {
      port        = 5000
      target_port = 5000
    }
  }
}

# 3. Frontend
resource "kubernetes_deployment" "frontend" {
  metadata { name = "notes-frontend" }
  spec {
    replicas = var.replicas
    selector { match_labels = { app = "notes-frontend" } }
    template {
      metadata { labels = { app = "notes-frontend" } }
      spec {
        container {
          image = "notes-frontend:latest"
          name  = "frontend"
          image_pull_policy = "Never" # Important pour Minikube local
        }
      }
    }
  }
}

resource "kubernetes_service" "frontend" {
  metadata { name = "notes-frontend" }
  spec {
    selector = { app = "notes-frontend" }
    port {
      port        = 80
      target_port = 80
    }
  }
}

# 4. Ingress
resource "kubernetes_ingress_v1" "ingress" {
  metadata {
    name = "notes-ingress"
    annotations = {
      "nginx.ingress.kubernetes.io/rewrite-target" = "/$2"
      "nginx.ingress.kubernetes.io/use-regex" = "true"
    }
  }
  spec {
    ingress_class_name = "nginx"
    rule {
      host = var.ingress_host # Configuration dynamique pour URL nip.io
      http {
        path {
          path = "/api(/|$)(.*)"
          path_type = "ImplementationSpecific"
          backend {
            service {
              name = "notes-api"
              port { number = 5000 }
            }
          }
        }
        path {
          path = "/()(.*)"
          path_type = "ImplementationSpecific"
          backend {
            service {
              name = "notes-frontend"
              port { number = 80 }
            }
          }
        }
      }
    }
  }
}