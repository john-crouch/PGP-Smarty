#!/bin/bash
#
# generate-keys-local.sh
# Fully automated local PGP key generation with card transfer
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

print_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $*"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $*"; }
print_error() { echo -e "${RED}[ERROR]${NC} $*"; }

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMP_DIR="${SCRIPT_DIR}/.tmp"
EXPORT_PATH="${HOME}/pgp-export"

# Defaults
USER_NAME=""
USER_EMAIL=""
USER_COMMENT=""
ECC_CURVE="nistp256"
EXPIRY="0"
PASSPHRASE=""
TRANSFER_TO_CARD=true
CLEANUP_LOCAL=ask
SKIP_CARD_CHECK=false

usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS]

Fully automated local PGP key generation with smartcard transfer.

REQUIRED:
    --name NAME              Your real name
    --email EMAIL            Your email address

OPTIONAL:
    --comment TEXT           Key comment (optional)
    --curve CURVE            ECC curve (default: nistp256)
                            Options: nistp256, nistp384, nistp521,
                                    brainpoolp256r1, brainpoolp384r1,
                                    brainpoolp512r1
    --expiry DURATION        Key expiration (default: 0 = no expiry)
                            Examples: 0, 1y, 2y, 2025-12-31
    --passphrase PASS        Passphrase for key (default: none)
                            Use "" for no passphrase
    --no-transfer            Don't transfer to card (generate only)
    --cleanup MODE           Cleanup mode after transfer:
                              ask    - Ask user (default)
                              stubs  - Keep master, subkeys as stubs
                              all    - Remove all local secret keys
                              none   - Keep everything local
    --skip-card-check        Don't verify card before transfer
    --export-path PATH       Export directory (default: ~/pgp-export)
    -h, --help               Show this help

EXAMPLES:
    # Basic usage
    $(basename "$0") --name "John Doe" --email "john@example.com"

    # With passphrase and custom curve
    $(basename "$0") --name "Jane Smith" --email "jane@example.com" \\
        --passphrase "MySecurePass123" --curve nistp384

    # Generate only, no card transfer
    $(basename "$0") --name "Bob" --email "bob@test.com" --no-transfer

    # With 2-year expiry and comment
    $(basename "$0") --name "Alice" --email "alice@example.com" \\
        --expiry 2y --comment "Work Key"

PROCESS:
    1. Generate master key + 3 subkeys (sign, encrypt, auth)
    2. Create encrypted backups in ~/pgp-export/
    3. Transfer subkeys to smartcard (requires Admin PIN)
    4. Verify keys on card
    5. Optionally cleanup local keys (backups preserved)

SECURITY:
    • Backups are encrypted (if passphrase set)
    • Keys moved to card (not copied)
    • Original backups always preserved
    • Passphrase in command line visible in process list

EOF
    exit 0
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --name) USER_NAME="$2"; shift 2 ;;
            --email) USER_EMAIL="$2"; shift 2 ;;
            --comment) USER_COMMENT="$2"; shift 2 ;;
            --curve) ECC_CURVE="$2"; shift 2 ;;
            --expiry) EXPIRY="$2"; shift 2 ;;
            --passphrase) PASSPHRASE="$2"; shift 2 ;;
            --no-transfer) TRANSFER_TO_CARD=false; shift ;;
            --cleanup) CLEANUP_LOCAL="$2"; shift 2 ;;
            --skip-card-check) SKIP_CARD_CHECK=true; shift ;;
            --export-path) EXPORT_PATH="$2"; shift 2 ;;
            -h|--help) usage ;;
            *) print_error "Unknown option: $1"; usage ;;
        esac
    done

    # Validate required args
    if [[ -z "$USER_NAME" ]] || [[ -z "$USER_EMAIL" ]]; then
        print_error "Missing required arguments: --name and --email"
        usage
    fi
}

# Source the key generation library
source "${SCRIPT_DIR}/lib-keygen.sh" || {
    print_error "Could not load lib-keygen.sh"
    exit 1
}

