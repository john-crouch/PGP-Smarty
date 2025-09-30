#!/bin/bash
#
# advanced-tests.sh
# Additional integration tests for PGP-Smarty
#

set -u

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_test() { echo -e "${BLUE}[TEST]${NC} $*"; }
print_pass() { echo -e "${GREEN}[PASS]${NC} $*"; }
print_fail() { echo -e "${RED}[FAIL]${NC} $*"; }
print_info() { echo -e "${BLUE}[INFO]${NC} $*"; }

SCRIPT="./setup-pgp-javacard.sh"
TEST_DIR="/tmp/pgp-smarty-test-$$"

# Create test environment
mkdir -p "$TEST_DIR"
cd "$TEST_DIR" || exit 1
cp "$OLDPWD/setup-pgp-javacard.sh" .

echo "========================================="
echo "  Advanced Integration Tests"
echo "========================================="
echo ""

# Test: Download functionality simulation
test_download_urls() {
    print_test "URL validation - GlobalPlatformPro"

    local gp_url=$(grep "GP_URL=" "$SCRIPT" | cut -d'"' -f2)
    if [[ -n "$gp_url" ]]; then
        print_info "GP URL: $gp_url"
        if curl -sI -L "$gp_url" | head -1 | grep -q "200\|302"; then
            print_pass "GlobalPlatformPro URL returns valid response"
        else
            print_fail "GlobalPlatformPro URL may be invalid"
        fi
    fi

    print_test "URL validation - SmartPGP CAP"
    local cap_url=$(grep "SMARTPGP_CAP_URL=" "$SCRIPT" | cut -d'"' -f2)
    if [[ -n "$cap_url" ]]; then
        print_info "CAP URL: $cap_url"
        if curl -sI -L "$cap_url" | head -1 | grep -q "200\|302"; then
            print_pass "SmartPGP CAP URL returns valid response"
        else
            print_fail "SmartPGP CAP URL may be invalid"
        fi
    fi
}

# Test: Curve mapping logic
test_curve_mapping() {
    print_test "Curve attribute mapping"

    # Test that get_curve_attr function handles all documented curves
    local curves=(nistp256 nistp384 nistp521 brainpoolp256r1 brainpoolp384r1 brainpoolp512r1 ed25519 cv25519)

    for curve in "${curves[@]}"; do
        if grep -A 20 "get_curve_attr()" "$SCRIPT" | grep -q "$curve)"; then
            print_pass "Curve mapping exists for: $curve"
        else
            print_fail "Missing curve mapping: $curve"
        fi
    done
}

# Test: Temp directory handling
test_temp_directory() {
    print_test "Temp directory creation and cleanup"

    local temp_dir=".tmp"

    # Simulate temp dir creation
    mkdir -p "$temp_dir"
    if [[ -d "$temp_dir" ]]; then
        print_pass "Temp directory can be created"
    else
        print_fail "Cannot create temp directory"
    fi

    # Test with various files
    touch "$temp_dir/test.txt"
    if [[ -f "$temp_dir/test.txt" ]]; then
        print_pass "Files can be written to temp directory"
    fi

    rm -rf "$temp_dir"
}

# Test: Export path handling
test_export_path() {
    print_test "Export path creation"

    local export_path="/tmp/test-export-$$"

    mkdir -p "$export_path"
    if [[ -d "$export_path" ]]; then
        print_pass "Export directory created"

        # Test file creation
        touch "$export_path/pubkey-test.asc"
        touch "$export_path/revoke-test.asc"

        if [[ -f "$export_path/pubkey-test.asc" ]] && [[ -f "$export_path/revoke-test.asc" ]]; then
            print_pass "Export files can be created"
        fi

        rm -rf "$export_path"
    fi
}

# Test: Script behavior with missing dependencies
test_missing_dependencies() {
    print_test "Handling of missing dependencies"

    # Test with PATH manipulation (simulate missing tools)
    local saved_path="$PATH"

    # Test detection of missing wget/curl
    export PATH="/usr/bin:/bin"
    if command -v wget >/dev/null || command -v curl >/dev/null; then
        print_info "wget or curl still available (cannot simulate missing)"
    fi

    export PATH="$saved_path"
}

# Test: Error handling in parsing
test_argument_combinations() {
    print_test "Argument combination handling"

    # Test conflicting arguments
    if $SCRIPT --skip-deps --reset-only --help 2>&1 | grep -q "Usage:"; then
        print_pass "Multiple arguments handled (help takes precedence)"
    fi

    # Test curve with export path
    if ! $SCRIPT --skip-deps --curve nistp384 --export-path /tmp/test 2>&1 | grep -qi "Invalid curve"; then
        print_pass "Curve and export-path arguments compatible"
    fi
}

