variable "app_name" {
  description = "Nom global de l'application"
  type        = string
  default     = "notes-app"
}

variable "db_password" {
  description = "Mot de passe de la base de données"
  type        = string
  default     = "password"
  sensitive   = true
}

variable "db_name" {
  description = "Nom de la base de données"
  type        = string
  default     = "notes"
}

variable "db_user" {
  description = "Utilisateur de la base de données"
  type        = string
  default     = "postgres"
}

variable "ingress_host" {
  description = "Nom de domaine complet utilisé par l'Ingress"
  type        = string
  default     = "notes.127.0.0.1.nip.io"
}

variable "node_env" {
  description = "Environnement de déploiement"
  type        = string
  default     = "production"
}

variable "replicas" {
  description = "Nombre de répliques pour les pods"
  type        = number
  default     = 1
}