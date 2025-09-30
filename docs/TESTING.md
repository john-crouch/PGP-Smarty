# Testing Plan: PGP-Smarty JavaCard Setup

Comprehensive testing strategy for validating the `setup-pgp-javacard.sh` script across different environments, configurations, and failure scenarios.

## Test Environment Requirements

### Hardware Requirements
- [ ] JCOP 3.0.5 Classic JavaCard (minimum 2 cards for destructive testing)
- [ ] PC/SC compatible USB card reader
- [ ] Test machine with USB ports

### Software Requirements
- [ ] Clean Linux installations for testing:
  - Debian 11/12 or Ubuntu 20.04/22.04/24.04
  - Arch Linux (latest)
  - Fedora 38+ or RHEL 9
- [ ] Virtual machines (optional, for non-hardware dependent tests)
- [ ] Root/sudo access
- [ ] Internet connection (for dependency downloads)

### Test Cards
- **Card 1**: Primary test card (will be reset multiple times)
- **Card 2**: Backup card for recovery testing
- **Card 3** (optional): Pre-configured card for upgrade/replacement testing

---

## Test Phases

## Phase 1: Pre-Flight Checks

### Test 1.1: Script Validation
**Objective**: Verify script syntax and basic structure

```bash
# Syntax check
bash -n setup-pgp-javacard.sh

# Check executable permissions
ls -la setup-pgp-javacard.sh | grep "x"

# Verify shebang
head -n 1 setup-pgp-javacard.sh | grep "#!/bin/bash"
```

**Expected**: No syntax errors, script is executable, correct shebang

**Pass/Fail**: ___________

---

### Test 1.2: Help and Usage
**Objective**: Verify help documentation is accessible and accurate

```bash
./setup-pgp-javacard.sh --help
./setup-pgp-javacard.sh -h
```

**Expected**:
- Help text displays
- All options documented
- Examples provided
- Clean formatting

**Pass/Fail**: ___________

---

### Test 1.3: Dependencies Check (Manual)
**Objective**: Verify all required tools are documented

**Manual Verification**:
- [ ] pcscd referenced
- [ ] pcsc-tools referenced
- [ ] libccid/ccid referenced
- [ ] gnupg2 referenced
- [ ] scdaemon referenced
- [ ] Java JRE referenced
- [ ] wget/curl referenced

**Pass/Fail**: ___________

---

## Phase 2: Installation Tests (Per Distribution)

Run these tests on **each** supported distribution.

### Test 2.1: Fresh Install - Debian/Ubuntu
**Objective**: Full installation from clean system

**Distribution**: Ubuntu 22.04 / Debian 12

**Prerequisites**:
```bash
# Ensure clean state
sudo apt remove pcscd pcsc-tools gnupg2 scdaemon 2>/dev/null || true
```

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] Detects Debian/Ubuntu correctly
- [ ] Installs all dependencies via apt
- [ ] No dependency installation errors
- [ ] Downloads GlobalPlatformPro successfully
- [ ] Downloads SmartPGP CAP file successfully
- [ ] Creates `.tmp/` directory
- [ ] Proceeds to card operations

**Logs to Check**:
```bash
dpkg -l | grep -E "pcscd|pcsc-tools|libccid|gnupg2"
ls -la .tmp/
file .tmp/gp.jar .tmp/SmartPGPApplet.cap
```

**Pass/Fail**: ___________

**Notes**: ___________________________________________

---

### Test 2.2: Fresh Install - Arch Linux
**Objective**: Full installation from clean Arch system

**Distribution**: Arch Linux (latest)

**Prerequisites**:
```bash
sudo pacman -Rns pcsclite pcsc-tools ccid gnupg 2>/dev/null || true
```

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] Detects Arch correctly
- [ ] Installs via pacman with --noconfirm
- [ ] All packages available in repos
- [ ] Proceeds to card operations

**Pass/Fail**: ___________

---

### Test 2.3: Fresh Install - Fedora/RHEL
**Objective**: Full installation from clean Fedora system

**Distribution**: Fedora 39+ / RHEL 9

