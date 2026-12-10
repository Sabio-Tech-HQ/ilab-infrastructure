#!/bin/bash
set -e

# ------------------------------------------------------------
# Bitwarden initialization
# ------------------------------------------------------------

status=$(bw status 2>/dev/null | jq -r '.status // "locked"')

if [ "$status" != "unlocked" ]; then
    echo "🔒 Bitwarden vault is locked. Please enter your master password:"
    export BW_SESSION=$(bw unlock --raw)
fi

# ------------------------------------------------------------
# Retrieve the deployment secrets from vault item 'airflow-ansible'
# ------------------------------------------------------------

field() {
  bw get item airflow-ansible | jq -r --arg name "$1" '.fields[] | select(.name==$name).value'
}

export ANSIBLE_BECOME_PASS="$(field become_password)"

# ------------------------------------------------------------
# Validate secrets
# ------------------------------------------------------------

for name in AIRFLOW_DB_PASSWORD AIRFLOW_ADMIN_PASSWORD AIRFLOW_FERNET_KEY AIRFLOW_API_SECRET_KEY AIRFLOW_JWT_SECRET PACS_HOME_DATABASE_URL PACS_RDS_DATABASE_URL; do
  value="$(field "$name")"
  if [ -z "$value" ] || [ "$value" = "null" ]; then
    echo "ERROR: $name not found in Bitwarden under airflow-ansible."
    exit 1
  fi
done

# ------------------------------------------------------------
# Run Ansible (secrets are passed through a private file, not the command line)
# ------------------------------------------------------------

umask 077
extra_vars="$(mktemp)"
trap 'rm -f "$extra_vars"' EXIT

bw get item airflow-ansible | jq --arg become "$ANSIBLE_BECOME_PASS" '{
  AIRFLOW_DB_PASSWORD: (.fields[] | select(.name=="AIRFLOW_DB_PASSWORD").value),
  AIRFLOW_ADMIN_PASSWORD: (.fields[] | select(.name=="AIRFLOW_ADMIN_PASSWORD").value),
  AIRFLOW_FERNET_KEY: (.fields[] | select(.name=="AIRFLOW_FERNET_KEY").value),
  AIRFLOW_API_SECRET_KEY: (.fields[] | select(.name=="AIRFLOW_API_SECRET_KEY").value),
  AIRFLOW_JWT_SECRET: (.fields[] | select(.name=="AIRFLOW_JWT_SECRET").value),
  PACS_HOME_DATABASE_URL: (.fields[] | select(.name=="PACS_HOME_DATABASE_URL").value),
  PACS_RDS_DATABASE_URL: (.fields[] | select(.name=="PACS_RDS_DATABASE_URL").value)
}' > "$extra_vars"

ansible-playbook "$@" --extra-vars "@$extra_vars"
