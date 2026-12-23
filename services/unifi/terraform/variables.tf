variable "unifi_api_url" {
  type        = string
  description = "UniFi controller API URL"
}

variable "unifi_username" {
  type        = string
  description = "UniFi controller API user (dedicated local account)"
}

variable "unifi_password" {
  type        = string
  description = "UniFi controller API password"
  sensitive   = true
}
