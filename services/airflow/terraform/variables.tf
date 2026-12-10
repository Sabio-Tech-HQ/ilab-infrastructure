variable "proxmox_api_url" {
  type = string
}

variable "proxmox_api_token_id" {
  type = string
}

variable "proxmox_api_token_secret" {
  type      = string
  sensitive = true
}

variable "ssh_public_keys" {
  type = list(string)
}

variable "ssh_password" {
  description = "Password for the container's jthairu user"
  type        = string
  sensitive   = true
  default     = ""
}

variable "ssh_user" {
  type    = string
  default = "jthairu"
}

variable "airflow_ip" {
  description = "The static IP of the airflow-01 LXC"
  type        = string
  default     = "10.10.10.210"
}
