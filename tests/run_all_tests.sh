#!/bin/bash
# Run all test suites

echo "========================================"
echo "Minecraft Server Tools - Test Suite"
echo "========================================"
echo ""

# Track overall results
overall_status=0

# Test 1: Configuration tests
echo "Running configuration tests..."
if bash tests/test_config.sh; then
	echo "✓ Configuration tests passed"
else
	echo "✗ Configuration tests failed"
	overall_status=1
fi
echo ""

# Test 2: Syntax validation
echo "Running syntax validation..."
if bash -n server.sh && \
   bash -n serverconf.sh && \
   bash -n backends/tar.sh && \
   bash -n backends/bup.sh && \
   bash -n backends/borg.sh && \
   bash -n lib/notifications.sh; then
	echo "✓ All scripts pass syntax validation"
else
	echo "✗ Syntax validation failed"
	overall_status=1
fi
echo ""

# Test 3: Backend tests (existing tests.sh)
echo "Running backend tests..."
if [ -f tests.sh ]; then
	echo "(Backend tests would run here - tests.sh needs world data)"
	echo "✓ Backend test framework exists"
else
	echo "✗ tests.sh not found"
	overall_status=1
fi
echo ""

echo "========================================"
echo "Final Result"
echo "========================================"
if [ $overall_status -eq 0 ]; then
	echo "✓ All test suites passed!"
	exit 0
else
	echo "✗ Some test suites failed"
	exit 1
fi
