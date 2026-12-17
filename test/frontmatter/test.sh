#!/usr/bin/env bash
# Test suite for bin/frontmatter

set -euo pipefail

FIXTURES="$(cd "$(dirname "$0")" && pwd)/fixtures"
FRONTMATTER="$(cd "$(dirname "$0")/../../bin" && pwd)/frontmatter"

GREEN=$(tput setaf 2 2>/dev/null || echo '')
RED=$(tput setaf 1 2>/dev/null || echo '')
NC=$(tput sgr0 2>/dev/null || echo '')

pass() {
    echo -e "${GREEN}✓${NC} $1"
}

fail() {
    echo -e "${RED}✗${NC} $1"
    exit 1
}

# Test 1: Single file with front-matter
OUTPUT=$("$FRONTMATTER" "$FIXTURES/valid.md")
EXPECTED="title: Valid File
author: Test"
if [[ "$OUTPUT" == "$EXPECTED" ]] ; then
    pass "Single file with front-matter"
else
    fail "Single file with front-matter: got '$OUTPUT', expected '$EXPECTED'"
fi

# Missing front matter is a successful, quiet result.
OUTPUT=$("$FRONTMATTER" "$FIXTURES/no-fm.md" 2>&1)
[[ -z "$OUTPUT" ]] || fail "Missing front-matter should be quiet"
pass "Missing front-matter is quiet"

# Test 3: Single file with empty front-matter
OUTPUT=$("${FRONTMATTER:-bin/frontmatter}" "$FIXTURES/empty-fm.md")
# Empty front-matter should output nothing between the --- delimiters
if [[ -z "$OUTPUT" ]] ; then
    pass "Single file with empty front-matter"
else
    fail "Single file with empty front-matter: got '$OUTPUT'"
fi

# Test 4: Directory with valid files
OUTPUT=$("${FRONTMATTER:-bin/frontmatter}" "$FIXTURES" 2>&1)
if [[ "$OUTPUT" == *"valid.md"* ]] && [[ "$OUTPUT" == *"valid.txt"* ]] && [[ "$OUTPUT" == *"nested.md"* ]] ; then
    pass "Directory finds nested files with front-matter"
else
    fail "Directory search: got '$OUTPUT'"
fi

# Test 5: Non-existent path (should warn)
OUTPUT=$("$FRONTMATTER" /tmp/nonexistent_dir_12345 2>&1 || true)
if [[ "$OUTPUT" == *"warning: not a file or directory: /tmp/nonexistent_dir_12345"* ]] ; then
    pass "Non-existent path warns"
else
    fail "Non-existent path: got '$OUTPUT'"
fi

# Empty directory and binary files are quiet.
OUTPUT=$("$FRONTMATTER" "$FIXTURES/empty_dir" "$FIXTURES/binary.bin" 2>&1)
[[ -z "$OUTPUT" ]] || fail "Inputs without front-matter should be quiet"
pass "Inputs without front-matter are quiet"

# Test 6: Multiple files
OUTPUT=$("${FRONTMATTER:-bin/frontmatter}" "$FIXTURES/valid.md" "$FIXTURES/valid.txt" 2>&1)
if [[ "$OUTPUT" == *"valid.md"* ]] && [[ "$OUTPUT" == *"valid.txt"* ]] ; then
    pass "Multiple files mode"
else
    fail "Multiple files: got '$OUTPUT'"
fi

# Test 7: Directory with subdirectory
OUTPUT=$("${FRONTMATTER:-bin/frontmatter}" "$FIXTURES" 2>&1)
if [[ "$OUTPUT" == *"subdir/nested.md"* ]] ; then
    pass "Recursive directory search"
else
    fail "Recursive search: got '$OUTPUT'"
fi

# Test 8: Non-matching file in directory (should be silently ignored)
OUTPUT=$("${FRONTMATTER:-bin/frontmatter}" "$FIXTURES" 2>&1)
if [[ "$OUTPUT" != *"no-fm.md"* ]] ; then
    pass "Non-matching files in directory are silently ignored"
