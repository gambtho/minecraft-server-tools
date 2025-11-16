#!/bin/bash
# Common test functions and utilities

test_count=0
test_passed=0
test_failed=0

function assert_equals() {
	local expected="$1"
	local actual="$2"
	local message="${3:-Assertion failed}"

	test_count=$((test_count + 1))

	if [ "$expected" = "$actual" ]; then
		echo "✓ PASS: $message"
		test_passed=$((test_passed + 1))
		return 0
	else
		echo "✗ FAIL: $message"
		echo "  Expected: $expected"
		echo "  Actual:   $actual"
		test_failed=$((test_failed + 1))
		return 1
	fi
}

function assert_file_exists() {
	local file="$1"
	local message="${2:-File should exist: $file}"

	test_count=$((test_count + 1))

	if [ -f "$file" ]; then
		echo "✓ PASS: $message"
		test_passed=$((test_passed + 1))
		return 0
	else
		echo "✗ FAIL: $message"
		test_failed=$((test_failed + 1))
		return 1
	fi
}

function assert_success() {
	local command="$1"
	local message="${2:-Command should succeed}"

	test_count=$((test_count + 1))

	if eval "$command" > /dev/null 2>&1; then
		echo "✓ PASS: $message"
		test_passed=$((test_passed + 1))
		return 0
	else
		echo "✗ FAIL: $message"
		test_failed=$((test_failed + 1))
		return 1
	fi
}

function print_test_summary() {
	echo ""
	echo "========================================"
	echo "Test Summary"
	echo "========================================"
	echo "Total:  $test_count"
	echo "Passed: $test_passed"
	echo "Failed: $test_failed"
	echo "========================================"

	if [ $test_failed -eq 0 ]; then
		echo "✓ All tests passed!"
		return 0
	else
		echo "✗ Some tests failed"
		return 1
	fi
}