**Prerequisites**:
```bash
sudo dnf remove pcsc-lite pcsc-tools ccid gnupg2 -y 2>/dev/null || true
```

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] Detects Fedora/RHEL correctly
- [ ] Installs via dnf
- [ ] Java package name correct (java-latest-openjdk-headless)
- [ ] Proceeds to card operations

**Pass/Fail**: ___________

---

### Test 2.4: Skip Dependencies
**Objective**: Verify --skip-deps flag works correctly

**Prerequisites**:
```bash
# Manually install all dependencies first
# (distribution-specific commands)
```

**Test Steps**:
```bash
./setup-pgp-javacard.sh --skip-deps
```

**Expected**:
- [ ] No root check performed
- [ ] Skips package installation
- [ ] Still downloads gp.jar and CAP file
- [ ] Proceeds to card operations
- [ ] No permission errors

**Pass/Fail**: ___________

---

## Phase 3: Card Operations Tests

### Test 3.1: Card Reader Detection
**Objective**: Verify card reader is properly detected

**Prerequisites**:
- Card reader connected
- Card inserted
- pcscd running

**Test Steps**:
```bash
# Manual check
pcsc_scan -n

# Script check (will be part of main script run)
sudo ./setup-pgp-javacard.sh --reset-only
```

**Expected**:
- [ ] pcsc_scan detects reader
- [ ] pcsc_scan detects card
- [ ] Script verifies reader successfully
- [ ] Appropriate error if reader not found

**Pass/Fail**: ___________

---

### Test 3.2: Card Reader Not Connected
**Objective**: Verify graceful failure when no reader present

**Prerequisites**:
- Disconnect card reader (or remove card)

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] Script detects missing reader/card
- [ ] Clear error message displayed
- [ ] Helpful troubleshooting info shown
- [ ] Script exits with non-zero status
- [ ] No partial operations performed

**Pass/Fail**: ___________

---

### Test 3.3: pcscd Service Management
**Objective**: Verify pcscd is started and enabled correctly

**Prerequisites**:
```bash
sudo systemctl stop pcscd.service
sudo systemctl disable pcscd.service
```

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] Script starts pcscd
- [ ] Script enables pcscd
- [ ] pcscd.service is active after script
- [ ] pcscd.service is enabled after script

**Verification**:
```bash
systemctl is-active pcscd.service
systemctl is-enabled pcscd.service
```

**Pass/Fail**: ___________

---

### Test 3.4: scdaemon Configuration
**Objective**: Verify scdaemon.conf is created correctly

**Prerequisites**:
```bash
# Backup existing config
mv ~/.gnupg/scdaemon.conf ~/.gnupg/scdaemon.conf.backup 2>/dev/null || true
```

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] `~/.gnupg/scdaemon.conf` created
- [ ] Contains `disable-ccid` directive
- [ ] Proper permissions (600)
- [ ] Backup created if existing config found
- [ ] scdaemon restarted

**Verification**:
```bash
ls -la ~/.gnupg/scdaemon.conf
grep "disable-ccid" ~/.gnupg/scdaemon.conf
stat -c "%a" ~/.gnupg/scdaemon.conf  # Should be 600
ls ~/.gnupg/scdaemon.conf.backup.* 2>/dev/null
```

**Pass/Fail**: ___________

---

### Test 3.5: Factory Reset
**Objective**: Verify card factory reset functionality

**Prerequisites**:
- Card with existing data (pre-configure if needed)

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --reset-only
```

**Expected**:
- [ ] Reset commands execute without error
- [ ] Card status shows factory defaults
- [ ] All existing keys erased
- [ ] PINs reset to defaults (123456 / 12345678)
- [ ] Script exits after reset (--reset-only)

**Verification**:
```bash
gpg --card-status
# Check for default/empty fields
```

**Pass/Fail**: ___________

---

### Test 3.6: Factory Reset - Alternative Method
**Objective**: Verify fallback reset method if APDU method fails

**Test Steps**:
```bash
# This may require manual testing if primary method works
# Simulate APDU failure by disconnecting during APDU sequence
# Or test with a card that doesn't support APDU reset
```

**Expected**:
- [ ] Script attempts gpg-connect-agent method first
- [ ] On failure, attempts gpg --card-edit factory-reset
- [ ] Appropriate warning/error messages
- [ ] One method succeeds

**Pass/Fail**: ___________

---

## Phase 4: Applet Installation Tests

### Test 4.1: GlobalPlatformPro Connection
**Objective**: Verify gp.jar can connect to card

**Prerequisites**:
- Card reset to factory defaults
- GlobalPlatformPro downloaded

**Test Steps**:
```bash
# Manual test
java -jar .tmp/gp.jar -l

