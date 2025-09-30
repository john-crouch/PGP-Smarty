#!/bin/bash
#
# test-runner.sh
# Automated test runner for PGP-Smarty (without physical smartcard)
#

set -u

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_SKIPPED=0

# Test results
declare -a FAILED_TESTS
declare -a SKIPPED_TESTS

# Functions
print_test() {
    echo -e "${BLUE}[TEST]${NC} $*"
}

print_pass() {
    echo -e "${GREEN}[PASS]${NC} $*"
    ((TESTS_PASSED++))
    ((TESTS_RUN++))
}

print_fail() {
    echo -e "${RED}[FAIL]${NC} $*"
    FAILED_TESTS+=("$*")
    ((TESTS_FAILED++))
    ((TESTS_RUN++))
}

print_skip() {
    echo -e "${YELLOW}[SKIP]${NC} $*"
    SKIPPED_TESTS+=("$*")
    ((TESTS_SKIPPED++))
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $*"
}

# Test Phase 1: Pre-Flight Checks

test_1_1_syntax() {
    print_test "1.1 - Script syntax validation"
    if bash -n setup-pgp-javacard.sh 2>/dev/null; then
        print_pass "Syntax validation passed"
    else
        print_fail "Syntax errors found"
    fi
}

test_1_2_executable() {
    print_test "1.2 - Script is executable"
    if [[ -x setup-pgp-javacard.sh ]]; then
        print_pass "Script is executable"
    else
        print_fail "Script is not executable"
    fi
}

test_1_3_shebang() {
    print_test "1.3 - Correct shebang"
    local shebang=$(head -n 1 setup-pgp-javacard.sh)
    if [[ "$shebang" == "#!/bin/bash" ]]; then
        print_pass "Correct shebang: $shebang"
    else
        print_fail "Incorrect shebang: $shebang"
    fi
}

test_1_4_help_short() {
    print_test "1.4 - Help output (-h)"
    if ./setup-pgp-javacard.sh -h &>/dev/null; then
        print_pass "Help flag -h works"
    else
        print_fail "Help flag -h failed"
    fi
}

test_1_5_help_long() {
    print_test "1.5 - Help output (--help)"
    if ./setup-pgp-javacard.sh --help &>/dev/null; then
        print_pass "Help flag --help works"
    else
        print_fail "Help flag --help failed"
    fi
}

test_1_6_help_content() {
    print_test "1.6 - Help contains usage information"
    local help_output=$(./setup-pgp-javacard.sh --help 2>&1)
    if echo "$help_output" | grep -q "Usage:"; then
        print_pass "Help contains usage information"
    else
        print_fail "Help missing usage information"
    fi
}

# Test Phase 2: Argument Parsing

test_2_1_invalid_option() {
    print_test "2.1 - Invalid option handling"
    if ./setup-pgp-javacard.sh --invalid-option 2>&1 | grep -q -i "unknown\|invalid"; then
        print_pass "Invalid options are caught"
    else
        print_fail "Invalid options not handled"
    fi
}

test_2_2_skip_deps() {
    print_test "2.2 - --skip-deps flag parsing"
    # This should not require root with --skip-deps, but will fail on reader check
    # We just test that it's recognized
    if ./setup-pgp-javacard.sh --skip-deps 2>&1 | grep -q -E "skip.*dep|reader|pcscd"; then
        print_pass "--skip-deps flag recognized"
    else
        print_fail "--skip-deps flag not working"
    fi
}

test_2_3_no_revoke() {
    print_test "2.3 - --no-revoke flag parsing"
    # Test in help output
    if ./setup-pgp-javacard.sh --help 2>&1 | grep -q "no-revoke"; then
        print_pass "--no-revoke documented in help"
    else
        print_fail "--no-revoke not documented"
    fi
}

test_2_4_export_path() {
    print_test "2.4 - --export-path flag parsing"
    if ./setup-pgp-javacard.sh --help 2>&1 | grep -q "export-path"; then
        print_pass "--export-path documented in help"
    else
        print_fail "--export-path not documented"
    fi
}

test_2_5_curve_option() {
    print_test "2.5 - --curve flag parsing"
    if ./setup-pgp-javacard.sh --help 2>&1 | grep -q "curve"; then
        print_pass "--curve documented in help"
    else
        print_fail "--curve not documented"
    fi
}

test_2_6_reset_only() {
    print_test "2.6 - --reset-only flag parsing"
    if ./setup-pgp-javacard.sh --help 2>&1 | grep -q "reset-only"; then
        print_pass "--reset-only documented in help"
    else
        print_fail "--reset-only not documented"
    fi
}

