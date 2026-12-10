variable "db_vip" {
  type        = string
  description = "The Floating VIP pointing to HAProxy"
}

variable "db_password" {
  type        = string
  sensitive   = true
}



variable "vaultwarden_db_password" {
  type      = string
  sensitive = true
}

variable "penpot_db_password" {
  description = "Password for the Penpot PostgreSQL user"
  type        = string
  sensitive   = true
}

variable "paperless_db_password" {
  description = "Password for the Paperless Ngx PostgreSQL user"
  type        = string
  sensitive   = true
}

variable "pacs_db_password" {
  description = "Password for the PACS demo PostgreSQL user"
  type        = string
  sensitive   = true
}

variable "pacs_repl_password" {
  description = "Password for the PACS replication role (logical replication out of the cluster)"
  type        = string
  sensitive   = true
}