# Or run full script
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] GP connects successfully
- [ ] Card info displayed (CPLC, ISD AID, etc.)
- [ ] Default keys work (if JCOP default keys present)
- [ ] No authentication errors

**Pass/Fail**: ___________

---

### Test 4.2: SmartPGP Applet Installation
**Objective**: Verify CAP file installation succeeds

**Prerequisites**:
- Clean card (factory reset)
- No existing applets

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] CAP file loads successfully
- [ ] Applet instance created
- [ ] Applet set as default selected
- [ ] gpg --card-status works after installation
- [ ] Card recognized as OpenPGP card

**Verification**:
```bash
java -jar .tmp/gp.jar -l
gpg --card-status
```

**Pass/Fail**: ___________

---

### Test 4.3: Applet Already Installed
**Objective**: Verify graceful handling when applet exists

**Prerequisites**:
- Card with SmartPGP applet already installed

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] Installation fails gracefully
- [ ] Clear error message
- [ ] Suggests --reset-only or manual deletion
- [ ] No partial installation
- [ ] Card remains functional

**Pass/Fail**: ___________

---

## Phase 5: Key Generation Tests

### Test 5.1: Key Generation - NIST P-256 (Default)
**Objective**: Verify default curve key generation

**Prerequisites**:
- Fresh applet installation
- Default PINs set

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
# Enter PINs when prompted (123456 / 12345678)
```

**Expected**:
- [ ] Key attributes set to nistp256 for all 3 slots
- [ ] Keys generated on-card successfully
- [ ] gpg recognizes keys
- [ ] Card status shows 3 keys with correct algorithm
- [ ] Key fingerprints displayed

**Verification**:
```bash
gpg --card-status | grep -A 3 "General key info"
gpg --card-status | grep "Key attributes"
```

**Pass/Fail**: ___________

---

### Test 5.2: Key Generation - NIST P-384
**Objective**: Verify alternative NIST curve

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --curve nistp384
```

**Expected**:
- [ ] Key attributes set to nistp384
- [ ] All 3 keys generated successfully
- [ ] Card status shows P-384 algorithm

**Verification**:
```bash
gpg --card-status | grep "nistp384"
```

**Pass/Fail**: ___________

---

### Test 5.3: Key Generation - NIST P-521
**Objective**: Verify P-521 curve support

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --curve nistp521
```

**Expected**:
- [ ] Keys generated with P-521
- [ ] All operations successful

**Pass/Fail**: ___________

---

### Test 5.4: Key Generation - Brainpool P256r1
**Objective**: Verify Brainpool curve support

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --curve brainpoolp256r1
```

**Expected**:
- [ ] Keys generated with brainpoolP256r1
- [ ] Card status shows correct curve

**Pass/Fail**: ___________

---

### Test 5.5: Key Generation - Brainpool P384r1
**Objective**: Verify Brainpool P384r1 support

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --curve brainpoolp384r1
```

**Expected**:
- [ ] Keys generated successfully

**Pass/Fail**: ___________

---

### Test 5.6: Key Generation - Brainpool P512r1
**Objective**: Verify Brainpool P512r1 support

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --curve brainpoolp512r1
```

**Expected**:
- [ ] Keys generated successfully

**Pass/Fail**: ___________

---

### Test 5.7: Key Generation - Ed25519 (Expected Failure on JC 3.0.5)
**Objective**: Verify appropriate error for unsupported curve

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --curve ed25519
```

**Expected**:
- [ ] Warning message about JavaCard 3.1 requirement
- [ ] Attempts to set key attributes
- [ ] Fails gracefully with clear error
- [ ] Suggests alternative curves
- [ ] Card remains functional

**Pass/Fail**: ___________

---

### Test 5.8: Key Generation - Invalid Curve
**Objective**: Verify validation of curve parameter

**Test Steps**:
```bash
./setup-pgp-javacard.sh --curve invalidcurve
```

**Expected**:
- [ ] Validation error before any operations
- [ ] Lists valid curve options
- [ ] Exits with non-zero status
- [ ] No changes to card

**Pass/Fail**: ___________

---

### Test 5.9: Key Generation - Wrong PIN
**Objective**: Verify handling of incorrect PIN codes

**Prerequisites**:
- Card with changed PINs (not defaults)

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
# Enter wrong PIN when prompted
```