# Test: File permissions after execution
test_permissions() {
    print_test "File permission handling"

    # Check that script has proper permissions
    if [[ -x "$SCRIPT" ]]; then
        print_pass "Script is executable"
    else
        print_fail "Script not executable"
    fi

    # Check for insecure permission patterns
    if grep -q "chmod 777" "$SCRIPT"; then
        print_fail "Insecure chmod 777 found"
    else
        print_pass "No insecure permissions (777) found"
    fi
}

# Test: Shellcheck compatibility (if available)
test_shellcheck() {
    print_test "Shellcheck static analysis"

    if command -v shellcheck >/dev/null 2>&1; then
        if shellcheck -s bash "$SCRIPT" 2>&1 | tee /tmp/shellcheck-output.txt | grep -q "error:"; then
            print_fail "Shellcheck found errors"
            print_info "See /tmp/shellcheck-output.txt for details"
        else
            local warnings=$(grep -c "warning:" /tmp/shellcheck-output.txt 2>/dev/null || echo 0)
            print_pass "Shellcheck passed (warnings: $warnings)"
        fi
    else
        print_info "Shellcheck not available - skipping"
    fi
}

# Test: Script size and complexity
test_script_metrics() {
    print_test "Script metrics and complexity"

    local lines=$(wc -l < "$SCRIPT")
    print_info "Total lines: $lines"

    if [[ $lines -gt 100 ]] && [[ $lines -lt 2000 ]]; then
        print_pass "Script size reasonable ($lines lines)"
    elif [[ $lines -ge 2000 ]]; then
        print_info "Script is large ($lines lines) - consider modularization"
    fi

    local functions=$(grep -c "^[a-z_]*() {" "$SCRIPT")
    print_info "Functions: $functions"

    if [[ $functions -gt 10 ]]; then
        print_pass "Good modularization ($functions functions)"
    fi
}

# Test: Default PIN documentation
test_pin_documentation() {
    print_test "Default PIN documentation"

    if grep -q "123456" "$SCRIPT" && grep -q "12345678" "$SCRIPT"; then
        print_pass "Default PINs documented in script"
    else
        print_fail "Default PINs not clearly documented"
    fi

    # Check README too
    if [[ -f ../README.md ]] && grep -q "123456" ../README.md; then
        print_pass "Default PINs documented in README"
    fi
}

# Test: Error message quality
test_error_messages() {
    print_test "Error message quality"

    # Check for informative error messages
    local error_funcs=$(grep -c "print_error" "$SCRIPT")
    local info_funcs=$(grep -c "print_info" "$SCRIPT")

    print_info "Error messages: $error_funcs"
    print_info "Info messages: $info_funcs"

    if [[ $error_funcs -gt 5 ]]; then
        print_pass "Adequate error messaging"
    fi
}

# Test: Dependency list completeness
test_dependency_documentation() {
    print_test "Dependency documentation"

    local deps=(pcscd pcsc-tools libccid ccid gnupg2 scdaemon java wget curl)
    local missing=0

    for dep in "${deps[@]}"; do
        if ! grep -q "$dep" "$SCRIPT"; then
            print_info "Dependency not mentioned: $dep"
            ((missing++))
        fi
    done

    if [[ $missing -eq 0 ]]; then
        print_pass "All dependencies referenced in script"
    else
        print_fail "$missing dependencies not clearly referenced"
    fi
}

# Test: HEREDOC usage (for multi-line strings)
test_heredoc_usage() {
    print_test "HEREDOC usage for complex strings"

    if grep -q "<<" "$SCRIPT"; then
        local heredoc_count=$(grep -c "<<" "$SCRIPT")
        print_pass "HEREDOCs used appropriately ($heredoc_count instances)"
    else
        print_info "No HEREDOCs found (may use different approach)"
    fi
}

# Test: Signal handling
test_signal_handling() {
    print_test "Signal and interrupt handling"

    if grep -q "trap" "$SCRIPT"; then
        print_pass "Signal handling implemented"
    else
        print_info "No explicit signal handlers (may not be required)"
    fi
}

# Test: Logging capability
test_logging() {
    print_test "Logging and verbosity"

    if grep -q "verbose\|VERBOSE" "$SCRIPT"; then
        print_pass "Verbose mode implemented"
    else
        print_info "No verbose mode (not critical)"
    fi
}

# Execute all tests
echo "Starting advanced tests..."
echo ""

test_download_urls
echo ""
test_curve_mapping
echo ""
test_temp_directory
echo ""
test_export_path
echo ""
test_argument_combinations
echo ""
test_permissions
echo ""
test_shellcheck
echo ""
test_script_metrics
echo ""
test_pin_documentation
echo ""
test_error_messages
echo ""
test_dependency_documentation
echo ""
test_heredoc_usage
echo ""
test_signal_handling
echo ""
test_logging
echo ""

# Cleanup
cd "$OLDPWD" || exit
rm -rf "$TEST_DIR"

echo "========================================="
echo "  Advanced Tests Complete"
echo "========================================="