main() {
    echo ""
    echo -e "${CYAN}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                                                                ║${NC}"
    echo -e "${CYAN}║     Automated Local PGP Key Generation + Card Transfer        ║${NC}"
    echo -e "${CYAN}║                                                                ║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo ""

    parse_args "$@"

    mkdir -p "$TEMP_DIR"
    mkdir -p "$EXPORT_PATH"

    # Display configuration
    echo -e "${BLUE}Configuration:${NC}"
    echo "  Name: $USER_NAME"
    echo "  Email: $USER_EMAIL"
    [[ -n "$USER_COMMENT" ]] && echo "  Comment: $USER_COMMENT"
    echo "  Curve: $ECC_CURVE"
    echo "  Expiry: $EXPIRY"
    echo "  Passphrase: $([ -n "$PASSPHRASE" ] && echo "Set" || echo "None")"
    echo "  Transfer to card: $TRANSFER_TO_CARD"
    echo "  Export path: $EXPORT_PATH"
    echo ""

    # Confirm
    read -p "Continue with key generation? [y/N]: " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        print_info "Cancelled by user"
        exit 0
    fi

    # Step 1: Generate keys locally
    print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    print_info "Step 1: Generating keys locally"
    print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    if ! generate_keys_local_automated "$USER_NAME" "$USER_EMAIL" "$USER_COMMENT" "$ECC_CURVE" "$EXPIRY" "$PASSPHRASE"; then
        print_error "Key generation failed"
        exit 1
    fi

    # Get generated key ID
    local key_id=$(cat "${TEMP_DIR}/generated_key_id.txt" 2>/dev/null)

    if [[ -z "$key_id" ]]; then
        print_error "Could not determine generated key ID"
        exit 1
    fi

    print_success "Keys generated successfully: $key_id"

    # Display key info
    echo ""
    gpg --list-keys "$key_id"

    # Step 2: Transfer to card (if requested)
    if [[ "$TRANSFER_TO_CARD" == true ]]; then
        echo ""
        print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        print_info "Step 2: Transferring keys to smartcard"
        print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

        # Check card
        if [[ "$SKIP_CARD_CHECK" == false ]]; then
            print_info "Checking for smartcard..."
            if ! gpg --card-status &>/dev/null; then
                print_error "No smartcard detected"
                print_info "Insert card and try again, or use --skip-card-check"
                exit 1
            fi
            print_success "Smartcard detected"
        fi

        # Transfer keys
        if ! transfer_keys_to_card "$key_id"; then
            print_error "Key transfer failed"
            print_info "Keys are still backed up in: $EXPORT_PATH"
            exit 1
        fi

        # Step 3: Verify
        echo ""
        print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        print_info "Step 3: Verifying keys on card"
        print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

        if verify_card_keys; then
            print_success "All keys verified on card"
        else
            print_warning "Could not verify all keys on card"
        fi

        # Step 4: Cleanup
        if [[ "$CLEANUP_LOCAL" == "ask" ]]; then
            echo ""
            print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
            print_info "Step 4: Local key cleanup"
            print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
            echo ""
            print_warning "Your subkeys are now on the card (as stubs locally)"
            print_warning "Master key is still fully on computer"
            echo ""
            echo "Cleanup options:"
            echo "  [1] Keep everything (master + stubs) - RECOMMENDED"
            echo "  [2] Remove all secret keys from computer (backups preserved)"
            echo "  [3] Skip cleanup"
            echo ""
            read -p "Choose [1/2/3]: " cleanup_choice

            case $cleanup_choice in
                1) CLEANUP_LOCAL="stubs" ;;
                2) CLEANUP_LOCAL="all" ;;
                3) CLEANUP_LOCAL="none" ;;
                *) CLEANUP_LOCAL="stubs" ;;
            esac
        fi

        case $CLEANUP_LOCAL in
            all)
                cleanup_local_keys "$key_id" "no"
                ;;
            stubs)
                print_info "Keeping master key and subkey stubs"
                ;;
            none)
                print_info "No cleanup performed"
                ;;
        esac
    fi

    # Final summary
    echo ""
    print_success "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    print_success "Key Generation Complete!"
    print_success "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    print_info "Key ID: $key_id"
    print_info "Backups location: $EXPORT_PATH"
    echo ""
    print_warning "IMPORTANT:"
    print_warning "  • Backup files contain your private keys"
    print_warning "  • Store them securely (encrypted USB, offline storage)"
    print_warning "  • Test the backups before deleting any copies"
    echo ""

    if [[ "$TRANSFER_TO_CARD" == true ]]; then
        print_info "Next steps:"
        print_info "  1. Change card PINs: gpg --card-edit -> admin -> passwd"
        print_info "  2. Test signing: echo 'test' | gpg --clearsign"
        print_info "  3. Distribute public key: $EXPORT_PATH/pgp-public-${key_id}.asc"
    else
        print_info "Keys generated locally only (not transferred to card)"
        print_info "To transfer later, use: transfer_keys_to_card $key_id"
    fi

    echo ""
}

main "$@"