**Expected**:
- [ ] Clear error message about incorrect PIN
- [ ] Reminds user of default PINs
- [ ] Doesn't lock PIN after single failure
- [ ] Script fails gracefully
- [ ] Card remains functional

**Pass/Fail**: ___________

---

## Phase 6: Export and Backup Tests

### Test 6.1: Public Key Export
**Objective**: Verify public key is exported correctly

**Prerequisites**:
- Keys generated on card

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
# Complete full setup
```

**Expected**:
- [ ] Export directory created (`~/pgp-export/`)
- [ ] Public key file created: `pubkey-<KEYID>.asc`
- [ ] File is ASCII armored
- [ ] File contains valid PGP public key
- [ ] Correct permissions on file

**Verification**:
```bash
ls -la ~/pgp-export/
file ~/pgp-export/pubkey-*.asc
gpg --import ~/pgp-export/pubkey-*.asc
gpg --list-keys
```

**Pass/Fail**: ___________

---

### Test 6.2: Custom Export Path
**Objective**: Verify --export-path option works

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --export-path /tmp/test-pgp-export
```

**Expected**:
- [ ] Creates custom directory
- [ ] Exports keys to custom location
- [ ] Path shown in summary

**Verification**:
```bash
ls -la /tmp/test-pgp-export/
```

**Pass/Fail**: ___________

---

### Test 6.3: Revocation Certificate Generation
**Objective**: Verify revocation cert is created

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] Revocation cert created: `revoke-<KEYID>.asc`
- [ ] File contains valid revocation certificate
- [ ] Warning about secure storage displayed
- [ ] File exists in export directory

**Verification**:
```bash
ls -la ~/pgp-export/revoke-*.asc
grep "REVOCATION CERTIFICATE" ~/pgp-export/revoke-*.asc
```

**Pass/Fail**: ___________

---

