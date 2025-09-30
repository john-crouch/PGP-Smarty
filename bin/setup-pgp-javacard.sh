#!/bin/bash
#
# setup-pgp-javacard.sh
# Complete automation script for configuring JCOP 3.0.5 JavaCard for PGP
#
# This script handles:
# - Dependency installation (pcscd, gpg, GlobalPlatformPro, etc.)
# - Card preparation and factory reset
# - SmartPGP applet installation
# - ECC key generation (with Curve25519 fallback support)
# - Public key export and revocation certificate generation
#

set -e  # Exit on error
set -u  # Exit on undefined variable

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration defaults
SKIP_DEPS=false
NO_REVOKE=false
EXPORT_PATH="${HOME}/pgp-export"
RESET_ONLY=false
ECC_CURVE="nistp256"  # Default to nistp256 for JavaCard 3.0.5 compatibility
VERBOSE=false

# Directories
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMP_DIR="${SCRIPT_DIR}/.tmp"
GP_JAR="${TEMP_DIR}/gp.jar"
CAP_FILE="${TEMP_DIR}/SmartPGPApplet.cap"

# URLs
GP_URL="https://github.com/martinpaljak/GlobalPlatformPro/releases/latest/download/gp.jar"
SMARTPGP_CAP_URL="https://github.com/DangerousThings/flexsecure-applets/releases/latest/download/SmartPGPApplet-default.cap"

# Function: Print colored output
print_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $*"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $*"; }
print_error() { echo -e "${RED}[ERROR]${NC} $*"; }

# Function: Show usage
usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS]

Configure a JCOP 3.0.5 JavaCard for PGP with ECC keys.

OPTIONS:
    --skip-deps              Skip dependency installation
    --no-revoke              Skip revocation certificate generation
    --export-path PATH       Directory for key export (default: ~/pgp-export)
    --reset-only             Only reset card to factory defaults and exit
    --curve CURVE            ECC curve to use: nistp256, nistp384, nistp521,
                            brainpoolp256r1, brainpoolp384r1, brainpoolp512r1
                            (default: nistp256)
                            Note: ed25519/cv25519 require JavaCard 3.1+
    --verbose                Enable verbose output
    -h, --help               Show this help message

EXAMPLES:
    # Full setup with defaults
    sudo $(basename "$0")

    # Only reset card
    sudo $(basename "$0") --reset-only

    # Setup with P-384 curve
    sudo $(basename "$0") --curve nistp384

    # Skip dependencies, no revocation cert
    $(basename "$0") --skip-deps --no-revoke

EOF
    exit 0
}

# Function: Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --skip-deps)
                SKIP_DEPS=true
                shift
                ;;
            --no-revoke)
                NO_REVOKE=true
                shift
                ;;
            --export-path)
                EXPORT_PATH="$2"
                shift 2
                ;;
            --reset-only)
                RESET_ONLY=true
                shift
                ;;
            --curve)
                ECC_CURVE="$2"
                shift 2
                ;;
            --verbose)
                VERBOSE=true
                shift
                ;;
            -h|--help)
                usage
                ;;
            *)
                print_error "Unknown option: $1"
                usage
                ;;
        esac
    done
}

# Function: Detect Linux distribution
detect_distro() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        echo "$ID"
    elif [[ -f /etc/arch-release ]]; then
        echo "arch"
    elif [[ -f /etc/debian_version ]]; then
        echo "debian"
    elif [[ -f /etc/redhat-release ]]; then
        echo "rhel"
    else
        echo "unknown"
    fi
}

# Function: Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]] && [[ "$SKIP_DEPS" == false ]]; then
        print_error "This script requires root privileges for installing dependencies."
        print_info "Run with sudo, or use --skip-deps if dependencies are already installed."
        exit 1
    fi
}

