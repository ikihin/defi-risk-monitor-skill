#!/usr/bin/env bash
set -euo pipefail

# ─────────────────────────────────────────────────────────────
# DeFi Risk Monitor Skill — Installer
# ─────────────────────────────────────────────────────────────

REPO_URL="https://github.com/ikihin/defi-risk-monitor-skill"
SKILL_NAME="defi-risk-monitor"
INSTALL_DIR="${HOME}/.claude/skills/${SKILL_NAME}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Flags
AUTO_YES=false

while [[ $# -gt 0 ]]; do
  case $1 in
    -y|--yes) AUTO_YES=true; shift ;;
    -h|--help)
      echo "Usage: install.sh [-y|--yes] [-h|--help]"
      echo "  -y, --yes    Skip confirmation prompts"
      echo "  -h, --help   Show this help message"
      exit 0
      ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

# Banner
echo -e "${CYAN}"
cat << 'EOF'
  ╔══════════════════════════════════════════╗
  ║     DeFi Risk Monitor Skill             ║
  ║     ─────────────────────────           ║
  ║     Protocol Risk Assessment            ║
  ║     Rug-Pull Detection                  ║
  ║     Liquidity Analysis                  ║
  ║                                         ║
  ║     For Solana AI Kit                   ║
  ╚══════════════════════════════════════════╝
EOF
echo -e "${NC}"

echo -e "${BLUE}Installing DeFi Risk Monitor Skill...${NC}"
echo ""

# Check prerequisites
if ! command -v git &> /dev/null; then
  echo -e "${RED}Error: git is required but not installed.${NC}"
  exit 1
fi

# Confirm installation
if [ "$AUTO_YES" = false ]; then
  echo -e "This will install the skill to: ${YELLOW}${INSTALL_DIR}${NC}"
  echo ""
  read -p "Continue? (y/N) " -n 1 -r
  echo ""
  if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Installation cancelled."
    exit 0
  fi
fi

# Create install directory
mkdir -p "${INSTALL_DIR}"

# Determine source
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -f "${SCRIPT_DIR}/CLAUDE.md" ]; then
  # Installing from local clone
  echo -e "${GREEN}Installing from local source...${NC}"
  SOURCE_DIR="${SCRIPT_DIR}"
else
  # Clone from remote
  echo -e "${GREEN}Cloning from ${REPO_URL}...${NC}"
  TMP_DIR=$(mktemp -d)
  git clone --depth 1 "${REPO_URL}" "${TMP_DIR}" 2>/dev/null
  SOURCE_DIR="${TMP_DIR}"
fi

# Copy skill files
echo -e "${BLUE}Copying skill files...${NC}"

# Core files
cp "${SOURCE_DIR}/CLAUDE.md" "${INSTALL_DIR}/"

# Skill directory
mkdir -p "${INSTALL_DIR}/skill"
cp "${SOURCE_DIR}/skill/"*.md "${INSTALL_DIR}/skill/"

# Agents
mkdir -p "${INSTALL_DIR}/agents"
cp "${SOURCE_DIR}/agents/"*.md "${INSTALL_DIR}/agents/"

# Commands
mkdir -p "${INSTALL_DIR}/commands"
cp "${SOURCE_DIR}/commands/"*.md "${INSTALL_DIR}/commands/"

# Rules
mkdir -p "${INSTALL_DIR}/rules"
cp "${SOURCE_DIR}/rules/"*.md "${INSTALL_DIR}/rules/"

# Cleanup temp directory if used
if [ -n "${TMP_DIR:-}" ] && [ -d "${TMP_DIR}" ]; then
  rm -rf "${TMP_DIR}"
fi

echo ""
echo -e "${GREEN}✓ Installation complete!${NC}"
echo ""
echo -e "Installed to: ${YELLOW}${INSTALL_DIR}${NC}"
echo ""
echo -e "${CYAN}Available commands:${NC}"
echo "  /risk-score <protocol|token|program>  — Full risk scorecard"
echo "  /rug-check <token|program>            — Rug-pull detection"
echo "  /liquidity-check <pool|token>         — Liquidity assessment"
echo ""
echo -e "${CYAN}Available agents:${NC}"
echo "  risk-analyst       — Comprehensive protocol assessment"
echo "  rug-detector       — Forensic scam detection"
echo "  liquidity-monitor  — Pool depth analysis"
echo ""
echo -e "${CYAN}Example prompts:${NC}"
echo '  "Run a risk score on Jupiter"'
echo '  "Is this token safe? EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v"'
echo '  "Check liquidity depth for SOL/USDC on Orca"'
echo ""
echo -e "${BLUE}For Solana AI Kit integration, add as submodule:${NC}"
echo "  git submodule add ${REPO_URL} .claude/skills/ext/defi-risk-monitor"
echo ""
