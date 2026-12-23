provider "unifi" {
  username       = var.unifi_username
  password       = var.unifi_password
  api_url        = var.unifi_api_url
  allow_insecure = true # UDM ships a self-signed cert
}

# MAIN LAN (VLAN 2, 10.10.10.0/24) — the estate network.
# The DHCP pool is deliberately .150–.198: everything below .150 and above .198
# is the static/reserved estate (Pi .53, plex .60, HA .80, NAS .95, nodes .101–.103 …).
# 2026-12-23: pool shrunk from .50–.199 which overlapped ~20 statics.
resource "unifi_network" "main" {
  name          = "MAIN"
  network_group = "LAN"
  purpose       = "corporate"
  vlan_id       = 2
  subnet        = "10.10.10.1/24"

  # IPv4 DHCP
  dhcp_enabled = true
  dhcp_start   = "10.10.10.150"
  dhcp_stop    = "10.10.10.198"
  dhcp_lease   = 86400
  dhcp_dns     = ["10.10.10.10", "8.8.8.8", "1.1.1.1"] # Pi-hole VIP first

  # Legacy iPXE network boot (Talos-era leftover; remove = delete these two lines + apply)
  dhcpd_boot_filename = "ipxe.efi"
  dhcpd_boot_server   = "10.10.10.103"

  # IPv6 (SLAAC RA enabled, matching live state)
  ipv6_interface_type      = "none"
  ipv6_ra_enable           = true
  ipv6_ra_priority         = "high"
  ipv6_ra_valid_lifetime   = 0
  ipv6_ra_preferred_lifetime = 14400
  ipv6_pd_start            = "::2"
  ipv6_pd_stop             = "::7d1"
  dhcp_v6_start            = "::2"
  dhcp_v6_stop             = "::7d1"
  dhcp_v6_dns_auto         = true
  dhcp_v6_lease            = 86400

  multicast_dns = true
}

# jtnas reservation — PARKED 2026-12-23: the paultyng/unifi provider cannot parse
# this record on UniFi OS 4 (controller returns dev_id_override as a string, provider
# expects int; also FixedIpAlreadyUsedByClient blocks rewrites while another record
# remembers the IP). The reservation is set and correct on the controller; nas-watch
# (~/.config/nas-watch.py) watches it. Revisit when the provider updates.
# resource "unifi_user" "jtnas" {
#   name                   = "jtnas"
#   mac                    = "00:11:32:e1:2e:ce"
#   fixed_ip               = "10.10.10.95"
#   network_id             = unifi_network.main.id
#   allow_existing         = true
#   skip_forget_on_destroy = true
# }