# Function: Install dependencies
install_dependencies() {
    if [[ "$SKIP_DEPS" == true ]]; then
        print_info "Skipping dependency installation"
        return
    fi

    print_info "Installing dependencies..."

    local distro=$(detect_distro)

    case $distro in
        ubuntu|debian)
            print_info "Detected Debian/Ubuntu"
            apt-get update
            apt-get install -y pcscd pcsc-tools libccid gnupg2 scdaemon \
                default-jre-headless wget curl
            ;;
        arch|manjaro)
            print_info "Detected Arch Linux"
            pacman -S --noconfirm --needed pcsclite ccid pcsc-tools opensc \
                gnupg scdaemon jre-openjdk-headless wget curl
            ;;
        fedora|rhel|centos)
            print_info "Detected Fedora/RHEL"
            dnf install -y pcsc-lite pcsc-tools ccid opensc \
                gnupg2 java-latest-openjdk-headless wget curl
            ;;
        *)
            print_error "Unsupported distribution: $distro"
            print_info "Please install manually: pcscd, pcsc-tools, ccid, gnupg2, scdaemon, java"
            exit 1
            ;;
    esac

    print_success "Dependencies installed"
}

# Function: Download GlobalPlatformPro
download_gp() {
    print_info "Downloading GlobalPlatformPro..."
    mkdir -p "$TEMP_DIR"

    if [[ ! -f "$GP_JAR" ]]; then
        wget -q --show-progress -O "$GP_JAR" "$GP_URL" || {
            print_error "Failed to download GlobalPlatformPro"
            exit 1
        }
    else
        print_info "GlobalPlatformPro already downloaded"
    fi

    print_success "GlobalPlatformPro ready"
}

# Function: Download SmartPGP applet
download_cap() {
    print_info "Downloading SmartPGP applet..."
    mkdir -p "$TEMP_DIR"

    if [[ ! -f "$CAP_FILE" ]]; then
        wget -q --show-progress -O "$CAP_FILE" "$SMARTPGP_CAP_URL" || {
            print_error "Failed to download SmartPGP applet"
            exit 1
        }
    else
        print_info "SmartPGP applet already downloaded"
    fi

    print_success "SmartPGP applet ready"
}

# Function: Start and enable pcscd
start_pcscd() {
    print_info "Starting PC/SC daemon..."

    if systemctl is-active --quiet pcscd.service; then
        print_info "pcscd is already running"
    else
        systemctl start pcscd.service || {
            print_error "Failed to start pcscd"
            exit 1
        }
    fi

    if ! systemctl is-enabled --quiet pcscd.service; then
        systemctl enable pcscd.service
    fi

    sleep 2  # Give pcscd time to initialize
    print_success "PC/SC daemon running"
}

# Function: Verify card reader
verify_reader() {
    print_info "Verifying card reader..."

    # Restart scdaemon to pick up card
    gpgconf --kill scdaemon 2>/dev/null || true
    sleep 1

    # Try to detect card
    if timeout 5 pcsc_scan -n &>/dev/null; then
        print_success "Card reader detected"
    else
        print_error "No card reader detected or no card inserted"
        print_info "Please check:"
        print_info "  1. Card reader is connected"
        print_info "  2. Card is properly inserted"
        print_info "  3. Run 'pcsc_scan' to diagnose"
        exit 1
    fi
}

# Function: Configure scdaemon
configure_scdaemon() {
    print_info "Configuring scdaemon..."

    local gpg_home="${HOME}/.gnupg"
    mkdir -p "$gpg_home"
    chmod 700 "$gpg_home"

    local scdaemon_conf="${gpg_home}/scdaemon.conf"

    # Backup existing config
    if [[ -f "$scdaemon_conf" ]]; then
        cp "$scdaemon_conf" "${scdaemon_conf}.backup.$(date +%s)"
    fi

    # Write scdaemon config
    cat > "$scdaemon_conf" << 'EOF'
# scdaemon configuration for JavaCard
# Generated by setup-pgp-javacard.sh

# Disable internal CCID driver to use pcscd
disable-ccid

# Enable logging for debugging (optional)
# log-file /tmp/scdaemon.log
# debug-level advanced

# Card timeout (in seconds)
card-timeout 5
EOF

    chmod 600 "$scdaemon_conf"

    # Restart scdaemon
    gpgconf --kill scdaemon 2>/dev/null || true

    print_success "scdaemon configured"
}