# Test Phase 3: Input Validation

test_3_1_invalid_curve() {
    print_test "3.1 - Invalid curve rejection"
    if ./setup-pgp-javacard.sh --skip-deps --curve invalidcurve123 2>&1 | grep -q -i "invalid.*curve"; then
        print_pass "Invalid curve name rejected"
    else
        print_fail "Invalid curve name not validated"
    fi
}

test_3_2_valid_curves() {
    print_test "3.2 - Valid curve names accepted"
    local curves=("nistp256" "nistp384" "nistp521" "brainpoolp256r1" "brainpoolp384r1" "brainpoolp512r1")
    local all_valid=true

    for curve in "${curves[@]}"; do
        # Should not complain about curve (will fail on reader, but curve validation passes)
        if ./setup-pgp-javacard.sh --skip-deps --curve "$curve" 2>&1 | grep -q "Invalid curve"; then
            all_valid=false
            break
        fi
    done

    if $all_valid; then
        print_pass "All standard curves accepted"
    else
        print_fail "Some valid curves rejected"
    fi
}

# Test Phase 4: Root Check

test_4_1_root_required() {
    print_test "4.1 - Root privilege check (without --skip-deps)"
    if [[ $EUID -eq 0 ]]; then
        print_skip "Already running as root, cannot test"
    else
        if ./setup-pgp-javacard.sh 2>&1 | grep -q -i "root\|sudo"; then
            print_pass "Root requirement enforced"
        else
            print_fail "Root requirement not checked"
        fi
    fi
}

test_4_2_skip_deps_no_root() {
    print_test "4.2 - --skip-deps bypasses root check"
    if [[ $EUID -eq 0 ]]; then
        print_skip "Already running as root, cannot test"
    else
        # Should get past root check but fail on reader detection
        if ./setup-pgp-javacard.sh --skip-deps 2>&1 | grep -q -E "reader|pcscd" && \
           ! ./setup-pgp-javacard.sh --skip-deps 2>&1 | grep -q -i "root.*required"; then
            print_pass "--skip-deps bypasses root check"
        else
            print_fail "--skip-deps doesn't bypass root check properly"
        fi
    fi
}

# Test Phase 5: Distribution Detection (if root)

test_5_1_distro_detection() {
    print_test "5.1 - Distribution detection"

    if [[ ! -f /etc/os-release ]]; then
        print_skip "No /etc/os-release file"
        return
    fi

    . /etc/os-release

    case "$ID" in
        ubuntu|debian)
            print_pass "Detected Debian/Ubuntu: $ID"
            ;;
        arch|manjaro)
            print_pass "Detected Arch Linux: $ID"
            ;;
        fedora|rhel|centos)
            print_pass "Detected Fedora/RHEL: $ID"
            ;;
        *)
            print_info "Distribution: $ID (may not be fully supported)"
            ;;
    esac
}

# Test Phase 6: File Structure

test_6_1_temp_dir_creation() {
    print_test "6.1 - Temporary directory handling"

    # Clean up any existing temp dir
    rm -rf .tmp 2>/dev/null

    # Script should create .tmp when it downloads files
    # We can't fully test this without running the script, so we test the logic
    if grep -q "mkdir -p.*TEMP_DIR" setup-pgp-javacard.sh; then
        print_pass "Script creates temporary directory"
    else
        print_fail "No temporary directory creation found"
    fi
}

test_6_2_export_path_default() {
    print_test "6.2 - Default export path defined"
    if grep -q 'EXPORT_PATH=.*pgp-export' setup-pgp-javacard.sh; then
        print_pass "Default export path defined"
    else
        print_fail "Default export path not found"
    fi
}

# Test Phase 7: Function Definitions

test_7_1_essential_functions() {
    print_test "7.1 - Essential functions defined"
    local required_functions=(
        "install_dependencies"
        "download_gp"
        "download_cap"
        "verify_reader"
        "reset_card"
        "install_applet"
        "generate_keys"
        "export_public_key"
    )

    local all_present=true
    for func in "${required_functions[@]}"; do
        if ! grep -q "^${func}()" setup-pgp-javacard.sh; then
            print_info "Missing function: $func"
            all_present=false
        fi
    done

    if $all_present; then
        print_pass "All essential functions defined"
    else
        print_fail "Some essential functions missing"
    fi
}

