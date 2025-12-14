#!/usr/bin/env bash
set -euo pipefail

# -------------------------
# Validation
# -------------------------
: "${AZP_URL:?Missing AZP_URL}"
: "${AZP_TOKEN:?Missing AZP_TOKEN}"

AZP_POOL="${AZP_POOL:-Default}"
AZP_AGENT_NAME="${AZP_AGENT_NAME:-$(hostname)}"

# Elke agent krijgt eigen work dir
AZP_WORK_BASE="${AZP_WORK:-/azp/_work}"
AZP_WORK="${AZP_WORK_BASE}/${AZP_AGENT_NAME}"

mkdir -p "${AZP_WORK}"

cd /azp

# -------------------------
# Token handling
# -------------------------
AZP_TOKEN_FILE="/azp/.token"
echo -n "${AZP_TOKEN}" > "${AZP_TOKEN_FILE}"
unset AZP_TOKEN
export VSO_AGENT_IGNORE="AZP_TOKEN,AZP_TOKEN_FILE"

# -------------------------
# Cleanup handler (VERY IMPORTANT)
# -------------------------
cleanup() {
  echo "Removing Azure DevOps agent ${AZP_AGENT_NAME}..."
  if [ -d /azp/agent ]; then
    /azp/agent/config.sh remove --unattended \
      --auth PAT \
      --token "$(cat "${AZP_TOKEN_FILE}")" || true
  fi
}
trap cleanup EXIT INT TERM

# -------------------------
# Agent install / config
# -------------------------
AGENT_DIR="/azp/agent"
CONFIG_MARKER="/azp/.agent_configured_${AZP_AGENT_NAME}"

print_header() {
  echo -e "\n\033[1;36m$1\033[0m\n"
}

if [ ! -f "${CONFIG_MARKER}" ]; then
  print_header "1. Determining matching Azure Pipelines agent..."

  mkdir -p "${AGENT_DIR}"
  cd "${AGENT_DIR}"

  AZP_AGENT_PACKAGES=$(curl -LsS \
    -u user:"$(cat "${AZP_TOKEN_FILE}")" \
    -H "Accept:application/json" \
    "${AZP_URL}/_apis/distributedtask/packages/agent?platform=${TARGETARCH}&top=1")

  AZP_AGENT_PACKAGE_LATEST_URL=$(echo "${AZP_AGENT_PACKAGES}" | jq -r ".value[0].downloadUrl")

  if [ -z "${AZP_AGENT_PACKAGE_LATEST_URL}" ] || [ "${AZP_AGENT_PACKAGE_LATEST_URL}" = "null" ]; then
    echo 1>&2 "error: could not determine a matching Azure Pipelines agent"
    exit 1
  fi

  print_header "2. Downloading and installing Azure Pipelines agent..."
  curl -LsS "${AZP_AGENT_PACKAGE_LATEST_URL}" -o agent.tar.gz
  tar -zxf agent.tar.gz
  rm agent.tar.gz

  print_header "3. Configuring Azure Pipelines agent..."
  ./config.sh --unattended \
    --agent "${AZP_AGENT_NAME}" \
    --url "${AZP_URL}" \
    --auth PAT \
    --token "$(cat "${AZP_TOKEN_FILE}")" \
    --pool "${AZP_POOL}" \
    --work "${AZP_WORK}" \
    --replace

  touch "${CONFIG_MARKER}"
else
  print_header "Agent ${AZP_AGENT_NAME} already configured."
  cd "${AGENT_DIR}"
fi

# -------------------------
# Run agent
# -------------------------
print_header "4. Running Azure Pipelines agent ${AZP_AGENT_NAME}..."
./run.sh