# CLAUDE.md

This file provides guidance to Claude Code instances when working with this repository.

## Project Overview

PGP-Smarty is a JavaCard PGP configuration toolkit for automating setup of JCOP 3.0.5 Classic JavaCards with OpenPGP applet and ECC cryptography. The project provides both on-card key generation (maximum security, no backup) and local key generation with encrypted backups.

## Essential Commands

### Testing
```bash
# Run all tests (50 tests: 36 core + 14 advanced)
./tests/run-tests.sh

# Run specific test suites
./tests/test-runner.sh        # Core tests
./tests/advanced-tests.sh     # Integration tests

# Docker-based testing (no physical card needed)
docker build -f Dockerfile.test --target ubuntu-test .
```

### Running Scripts
```bash
# Main automation script (requires sudo for initial setup)
sudo ./bin/setup-pgp-javacard.sh [OPTIONS]

# Enhanced version with key generation options
sudo ./bin/pgp-smarty [OPTIONS]

# Local key generation with backup
./bin/generate-keys-local.sh --name "Name" --email "user@example.com" [OPTIONS]

# Safe read-only card checker (no modifications)
./bin/setup-pgp-javacard-safe.sh
```

### Installation
```bash
# Install shell completions (bash/zsh)
./install-completions.sh
```

## Architecture Overview

**Script Workflow (bin/setup-pgp-javacard.sh):**
1. **Dependency Installation** → Detect distro (apt/pacman/dnf) → Install pcscd, pcsc-tools, gnupg2, java
2. **Tool Downloads** → GlobalPlatformPro (gp.jar) → SmartPGP applet (CAP file)
3. **Card Preparation** → Start pcscd → Verify reader → Configure scdaemon → Factory reset
4. **Applet Installation** → Install SmartPGP via GlobalPlatformPro → Set as default → Verify with GPG
5. **Key Configuration** → Set ECC curve attributes for 3 slots (Sign/Encrypt/Auth)
6. **Key Generation** → On-card or local with backup → Export public key → Generate revocation cert

**Key Components:**
- **GlobalPlatformPro** (gp.jar): JavaCard applet management tool
- **SmartPGP Applet** (CAP file): OpenPGP 3.4 implementation for JavaCards
- **pcscd**: PC/SC daemon for card reader communication
- **scdaemon**: GPG smartcard daemon (requires `disable-ccid` setting for pcscd compatibility)

**Library Structure:**
- `lib/lib-keygen.sh`: Reusable key generation functions (batch mode, transfer, cleanup)
- Functions: `generate_keys_local_automated()`, `transfer_keys_to_card()`, `cleanup_local_keys()`

## Critical Technical Constraints

### JavaCard 3.0.5 Limitations
**IMPORTANT**: JCOP 3.0.5 runs JavaCard 3.0.5, which does **NOT** natively support Ed25519/Curve25519. These curves require JavaCard 3.1+ or slow software implementations.

**Supported Curves (Hardware-Accelerated):**
- NIST: nistp256 (default), nistp384, nistp521
- Brainpool: brainpoolp256r1, brainpoolp384r1, brainpoolp512r1

**Default Rationale**: NIST P-256 (nistp256) chosen as default because:
- Native hardware support on JCOP 3.0.5
- Fast on-card operations
- Secure and widely compatible
- Superior to software-implemented Ed25519 on this hardware

### Key Slot Configuration
Three slots with different algorithms:
- **Slot 1 (Signature)**: ECDSA (algorithm 19)
- **Slot 2 (Encryption)**: ECDH (algorithm 18) ← Must use ECDH, not ECDSA
- **Slot 3 (Authentication)**: ECDSA (algorithm 19)

**Common Error**: Using algorithm 19 (ECDSA) for encryption slot causes "Wrong public key algorithm" error. Always use algorithm 18 (ECDH) for slot 2.

### Key Generation Modes

**On-Card Generation:**
- Keys never leave the card (maximum security)
- **Cannot be fully automated** - GPG's `--card-edit generate` requires interactive PIN entry via pinentry (GUI/TUI)
- No backup possible
- Script handles setup; user must enter PINs manually

**Local Generation with Backup:**
- Fully automated using GPG batch mode
- Creates encrypted backup before card transfer
- Transfer to card is semi-automated (PIN entry required)
- Use `bin/generate-keys-local.sh` with `--name` and `--email` required