### Test 6.4: Skip Revocation Certificate
**Objective**: Verify --no-revoke flag

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --no-revoke
```

**Expected**:
- [ ] No revocation cert generated
- [ ] Info message about skipping
- [ ] Public key still exported
- [ ] Instructions for manual generation shown

**Verification**:
```bash
ls ~/pgp-export/ | grep revoke  # Should be empty
```

**Pass/Fail**: ___________

---

### Test 6.5: Revocation Cert - Auto-Generated
**Objective**: Verify detection of auto-generated revocation cert

**Prerequisites**:
- Modern GPG (2.1+) that auto-generates revocation certs

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] Script finds cert in `~/.gnupg/openpgp-revocs.d/`
- [ ] Copies to export directory
- [ ] Both locations have valid cert

**Verification**:
```bash
ls ~/.gnupg/openpgp-revocs.d/
diff ~/.gnupg/openpgp-revocs.d/*.rev ~/pgp-export/revoke-*.asc
```

**Pass/Fail**: ___________

---

## Phase 7: Functional Validation Tests

### Test 7.1: Signing Operation
**Objective**: Verify card can perform signing operations

**Prerequisites**:
- Completed setup with keys generated
- Public key imported to GPG

**Test Steps**:
```bash
# Create test file
echo "Test message" > /tmp/test.txt

# Sign with card
gpg --sign /tmp/test.txt

# Verify signature
gpg --verify /tmp/test.txt.gpg
```

**Expected**:
- [ ] PIN prompt appears
- [ ] Signing succeeds
- [ ] Signature verifies correctly
- [ ] Card's signing key used

**Pass/Fail**: ___________

---

### Test 7.2: Encryption Operation
**Objective**: Verify card can perform encryption operations

**Test Steps**:
```bash
# Get key ID
KEYID=$(gpg --card-status | grep -oP 'Signature key.*:\s*\K[A-F0-9]+' | head -1)

# Encrypt test file
echo "Secret message" | gpg --encrypt --recipient $KEYID > /tmp/encrypted.gpg

# Decrypt with card
gpg --decrypt /tmp/encrypted.gpg
```

**Expected**:
- [ ] Encryption succeeds
- [ ] Decryption prompts for PIN
- [ ] Message decrypted correctly
- [ ] Card's encryption key used

**Pass/Fail**: ___________

---

### Test 7.3: Authentication Operation
**Objective**: Verify authentication key works

**Test Steps**:
```bash
# Export authentication key for SSH
gpg --export-ssh-key $KEYID

# Or test with gpg-agent authentication
```

**Expected**:
- [ ] Authentication key present
- [ ] SSH key can be exported
- [ ] Key format valid

**Pass/Fail**: ___________

---

### Test 7.4: Card Status After Setup
**Objective**: Comprehensive card status verification

**Test Steps**:
```bash
gpg --card-status
```

**Expected Output Should Show**:
- [ ] Application: OpenPGP
- [ ] Version: 3.x
- [ ] Manufacturer: JCOP or NXP
- [ ] Signature key: Present with fingerprint
- [ ] Encryption key: Present with fingerprint
- [ ] Authentication key: Present with fingerprint
- [ ] Key attributes: Correct curve for all 3 keys
- [ ] PIN retry counter: 3 attempts remaining
- [ ] Admin PIN retry counter: 3 attempts remaining
- [ ] General key info: Master key present

**Pass/Fail**: ___________

---

## Phase 8: Error Handling and Edge Cases

### Test 8.1: Insufficient Disk Space
**Objective**: Verify graceful handling of disk space issues

**Test Steps**:
```bash
# Create small tmpfs mount
sudo mount -t tmpfs -o size=1M tmpfs /tmp/small
cd /tmp/small
/path/to/setup-pgp-javacard.sh --export-path .
```

**Expected**:
- [ ] Error caught during file operations
- [ ] Clear error message
- [ ] No partial files left
- [ ] Script exits cleanly

**Pass/Fail**: ___________

---

### Test 8.2: Network Failure During Download
**Objective**: Verify handling of download failures

**Test Steps**:
```bash
# Simulate network failure (disconnect network or use iptables)
sudo iptables -A OUTPUT -p tcp --dport 443 -j DROP

sudo ./setup-pgp-javacard.sh

# Restore network
sudo iptables -D OUTPUT -p tcp --dport 443 -j DROP
```

**Expected**:
- [ ] wget/curl failure detected
- [ ] Clear error message
- [ ] Script exits with non-zero status
- [ ] No partial downloads kept

**Pass/Fail**: ___________

---

### Test 8.3: Java Not Installed
**Objective**: Verify Java requirement checking

**Prerequisites**:
```bash
# Temporarily hide Java
sudo mv /usr/bin/java /usr/bin/java.backup 2>/dev/null || true
```

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh --skip-deps
```

**Expected**:
- [ ] Error when trying to run gp.jar
- [ ] Clear message about Java requirement
- [ ] Suggests installing Java

**Cleanup**:
```bash
sudo mv /usr/bin/java.backup /usr/bin/java 2>/dev/null || true
```

**Pass/Fail**: ___________

---

### Test 8.4: Card Removed During Operation
**Objective**: Verify handling of card removal mid-process

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
# Remove card during applet installation or key generation
```

**Expected**:
- [ ] Error detected
- [ ] Clear error message
- [ ] Script doesn't hang
- [ ] Safe exit (no corrupted state)

**Pass/Fail**: ___________

---

### Test 8.5: Concurrent Script Execution
**Objective**: Verify script handles concurrent runs

**Test Steps**:
```bash
# Terminal 1
sudo ./setup-pgp-javacard.sh &

# Terminal 2 (immediately)
sudo ./setup-pgp-javacard.sh &

# Wait for both
wait
```

**Expected**:
- [ ] Both scripts run (or one blocks appropriately)
- [ ] No file conflicts (.tmp directory)
- [ ] No card communication conflicts
- [ ] Both handle locks gracefully

**Pass/Fail**: ___________

---

### Test 8.6: Non-Root Execution (Without --skip-deps)
**Objective**: Verify root requirement enforcement

**Test Steps**:
```bash
./setup-pgp-javacard.sh  # No sudo
```

**Expected**:
- [ ] Error message about requiring root
- [ ] Suggests using sudo or --skip-deps
- [ ] Exits before any operations
- [ ] No permission errors from attempted operations

**Pass/Fail**: ___________

---

### Test 8.7: Invalid Card Type
**Objective**: Verify detection of incompatible cards

**Prerequisites**:
- Non-JavaCard or incompatible JavaCard

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- [ ] GlobalPlatformPro connection fails (or succeeds but install fails)
- [ ] Clear error about card compatibility
- [ ] Suggests checking card type
- [ ] Card not damaged

**Pass/Fail**: ___________

---

## Phase 9: Idempotency and Repeatability Tests

### Test 9.1: Run Script Twice
**Objective**: Verify script behavior on second run

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
# Complete first run successfully

sudo ./setup-pgp-javacard.sh
# Run again immediately
```

**Expected**:
- [ ] Downloads skipped (files already present)
- [ ] Reset still works
- [ ] Applet installation fails (already installed) OR succeeds after reset
- [ ] Clear guidance provided

**Pass/Fail**: ___________

---

### Test 9.2: Partial Completion Recovery
**Objective**: Verify script can continue after partial completion

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
# Ctrl+C after applet installation but before key generation

sudo ./setup-pgp-javacard.sh
# Run again
```

**Expected**:
- [ ] Script detects existing applet
- [ ] Offers to continue or reset
- [ ] Can complete remaining steps OR clear instructions

**Pass/Fail**: ___________

---

## Phase 10: Integration and End-to-End Tests

### Test 10.1: Complete Workflow - Minimal Options
**Objective**: Full end-to-end test with defaults

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected - Complete Checklist**:
- [ ] Dependencies installed
- [ ] Tools downloaded
- [ ] pcscd started
- [ ] Reader detected
- [ ] scdaemon configured
- [ ] Card reset
- [ ] Applet installed
- [ ] Keys generated (nistp256)
- [ ] Public key exported
- [ ] Revocation cert generated
- [ ] Final status displayed
- [ ] All files in ~/pgp-export/
- [ ] Summary with next steps shown

**Duration**: __________ minutes

**Pass/Fail**: ___________

---

### Test 10.2: Complete Workflow - All Options
**Objective**: Test with maximum configuration

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh \
  --curve nistp384 \
  --export-path /tmp/pgp-test \
  --no-revoke \
  --verbose
```

**Expected**:
- [ ] All options respected
- [ ] P-384 keys generated
- [ ] Export to custom path
- [ ] No revocation cert
- [ ] Verbose output (if implemented)
- [ ] Complete success

**Pass/Fail**: ___________

---

### Test 10.3: Real-World Usage Scenario
**Objective**: Simulate typical user workflow

**Test Steps**:
```bash
# 1. Initial setup
sudo ./setup-pgp-javacard.sh --curve nistp256

# 2. Change PINs
gpg --card-edit
# admin -> passwd -> change PIN and Admin PIN

# 3. Import public key
gpg --import ~/pgp-export/pubkey-*.asc

# 4. Set trust
KEYID=$(gpg --list-keys | grep -A 1 "pub" | tail -1 | xargs)
gpg --edit-key $KEYID trust
# Select 5 (ultimate trust)

# 5. Create signed message
echo "Test message" | gpg --clearsign

# 6. Test encryption/decryption
echo "Secret" | gpg -e -r $KEYID | gpg -d

# 7. Backup revocation cert
cp ~/pgp-export/revoke-*.asc /secure/backup/location/
```

**Expected**:
- [ ] All operations succeed
- [ ] PINs changed successfully
- [ ] Key trusted and usable
- [ ] Signing works
- [ ] Encryption/decryption works
- [ ] Backups created

**Pass/Fail**: ___________

---

## Phase 11: Security Validation

### Test 11.1: File Permissions
**Objective**: Verify secure file permissions

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Check Permissions**:
```bash
stat -c "%a %n" ~/.gnupg/scdaemon.conf        # Should be 600
stat -c "%a %n" ~/.gnupg                      # Should be 700
stat -c "%a %n" ~/pgp-export/pubkey-*.asc     # Should be 644 or 600
stat -c "%a %n" ~/pgp-export/revoke-*.asc     # Should be 600
```

**Expected**:
- [ ] GPG home directory: 700
- [ ] scdaemon.conf: 600
- [ ] Public key: readable
- [ ] Revocation cert: restrictive (600)

**Pass/Fail**: ___________

---

### Test 11.2: Sensitive Data in Logs
**Objective**: Verify no sensitive data leaked to stdout/logs

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh 2>&1 | tee /tmp/script-output.log

# Review output
cat /tmp/script-output.log
```

**Check For** (should NOT appear):
- [ ] No PINs in output
- [ ] No private key material
- [ ] No admin passwords
- [ ] No authentication keys

**Pass/Fail**: ___________

---

### Test 11.3: Temporary File Cleanup
**Objective**: Verify sensitive temporary files are cleaned

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh

# Check for leftover sensitive files
ls -la .tmp/
```

**Expected**:
- [ ] No PIN files left
- [ ] No key material in temp files
- [ ] Reset scripts can be left (no sensitive data)
- [ ] gp.jar and CAP files can remain (public downloads)

**Pass/Fail**: ___________

---

## Phase 12: Documentation and Usability

### Test 12.1: README Accuracy
**Objective**: Verify README matches actual behavior

**Manual Verification**:
- [ ] All commands in README work as shown
- [ ] All options documented match script
- [ ] Examples produce expected results
- [ ] Troubleshooting section addresses actual errors
- [ ] Requirements list is complete and accurate

**Pass/Fail**: ___________

---

### Test 12.2: Error Messages Quality
**Objective**: Evaluate error message helpfulness

**Test Multiple Error Scenarios**:
- [ ] Messages are clear and non-technical
- [ ] Actionable suggestions provided
- [ ] Related documentation referenced
- [ ] Exit codes meaningful

**Pass/Fail**: ___________

---

### Test 12.3: Success Output Quality
**Objective**: Verify success messages and summary

**Test Steps**:
```bash
sudo ./setup-pgp-javacard.sh
```

**Expected in Final Output**:
- [ ] Clear success message
- [ ] Export path shown
- [ ] Next steps listed
- [ ] Security reminders (change PINs, backup revocation cert)
- [ ] Useful commands provided

**Pass/Fail**: ___________

---

## Phase 13: Performance and Resource Usage

### Test 13.1: Execution Time
**Objective**: Measure typical execution time

**Test Steps**:
```bash
time sudo ./setup-pgp-javacard.sh
```

**Record Times**:
- Full run with dependency install: __________ minutes
- With --skip-deps: __________ minutes
- --reset-only: __________ seconds

**Expected**: < 10 minutes for full run

**Pass/Fail**: ___________

---

### Test 13.2: Disk Space Usage
**Objective**: Verify reasonable disk usage

**Test Steps**:
```bash
du -sh .tmp/
du -sh ~/pgp-export/
```

**Expected**:
- .tmp/ directory: < 5 MB (gp.jar + CAP file)
- Export directory: < 10 KB (public key + revocation cert)

**Pass/Fail**: ___________

---

### Test 13.3: Memory Usage
**Objective**: Monitor memory consumption

**Test Steps**:
```bash
# In separate terminal
watch -n 1 'ps aux | grep -E "setup-pgp|java|gpg"'

# Run script
sudo ./setup-pgp-javacard.sh
```

**Expected**:
- No memory leaks
- Reasonable peak usage (< 500MB)
- Java process terminates after use

**Pass/Fail**: ___________

---

## Phase 14: Regression Testing

Run this phase before each release to ensure no functionality breaks.

### Regression Test Matrix

| Test Scenario | Distribution | Curve | Pass/Fail | Notes |
|--------------|--------------|-------|-----------|-------|
| Fresh install | Ubuntu 22.04 | nistp256 | | |
| Fresh install | Arch Linux | nistp256 | | |
| Fresh install | Fedora 39 | nistp256 | | |
| Skip deps | Ubuntu 22.04 | nistp256 | | |
| Reset only | Ubuntu 22.04 | N/A | | |
| Custom curve | Ubuntu 22.04 | nistp384 | | |
| Custom export | Ubuntu 22.04 | nistp256 | | |
| No revoke | Ubuntu 22.04 | nistp256 | | |

---

## Test Reporting

### Test Summary Template

```
Test Date: _______________
Tester: _______________
Script Version: _______________

Environment:
- Distribution: _______________
- Kernel: _______________
- Card Model: _______________
- Reader Model: _______________

Tests Passed: ____ / ____
Tests Failed: ____ / ____
Tests Skipped: ____ / ____

Critical Issues Found: ____
Major Issues Found: ____
Minor Issues Found: ____

Overall Assessment: [ ] PASS  [ ] FAIL  [ ] CONDITIONAL

Notes:
_________________________________________________
_________________________________________________
_________________________________________________
```

---

## Issue Reporting Template

When you find a bug during testing, report it with:

```markdown
## Issue: [Brief Description]

**Severity**: [ ] Critical  [ ] Major  [ ] Minor  [ ] Cosmetic

**Test Phase**: Phase X.Y - [Test Name]

**Environment**:
- Distribution:
- Card:
- Reader:

**Steps to Reproduce**:
1.
2.
3.

**Expected Behavior**:


**Actual Behavior**:


**Error Messages**:
```
[paste errors]
```

**Logs**:
[attach relevant logs]

**Workaround** (if any):


**Suggested Fix**:

```

---

## Automated Testing Script

A companion automated test script can be created:

```bash
#!/bin/bash
# automated-tests.sh - Run subset of automated tests

echo "Running automated PGP-Smarty tests..."

# Test 1.1: Syntax check
bash -n setup-pgp-javacard.sh && echo "✓ Syntax check passed" || echo "✗ Syntax check failed"

# Test 1.2: Help output
./setup-pgp-javacard.sh --help &>/dev/null && echo "✓ Help output works" || echo "✗ Help failed"

# Test 1.3: Invalid option handling
./setup-pgp-javacard.sh --invalid-option &>/dev/null && echo "✗ Invalid option not caught" || echo "✓ Invalid option handled"

# Test 8.6: Non-root check
./setup-pgp-javacard.sh 2>&1 | grep -q "root privileges" && echo "✓ Root check works" || echo "✗ Root check failed"

# Test 5.8: Invalid curve validation
./setup-pgp-javacard.sh --curve invalid &>/dev/null && echo "✗ Invalid curve not caught" || echo "✓ Curve validation works"

# Add more automated tests...

echo "Automated tests complete. Run manual tests for hardware operations."
```

---

## Sign-Off

**Test Plan Reviewed By**: _______________________
**Date**: _______________________

**Test Execution Completed By**: _______________________
**Date**: _______________________

**Release Approved By**: _______________________
**Date**: _______________________

---

## Appendix: Test Tools and Commands

### Useful Debugging Commands

```bash
# Check pcscd status
systemctl status pcscd
journalctl -u pcscd -f

# Scan for readers/cards
pcsc_scan
pcsc_scan -n

# GPG debugging
gpg --card-status --debug-all
gpgconf --list-components
gpgconf --list-dirs

# Check scdaemon
gpg-connect-agent "SCD GETINFO version" /bye
gpg-connect-agent "SCD SERIALNO" /bye

# GlobalPlatformPro commands
java -jar gp.jar -l              # List card info
java -jar gp.jar -a <AID>        # Select applet
java -jar gp.jar --delete <AID>  # Delete applet

# Reset GPG
gpgconf --kill all
rm -rf ~/.gnupg/private-keys-v1.d/
```

### Test Data Generation

```bash
# Create test card tracker
cat > test-cards.txt << EOF
Card 1: Serial XXXXXXXX - Primary test card
Card 2: Serial YYYYYYYY - Backup test card
Card 3: Serial ZZZZZZZZ - Pre-configured test card
EOF

# Create test log template
cat > test-log-YYYY-MM-DD.md << EOF
# Test Log - $(date +%Y-%m-%d)

## Environment
- Distribution:
- Script Version:
- Card:

## Tests Run Today
- [ ] Test X.Y
- [ ] Test X.Z

## Issues Found
1.

## Notes

EOF
```

---

**End of Testing Plan**