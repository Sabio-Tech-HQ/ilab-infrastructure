# --- New Master Superuser ---
resource "postgresql_role" "jthairu" {
  name      = "jthairu"
  login     = true
  password  = var.db_password
  superuser = true
}

# --- Vaultwarden ---
resource "postgresql_role" "vaultwarden" {
  name     = "vaultwarden"
  login    = true
  password = var.vaultwarden_db_password
}

resource "postgresql_database" "vaultwarden" {
  name  = "vaultwarden"
  owner = postgresql_role.vaultwarden.name
}

# --- Penpot ---
resource "postgresql_role" "penpot" {
  name     = "penpot"
  login    = true
  password = var.penpot_db_password
}

resource "postgresql_database" "penpot" {
  name  = "penpot"
  owner = postgresql_role.penpot.name
}


# --- Paperless ---
resource "postgresql_role" "paperless" {
  name     = "paperless"
  login    = true
  password = var.paperless_db_password
}

resource "postgresql_database" "paperless" {
  name  = "paperless"
  owner = postgresql_role.paperless.name
}

resource "postgresql_role" "pacs" {
  name     = "pacs"
  login    = true
  password = var.pacs_db_password
}

resource "postgresql_database" "pacs" {
  name  = "pacs"
  owner = postgresql_role.pacs.name
}

resource "postgresql_role" "pacs_repl" {
  name        = "pacs_repl"
  login       = true
  replication = true
  password    = var.pacs_repl_password
}