# Function: Reset card to factory defaults
reset_card() {
    print_info "Resetting card to factory defaults..."
    print_warning "This will erase all data on the card!"

    # Kill any existing gpg-agent/scdaemon
    gpgconf --kill all 2>/dev/null || true
    sleep 2

    # Create reset script
    local reset_script="${TEMP_DIR}/reset_card.txt"
    cat > "$reset_script" << 'EOF'
/hex
scd serialno
scd apdu 00 20 00 81 08 40 40 40 40 40 40 40 40
scd apdu 00 20 00 81 08 40 40 40 40 40 40 40 40
scd apdu 00 20 00 81 08 40 40 40 40 40 40 40 40
scd apdu 00 20 00 81 08 40 40 40 40 40 40 40 40
scd apdu 00 20 00 83 08 40 40 40 40 40 40 40 40
scd apdu 00 20 00 83 08 40 40 40 40 40 40 40 40
scd apdu 00 20 00 83 08 40 40 40 40 40 40 40 40
scd apdu 00 20 00 83 08 40 40 40 40 40 40 40 40
scd apdu 00 e6 00 00
scd apdu 00 44 00 00
/bye
EOF

    # Execute reset
    gpg-connect-agent < "$reset_script" || {
        print_warning "Factory reset via gpg-connect-agent failed, trying alternative method..."

        # Try GPG's built-in factory-reset
        echo -e "admin\nfactory-reset\ny\nyes\n" | gpg --card-edit 2>/dev/null || {
            print_error "Failed to reset card"
            print_info "You may need to reset manually using: gpg --card-edit -> admin -> factory-reset"
            exit 1
        }
    }

    print_success "Card reset to factory defaults"
}

# Function: Install applet using GlobalPlatformPro
install_applet() {
    print_info "Installing SmartPGP applet..."

    # Kill any existing connections
    gpgconf --kill all 2>/dev/null || true
    sleep 2

    # List card info
    print_info "Card information:"
    java -jar "$GP_JAR" -l || {
        print_error "Failed to connect to card"
        print_info "Check that card is inserted and readable"
        exit 1
    }

    # Install applet
    print_info "Installing applet (this may take a minute)..."
    java -jar "$GP_JAR" --install "$CAP_FILE" --default || {
        print_error "Failed to install applet"
        print_info "The card may already have an applet installed"
        print_info "Try --reset-only first, or manually delete existing applet"
        exit 1
    }

    print_success "SmartPGP applet installed"

    # Give card time to settle
    sleep 3

    # Verify installation
    gpgconf --kill all 2>/dev/null || true
    sleep 2

    if gpg --card-status &>/dev/null; then
        print_success "Applet verified and accessible"
    else
        print_warning "Applet installed but verification failed"
        print_info "Try removing and reinserting the card"
    fi
}

# Function: Map curve name to GPG key attributes
get_curve_attr() {
    local curve="$1"
    case $curve in
        nistp256)
            echo "19 nistp256"
            ;;
        nistp384)
            echo "20 nistp384"
            ;;
        nistp521)
            echo "21 nistp521"
            ;;
        brainpoolp256r1)
            echo "26 brainpoolP256r1"
            ;;
        brainpoolp384r1)
            echo "27 brainpoolP384r1"
            ;;
        brainpoolp512r1)
            echo "28 brainpoolP512r1"
            ;;
        ed25519)
            echo "22 ed25519"
            ;;
        cv25519)
            echo "18 cv25519"
            ;;
        *)
            print_error "Unknown curve: $curve"
            exit 1
            ;;
    esac
}