test_7_2_error_handling() {
    print_test "7.2 - Error handling present"
    if grep -q "set -e" setup-pgp-javacard.sh; then
        print_pass "Exit on error enabled (set -e)"
    else
        print_fail "No exit on error (set -e)"
    fi

    if grep -q "set -u" setup-pgp-javacard.sh; then
        print_pass "Exit on undefined variable (set -u)"
    else
        print_fail "No undefined variable check (set -u)"
    fi
}

# Test Phase 8: External Dependencies Check

test_8_1_wget_or_curl() {
    print_test "8.1 - wget or curl available"
    if command -v wget &>/dev/null || command -v curl &>/dev/null; then
        print_pass "Download tool available (wget or curl)"
    else
        print_fail "Neither wget nor curl available"
    fi
}

test_8_2_gpg_available() {
    print_test "8.2 - GPG availability"
    if command -v gpg &>/dev/null || command -v gpg2 &>/dev/null; then
        print_pass "GPG available"
    else
        print_skip "GPG not installed (expected in container)"
    fi
}

test_8_3_java_available() {
    print_test "8.3 - Java availability"
    if command -v java &>/dev/null; then
        print_pass "Java available"
    else
        print_skip "Java not installed (expected in container)"
    fi
}

test_8_4_systemctl_available() {
    print_test "8.4 - systemctl availability"
    if command -v systemctl &>/dev/null; then
        print_pass "systemctl available"
    else
        print_skip "systemctl not available (expected in minimal container)"
    fi
}

# Test Phase 9: Security Checks

test_9_1_no_hardcoded_secrets() {
    print_test "9.1 - No hardcoded secrets/keys"
    # Check for potential secrets (excluding default PINs which are documented)
    if grep -i -E "password|secret|apikey|token" setup-pgp-javacard.sh | grep -v -i -E "PIN|123456|12345678|comment|#|Default" | grep -q .; then
        print_fail "Potential hardcoded secrets found"
    else
        print_pass "No hardcoded secrets detected"
    fi
}

test_9_2_secure_downloads() {
    print_test "9.2 - HTTPS used for downloads"
    if grep -E "http://" setup-pgp-javacard.sh | grep -v "https://" | grep -v "#" | grep -q .; then
        print_fail "Insecure HTTP URLs found"
    else
        print_pass "Only HTTPS URLs used"
    fi
}

test_9_3_file_permissions() {
    print_test "9.3 - File permission handling"
    if grep -q "chmod 600" setup-pgp-javacard.sh && grep -q "chmod 700" setup-pgp-javacard.sh; then
        print_pass "Secure file permissions set"
    else
        print_fail "Missing file permission handling"
    fi
}

# Test Phase 10: Documentation

test_10_1_readme_exists() {
    print_test "10.1 - README.md exists"
    if [[ -f README.md ]]; then
        print_pass "README.md found"
    else
        print_fail "README.md missing"
    fi
}

test_10_2_readme_usage() {
    print_test "10.2 - README contains usage examples"
    if [[ -f README.md ]] && grep -q "Usage\|Example" README.md; then
        print_pass "README contains usage information"
    else
        print_fail "README missing usage examples"
    fi
}

test_10_3_testing_doc() {
    print_test "10.3 - TESTING.md exists"
    if [[ -f TESTING.md ]]; then
        print_pass "TESTING.md found"
    else
        print_fail "TESTING.md missing"
    fi
}

# Test Phase 11: Code Quality

test_11_1_comments() {
    print_test "11.1 - Code has comments"
    local comment_count=$(grep -c "^#" setup-pgp-javacard.sh || echo 0)
    if [[ $comment_count -gt 20 ]]; then
        print_pass "Adequate comments ($comment_count lines)"
    else
        print_fail "Insufficient comments ($comment_count lines)"
    fi
}

test_11_2_function_count() {
    print_test "11.2 - Modular design (function count)"
    local function_count=$(grep -c "^[a-z_]*() {" setup-pgp-javacard.sh || echo 0)
    if [[ $function_count -gt 15 ]]; then
        print_pass "Good modularization ($function_count functions)"
    else
        print_fail "Poor modularization ($function_count functions)"
    fi
}

test_11_3_line_length() {
    print_test "11.3 - Reasonable line lengths"
    local long_lines=$(awk 'length > 120' setup-pgp-javacard.sh | wc -l)
    if [[ $long_lines -lt 10 ]]; then
        print_pass "Most lines under 120 chars"
    else
        print_fail "Too many long lines ($long_lines > 120 chars)"
    fi
}

# Test Phase 12: URL Availability