else
    fail "Non-matching files: should be ignored but got '$OUTPUT'"
fi

# Test 9: Help output
OUTPUT=$("$FRONTMATTER" -h 2>&1 || true)
if [[ "$OUTPUT" == *"Prints the front-matter block"* ]] ; then
    pass "Help flag works"
else
    fail "Help flag: got '$OUTPUT'"
fi

# Test 10: No arguments
OUTPUT=$("$FRONTMATTER" 2>&1 || true)
if [[ "$OUTPUT" == *"Prints the front-matter block"* ]] ; then
    pass "No arguments shows usage"
else
    fail "No arguments: got '$OUTPUT'"
fi

# Regression cases: internal rules, malformed blocks and paths with spaces.
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT
cp "$FIXTURES/../regression/internal-rules.md" "$TEST_DIR/internal.md"
cp "$FIXTURES/../regression/unterminated.md" "$TEST_DIR/broken.md"
cp "$FIXTURES/valid.md" "$TEST_DIR/first note.md"
cp "$FIXTURES/valid.txt" "$TEST_DIR/first draft.md"
"$FRONTMATTER" "$TEST_DIR/internal.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || fail "Internal rules status"
[[ ! -s "$TEST_DIR/out" && ! -s "$TEST_DIR/err" ]] || fail "Internal rules mistaken for front-matter"
STATUS=0
"$FRONTMATTER" "$TEST_DIR/broken.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 && ! -s "$TEST_DIR/out" ]] || fail "Unterminated block leaked output or wrong status"
[[ $(cat "$TEST_DIR/err") == *"$TEST_DIR/broken.md"* ]] || fail "Unterminated block missing diagnostic"
STATUS=0
"$FRONTMATTER" --summary "$TEST_DIR/first note.md" "$TEST_DIR/broken.md" "$TEST_DIR/first draft.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 ]] || fail "Summary did not propagate failure"
OUTPUT=$(cat "$TEST_DIR/out")
[[ "$OUTPUT" == *"$TEST_DIR/first note.md"* && "$OUTPUT" == *"$TEST_DIR/first draft.md"* && "$OUTPUT" != *"broken.md"* ]] || fail "Summary paths or malformed row: $OUTPUT"
STATUS=0
"$FRONTMATTER" "$TEST_DIR" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 ]] || fail "Directory did not propagate malformed block"
[[ $(cat "$TEST_DIR/out") != *"body must not leak"* && $(cat "$TEST_DIR/out") != *"==> $TEST_DIR/broken.md <=="* ]] || fail "Directory leaked malformed block"
printf '%s\n' '---' '---' '# Inferred title' >"$TEST_DIR/title.md"
OUTPUT=$("$FRONTMATTER" --titles "$TEST_DIR/title.md")
[[ "$OUTPUT" == 'title: Inferred title' ]] || fail "Title inference for empty block"
OUTPUT=$("$FRONTMATTER" --summary "$FIXTURES/no-fm.md" "$FIXTURES/empty_dir")
[[ -z "$OUTPUT" ]] || fail "Empty summary should have no header"
OUTPUT=$("$FRONTMATTER" --summary "$FIXTURES/empty-fm.md")
[[ "$OUTPUT" == *"$FIXTURES/empty-fm.md"* ]] || fail "Empty block missing from summary"
STATUS=0
"$FRONTMATTER" /tmp/nonexistent_dir_12345 >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 ]] || fail "Invalid path status"
mkdir "$TEST_DIR/mock"
printf '%s\n' '#!/bin/sh' 'exit 1' >"$TEST_DIR/mock/find"
chmod +x "$TEST_DIR/mock/find"
STATUS=0
PATH="$TEST_DIR/mock:$PATH" "$FRONTMATTER" "$FIXTURES" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 ]] || fail "Directory traversal failure status"
pass "Parsing, diagnostics, and full summary paths"

echo -e "\n${GREEN}All tests passed!${NC}"
