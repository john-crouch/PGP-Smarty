#!/bin/bash
#
# setup-pgp-javacard-safe.sh
# Safe wrapper that pauses before any destructive operations
#

set -e
set -u

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}"
cat << 'EOF'
╔════════════════════════════════════════════════════════════════╗
║                                                                ║
║          PGP JavaCard Configuration (SAFE MODE)                ║
║                                                                ║
║  This will ONLY check the card reader and card status.        ║
║  No modifications will be made without explicit confirmation.  ║
║                                                                ║
╚════════════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMP_DIR="${SCRIPT_DIR}/.tmp"
GP_JAR="${TEMP_DIR}/gp.jar"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}Error: This script needs root privileges to access the card reader.${NC}"
    echo "Please run: sudo $0"
    exit 1
fi

echo -e "${BLUE}[1/5] Starting PC/SC daemon...${NC}"
systemctl start pcscd 2>/dev/null || true
sleep 2

if systemctl is-active --quiet pcscd; then
    echo -e "${GREEN}✓ pcscd is running${NC}"
else
    echo -e "${YELLOW}⚠ pcscd failed to start, trying direct start...${NC}"
    pcscd
    sleep 2
fi

echo ""
echo -e "${BLUE}[2/5] Checking for card reader...${NC}"
if lsusb | grep -qi "smart.*card\|reader\|ccid"; then
    echo -e "${GREEN}✓ Card reader detected:${NC}"
    lsusb | grep -iE "smart|card|reader|ccid"
else
    echo -e "${RED}✗ No card reader found${NC}"
    exit 1
fi

echo ""
echo -e "${BLUE}[3/5] Checking GlobalPlatformPro...${NC}"
if [[ ! -f "$GP_JAR" ]]; then
    echo -e "${YELLOW}Downloading GlobalPlatformPro...${NC}"
    mkdir -p "$TEMP_DIR"
    wget -q --show-progress -O "$GP_JAR" \
        "https://github.com/martinpaljak/GlobalPlatformPro/releases/latest/download/gp.jar"
fi

if [[ -f "$GP_JAR" ]]; then
    echo -e "${GREEN}✓ GlobalPlatformPro ready${NC}"
else
    echo -e "${RED}✗ Failed to get GlobalPlatformPro${NC}"
    exit 1
fi

echo ""
echo -e "${BLUE}[4/5] Killing any existing GPG daemons to free the reader...${NC}"
gpgconf --kill all 2>/dev/null || true
sleep 2

echo ""
echo -e "${BLUE}[5/5] Attempting to read card information...${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# Try to list card info
if java -jar "$GP_JAR" -l 2>&1 | tee /tmp/gp-output.txt; then
    echo ""
    echo -e "${GREEN}✓ Successfully communicated with card!${NC}"
else
    EXIT_CODE=${PIPESTATUS[0]}
    echo ""
    echo -e "${YELLOW}⚠ Card communication status: exit code $EXIT_CODE${NC}"
fi

echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# Check what we found
if grep -qi "error\|failed" /tmp/gp-output.txt; then
    echo -e "${YELLOW}Some errors were encountered. This might mean:${NC}"
    echo "  • Card is not inserted properly"
    echo "  • Card is not a JavaCard"
    echo "  • Card uses non-default keys"
    echo "  • Card is locked or in an error state"
    echo ""
fi

# Check if we got card info
if grep -qi "ISD AID\|CPLC" /tmp/gp-output.txt; then
    echo -e "${GREEN}════════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}Card detected and readable!${NC}"
    echo -e "${GREEN}════════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "${YELLOW}IMPORTANT: No changes have been made to your card.${NC}"
    echo ""
    echo -e "${BLUE}What would you like to do?${NC}"
    echo ""
    echo "  1. View detailed card info (safe, read-only)"
    echo "  2. Try to detect OpenPGP applet (safe, read-only)"
    echo "  3. Exit without changes"
    echo ""
    echo -e "${RED}Destructive operations (require explicit confirmation):${NC}"
    echo "  4. Factory reset card (ERASES ALL DATA)"
    echo "  5. Install SmartPGP applet (installs software on card)"
    echo "  6. Run full setup (complete configuration)"
    echo ""
else
    echo -e "${YELLOW}════════════════════════════════════════════════════════════════${NC}"
    echo -e "${YELLOW}Unable to fully read card information${NC}"
    echo -e "${YELLOW}════════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "This is normal and could mean:"
    echo "  • Card uses non-default GlobalPlatform keys"
    echo "  • Card already has an OpenPGP applet (use GPG instead)"
    echo "  • Card needs special initialization"
    echo ""
    echo -e "${BLUE}Would you like to try GPG to check for OpenPGP applet? (y/n)${NC}"
fi

echo ""
echo -e "${CYAN}════════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}Safe check complete - no modifications made${NC}"
echo -e "${CYAN}════════════════════════════════════════════════════════════════${NC}"
echo ""

# Also try GPG
echo -e "${BLUE}Attempting GPG card status (will show if OpenPGP applet exists)...${NC}"
echo ""

if timeout 5 gpg --card-status 2>&1 | tee /tmp/gpg-output.txt; then
    echo ""
    echo -e "${GREEN}✓ OpenPGP applet detected!${NC}"
    echo ""
    echo "Your card already has an OpenPGP applet installed."
    echo "You can use it with: gpg --card-edit"
else
    echo ""
    echo -e "${YELLOW}No OpenPGP applet detected (this is normal for a blank card)${NC}"
fi

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Summary:${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

if [[ -f /tmp/gp-output.txt ]]; then
    echo -e "${BLUE}Card Reader:${NC} Detected"
    if grep -qi "ISD AID" /tmp/gp-output.txt; then
        echo -e "${BLUE}JavaCard:${NC} Detected and readable"
        grep -i "ISD AID" /tmp/gp-output.txt | head -3
    else
        echo -e "${BLUE}JavaCard:${NC} Present but limited access"
    fi
fi

if [[ -f /tmp/gpg-output.txt ]] && grep -qi "Application ID" /tmp/gpg-output.txt; then
    echo -e "${BLUE}OpenPGP Applet:${NC} Installed"
    grep "Application ID" /tmp/gpg-output.txt
else
    echo -e "${BLUE}OpenPGP Applet:${NC} Not detected"
fi

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "${YELLOW}No modifications have been made to your card.${NC}"
echo ""
echo "Next steps:"
echo "  • Review the output above"
echo "  • If you want to proceed with setup, run: sudo ./setup-pgp-javacard.sh"
echo "  • If you want more info, check /tmp/gp-output.txt and /tmp/gpg-output.txt"
echo ""