# Function: Configure card key attributes
configure_key_attributes() {
    print_info "Configuring key attributes for curve: $ECC_CURVE..."

    local curve_attr=$(get_curve_attr "$ECC_CURVE")
    local curve_num=$(echo "$curve_attr" | awk '{print $1}')
    local curve_name=$(echo "$curve_attr" | awk '{print $2}')

    # For ed25519/cv25519, use appropriate curves for each slot
    if [[ "$ECC_CURVE" == "ed25519" ]] || [[ "$ECC_CURVE" == "cv25519" ]]; then
        print_warning "Ed25519/Cv25519 require JavaCard 3.1+ and compatible applet"
        print_info "Setting: Sign=Ed25519, Encrypt=Cv25519, Auth=Ed25519"

        gpg-connect-agent "SCD SETATTR KEY-ATTR --force 1 22 ed25519" /bye || {
            print_error "Failed to set signing key attribute"
            print_info "Your card may not support Ed25519. Try --curve nistp256"
            exit 1
        }
        gpg-connect-agent "SCD SETATTR KEY-ATTR --force 2 18 cv25519" /bye || {
            print_error "Failed to set encryption key attribute"
            exit 1
        }
        gpg-connect-agent "SCD SETATTR KEY-ATTR --force 3 22 ed25519" /bye || {
            print_error "Failed to set authentication key attribute"
            exit 1
        }
    else
        # Use same curve for all three keys
        print_info "Setting all keys to: $curve_name"

        gpg-connect-agent "SCD SETATTR KEY-ATTR --force 1 $curve_num $curve_name" /bye || {
            print_error "Failed to set signing key attribute"
            exit 1
        }
        gpg-connect-agent "SCD SETATTR KEY-ATTR --force 2 $curve_num $curve_name" /bye || {
            print_error "Failed to set encryption key attribute"
            exit 1
        }
        gpg-connect-agent "SCD SETATTR KEY-ATTR --force 3 $curve_num $curve_name" /bye || {
            print_error "Failed to set authentication key attribute"
            exit 1
        }
    fi

    print_success "Key attributes configured"
}

# Function: Generate keys on card
generate_keys() {
    print_info "Generating keys on card..."
    print_warning "This will prompt for PIN codes. Default PIN: 123456, Admin PIN: 12345678"

    mkdir -p "$EXPORT_PATH"

    local pub_key_file="${EXPORT_PATH}/pubkey.asc"

    # Create expect-like script for key generation
    local keygen_script="${TEMP_DIR}/keygen_input.txt"
    cat > "$keygen_script" << 'EOF'
admin
generate
n
0
EOF

    # Run key generation
    print_info "Starting key generation (you will be prompted for PINs)..."
    gpg --card-edit < "$keygen_script" || {
        print_error "Key generation failed"
        print_info "Make sure to use correct PINs (default PIN: 123456, Admin PIN: 12345678)"
        exit 1
    }

    print_success "Keys generated on card"
}

# Function: Export public key
export_public_key() {
    print_info "Exporting public key..."

    # Get the key ID from card
    local keyid=$(gpg --card-status 2>/dev/null | grep -oP 'Signature key.*:\s*\K[A-F0-9]+' | head -1)

    if [[ -z "$keyid" ]]; then
        print_error "Could not determine key ID from card"
        return 1
    fi

    print_info "Key ID: $keyid"

    local pub_key_file="${EXPORT_PATH}/pubkey-${keyid}.asc"

    gpg --armor --export "$keyid" > "$pub_key_file" || {
        print_error "Failed to export public key"
        return 1
    }

    print_success "Public key exported to: $pub_key_file"
}