test_12_1_gp_url() {
    print_test "12.1 - GlobalPlatformPro URL reachable"
    local gp_url="https://github.com/martinpaljak/GlobalPlatformPro"
    if curl -sf -L --head "$gp_url" >/dev/null 2>&1; then
        print_pass "GlobalPlatformPro URL accessible"
    else
        print_skip "Cannot reach GitHub (network issue or rate limit)"
    fi
}

test_12_2_smartpgp_url() {
    print_test "12.2 - SmartPGP URL reachable"
    local smartpgp_url="https://github.com/DangerousThings/flexsecure-applets"
    if curl -sf -L --head "$smartpgp_url" >/dev/null 2>&1; then
        print_pass "SmartPGP URL accessible"
    else
        print_skip "Cannot reach GitHub (network issue or rate limit)"
    fi
}

# Main test execution

run_all_tests() {
    echo ""
    echo "========================================="
    echo "  PGP-Smarty Automated Test Suite"
    echo "========================================="
    echo ""

    print_info "Environment: $(uname -s) $(uname -r)"
    print_info "Shell: $BASH_VERSION"
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        print_info "Distribution: $NAME $VERSION_ID"
    fi
    print_info "Running as: $(whoami) (UID: $EUID)"
    echo ""

    echo "=== Phase 1: Pre-Flight Checks ==="
    test_1_1_syntax
    test_1_2_executable
    test_1_3_shebang
    test_1_4_help_short
    test_1_5_help_long
    test_1_6_help_content
    echo ""

    echo "=== Phase 2: Argument Parsing ==="
    test_2_1_invalid_option
    test_2_2_skip_deps
    test_2_3_no_revoke
    test_2_4_export_path
    test_2_5_curve_option
    test_2_6_reset_only
    echo ""

    echo "=== Phase 3: Input Validation ==="
    test_3_1_invalid_curve
    test_3_2_valid_curves
    echo ""

    echo "=== Phase 4: Root Check ==="
    test_4_1_root_required
    test_4_2_skip_deps_no_root
    echo ""

    echo "=== Phase 5: Distribution Detection ==="
    test_5_1_distro_detection
    echo ""

    echo "=== Phase 6: File Structure ==="
    test_6_1_temp_dir_creation
    test_6_2_export_path_default
    echo ""

    echo "=== Phase 7: Function Definitions ==="
    test_7_1_essential_functions
    test_7_2_error_handling
    echo ""

    echo "=== Phase 8: External Dependencies ==="
    test_8_1_wget_or_curl
    test_8_2_gpg_available
    test_8_3_java_available
    test_8_4_systemctl_available
    echo ""

    echo "=== Phase 9: Security Checks ==="
    test_9_1_no_hardcoded_secrets
    test_9_2_secure_downloads
    test_9_3_file_permissions
    echo ""

    echo "=== Phase 10: Documentation ==="
    test_10_1_readme_exists
    test_10_2_readme_usage
    test_10_3_testing_doc
    echo ""

    echo "=== Phase 11: Code Quality ==="
    test_11_1_comments
    test_11_2_function_count
    test_11_3_line_length
    echo ""

    echo "=== Phase 12: URL Availability ==="
    test_12_1_gp_url
    test_12_2_smartpgp_url
    echo ""

    # Summary
    echo "========================================="
    echo "  Test Summary"
    echo "========================================="
    echo "Tests Run:    $TESTS_RUN"
    echo "Tests Passed: $TESTS_PASSED"
    echo "Tests Failed: $TESTS_FAILED"
    echo "Tests Skipped: $TESTS_SKIPPED"
    echo ""

    if [[ $TESTS_FAILED -gt 0 ]]; then
        echo -e "${RED}Failed Tests:${NC}"
        for test in "${FAILED_TESTS[@]}"; do
            echo "  - $test"
        done
        echo ""
    fi

    if [[ $TESTS_SKIPPED -gt 0 ]]; then
        echo -e "${YELLOW}Skipped Tests:${NC}"
        for test in "${SKIPPED_TESTS[@]}"; do
            echo "  - $test"
        done
        echo ""
    fi

    if [[ $TESTS_FAILED -eq 0 ]]; then
        echo -e "${GREEN}=========================================${NC}"
        echo -e "${GREEN}  ALL TESTS PASSED!${NC}"
        echo -e "${GREEN}=========================================${NC}"
        exit 0
    else
        echo -e "${RED}=========================================${NC}"
        echo -e "${RED}  SOME TESTS FAILED${NC}"
        echo -e "${RED}=========================================${NC}"
        exit 1
    fi
}

# Run tests
run_all_tests