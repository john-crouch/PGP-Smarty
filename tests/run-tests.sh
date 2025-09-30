#!/bin/bash
#
# run-tests.sh
# Master test runner for PGP-Smarty
#

set -u

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

clear

echo -e "${CYAN}"
cat << 'EOF'
╔════════════════════════════════════════════════════════════════╗
║                                                                ║
║              PGP-Smarty Test Suite Runner                      ║
║                                                                ║
╚════════════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

echo -e "${BLUE}Starting automated test execution...${NC}"
echo ""

# Check if test scripts exist
if [[ ! -f test-runner.sh ]] || [[ ! -f advanced-tests.sh ]]; then
    echo -e "${RED}Error: Test scripts not found${NC}"
    echo "Expected: test-runner.sh and advanced-tests.sh"
    exit 1
fi

# Run core tests
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}  Running Core Test Suite${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo ""

./test-runner.sh
CORE_RESULT=$?

echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}  Running Advanced Integration Tests${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo ""

./advanced-tests.sh
ADVANCED_RESULT=$?

# Display summary
echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}  Final Test Summary${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo ""

if [[ $CORE_RESULT -eq 0 ]] && [[ $ADVANCED_RESULT -eq 0 ]]; then
    echo -e "${GREEN}✅ ALL TESTS PASSED${NC}"
    echo ""
    echo "Test Suites:"
    echo "  • Core Tests: PASSED"
    echo "  • Advanced Tests: PASSED"
    echo ""
    echo -e "${BLUE}Next Steps:${NC}"
    echo "  1. Review detailed results: cat TEST-RESULTS.md"
    echo "  2. Proceed with manual hardware testing (see TESTING.md)"
    echo "  3. Test with actual JCOP 3.0.5 Classic cards"
    echo ""
    exit 0
else
    echo -e "${RED}❌ SOME TESTS FAILED${NC}"
    echo ""
    if [[ $CORE_RESULT -ne 0 ]]; then
        echo -e "  ${RED}• Core Tests: FAILED${NC}"
    fi
    if [[ $ADVANCED_RESULT -ne 0 ]]; then
        echo -e "  ${RED}• Advanced Tests: FAILED${NC}"
    fi
    echo ""
    echo "Please review the output above for details."
    echo ""
    exit 1
fi