# Function: Generate revocation certificate
generate_revocation() {
    if [[ "$NO_REVOKE" == true ]]; then
        print_info "Skipping revocation certificate generation"
        return
    fi

    print_info "Generating revocation certificate..."

    # Get the key ID from card
    local keyid=$(gpg --card-status 2>/dev/null | grep -oP 'Signature key.*:\s*\K[A-F0-9]+' | head -1)

    if [[ -z "$keyid" ]]; then
        print_error "Could not determine key ID from card"
        return 1
    fi

    local revoke_file="${EXPORT_PATH}/revoke-${keyid}.asc"

    # Check if already exists in default location
    local default_revoke="${HOME}/.gnupg/openpgp-revocs.d/${keyid}.rev"
    if [[ -f "$default_revoke" ]]; then
        print_info "Revocation certificate found in default location"
        cp "$default_revoke" "$revoke_file"
        print_success "Revocation certificate copied to: $revoke_file"
    else
        print_warning "Automatic revocation certificate generation requires manual input"
        print_info "You can generate it later with: gpg --output revoke.asc --gen-revoke $keyid"

        # Try automated approach with command-fd
        print_info "Attempting automated generation..."
        {
            echo "y"
            echo "0"
            echo "Automated revocation certificate"
            echo "y"
        } | gpg --command-fd 0 --status-fd 1 --output "$revoke_file" --gen-revoke "$keyid" 2>&1 || {
            print_warning "Automated generation failed (this is expected in batch mode)"
            print_info "Manual generation: gpg --output $revoke_file --gen-revoke $keyid"
            return 0
        }

        print_success "Revocation certificate generated: $revoke_file"
    fi

    print_warning "IMPORTANT: Store revocation certificate securely!"
}

# Function: Display card status
display_status() {
    print_info "Card status:"
    gpg --card-status || {
        print_error "Failed to read card status"
        return 1
    }
}

# Function: Main
main() {
    echo ""
    print_info "========================================="
    print_info "  PGP JavaCard Configuration Script"
    print_info "  Target: JCOP 3.0.5 Classic"
    print_info "========================================="
    echo ""

    parse_args "$@"

    # Validate curve
    case $ECC_CURVE in
        nistp256|nistp384|nistp521|brainpoolp256r1|brainpoolp384r1|brainpoolp512r1|ed25519|cv25519)
            ;;
        *)
            print_error "Invalid curve: $ECC_CURVE"
            print_info "Valid options: nistp256, nistp384, nistp521, brainpoolp256r1, brainpoolp384r1, brainpoolp512r1"
            exit 1
            ;;
    esac

    # Check root for dependency installation
    if [[ "$SKIP_DEPS" == false ]]; then
        check_root
    fi

    # Create temp directory
    mkdir -p "$TEMP_DIR"

    # Step 1: Install dependencies
    install_dependencies

    # Step 2: Download tools
    download_gp
    download_cap

    # Step 3: Start pcscd
    start_pcscd

    # Step 4: Verify reader
    verify_reader

    # Step 5: Configure scdaemon
    configure_scdaemon

    # Step 6: Reset card
    reset_card

    if [[ "$RESET_ONLY" == true ]]; then
        print_success "Card reset complete. Exiting as requested (--reset-only)"
        exit 0
    fi

    # Step 7: Install applet
    install_applet

    # Step 8: Configure key attributes
    configure_key_attributes

    # Step 9: Generate keys
    generate_keys

    # Step 10: Export public key
    export_public_key

    # Step 11: Generate revocation certificate
    generate_revocation

    # Step 12: Display status
    echo ""
    display_status

    echo ""
    print_success "========================================="
    print_success "  Setup complete!"
    print_success "========================================="
    print_info "Exported files location: $EXPORT_PATH"
    print_info "Next steps:"
    print_info "  1. Change default PINs: gpg --card-edit -> admin -> passwd"
    print_info "  2. Backup revocation certificate securely"
    print_info "  3. Import public key to GPG: gpg --import $EXPORT_PATH/pubkey-*.asc"
    echo ""
}

# Run main
main "$@"