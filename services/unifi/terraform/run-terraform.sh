#!/bin/bash
set -e

# Check and unlock the Bitwarden vault if needed
status=$(bw status 2>/dev/null | jq -r '.status // "locked"')
if [ "$status" != "unlocked" ]; then
  echo "🔒 Bitwarden vault is locked. Please enter your master password:"
  export BW_SESSION=$(bw unlock --raw)
fi

# Fetch variables from Vaultwarden item 'unifi-terraform'
export TF_VAR_unifi_api_url=$(bw get item unifi-terraform | jq -r '.fields[] | select(.name=="unifi_api_url").value')
export TF_VAR_unifi_username=$(bw get item unifi-terraform | jq -r '.fields[] | select(.name=="unifi_username").value')
export TF_VAR_unifi_password=$(bw get item unifi-terraform | jq -r '.fields[] | select(.name=="unifi_password").value')

# Run terraform with any passed arguments
terraform "$@"