### Default Credentials
**User PIN**: 123456 (3 attempts before lock)
**Admin PIN**: 12345678 (3 attempts before lock)
**WARNING**: After 3 Admin PIN failures, card requires factory reset (all data lost)

## Important File Locations

### Executables (bin/)
- `pgp-smarty` - Enhanced main script with key generation options
- `setup-pgp-javacard.sh` - Original automation script
- `setup-pgp-javacard-safe.sh` - Read-only card checker
- `generate-keys-local.sh` - Local key generation with backup

### Libraries (lib/)
- `lib-keygen.sh` - Reusable key generation functions

### Tests (tests/)
- `run-tests.sh` - Master test runner (all 50 tests)
- `test-runner.sh` - Core tests (36 tests)
- `advanced-tests.sh` - Integration tests (14 tests)

### Temporary Files (.tmp/)
- `gp.jar` - GlobalPlatformPro (auto-downloaded)
- `SmartPGPApplet.cap` - SmartPGP applet (auto-downloaded)
- `*.txt` - Temporary GPG batch scripts

### Export Directory (~/pgp-export/)
- `pubkey-<KEYID>.asc` - Exported public key
- `revoke-<KEYID>.asc` - Revocation certificate

### Configuration Files
- `~/.gnupg/scdaemon.conf` - Must contain `disable-ccid` for pcscd compatibility
- `~/.gnupg/gpg.conf` - GPG configuration
- `~/.gnupg/openpgp-revocs.d/<KEYID>.rev` - Auto-generated revocation cert

## Development Workflow

### Code Style
- Use `bash` (not `sh`)
- Enable strict mode: `set -e`, `set -u`
- Use functions for modularity
- Follow existing naming conventions

### Testing Requirements
All changes must:
1. Pass all 50 existing tests (100% pass rate)
2. Add new tests for new functionality
3. Test on at least one Linux distribution
4. Maintain backward compatibility

### Common Issues

**Card Not Detected:**
- Check: `pcsc_scan` to verify reader
- Fix: `sudo systemctl restart pcscd`
- Reset GPG: `gpgconf --kill all && gpg --card-status`

**Encryption Key Config Fails:**
- Symptom: "ERR 100663337 Wrong public key algorithm"
- Cause: Used algorithm 19 (ECDSA) instead of 18 (ECDH) for slot 2
- Fix: Use `gpg-connect-agent "SCD SETATTR KEY-ATTR --force 2 18 nistp256" /bye`

**Sudo Credential Timeout:**
- Bash tool cannot handle interactive sudo prompts
- Solution: User must run commands directly in terminal or use `sudo -v` to refresh credentials

**Kleopatra Import "Error":**
- gpgsm error is expected (tries X.509 first, then falls back to OpenPGP)
- Check gpg output: "unchanged: 1" means already imported successfully
- Not an actual error

## Security Considerations

1. **Change Default PINs Immediately**: Use `gpg --card-edit` → `admin` → `passwd`
2. **Backup Revocation Certificate Securely**: Offline storage only (anyone with this file can revoke your key)
3. **Test Before Production**: Verify all operations on test cards first
4. **Physical Security**: Keys on card cannot be extracted; possession = access

## Project Structure Rationale

Follows Filesystem Hierarchy Standard (FHS) and best practices:
- `bin/` - User-facing executables
- `lib/` - Shared libraries/functions
- `tests/` - Test suite
- `docs/` - Documentation (moved from root to reduce clutter)
- `completions/` - Shell completion files
- Root: Essential files only (README, LICENSE, CONTRIBUTING, CHANGELOG)

## References

Key documentation:
- [SmartPGP Applet](https://github.com/github-af/SmartPGP)
- [GlobalPlatformPro](https://github.com/martinpaljak/GlobalPlatformPro)
- [OpenPGP Card Spec v3.4](https://gnupg.org/ftp/specs/OpenPGP-smart-card-application-3.4.pdf)

For detailed usage examples, see [README.md](README.md).
For contribution guidelines, see [CONTRIBUTING.md](CONTRIBUTING.md).
For quick start, see [docs/QUICKSTART.md](docs/QUICKSTART.md).