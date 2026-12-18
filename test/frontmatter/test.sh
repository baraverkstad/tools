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

# Literal pipes belong to the path and field values, not table separators.
printf '%s\n' '---' 'title: Alpha | Beta' 'status: ready' '---' >"$TEST_DIR/pipe | name.md"
OUTPUT=$("$FRONTMATTER" --summary "$TEST_DIR/pipe | name.md")
[[ "$OUTPUT" == *"$TEST_DIR/pipe | name.md"* && "$OUTPUT" == *"Alpha | Beta"* && "$OUTPUT" == *"ready"* ]] || fail "Summary must preserve literal pipes: $OUTPUT"
pass "Summary preserves literal pipes"

# Complex values have an explicit marker; missing and empty fields differ.
cat >"$TEST_DIR/complex.md" <<'EOF'
---
title: "|"
tags:
  # comment
  - alpha
config:
  nested: true
description: >-
  some text
  another line
literal: |
  single line
empty:
zero: 0
flag: false
hint: "[one|two]"
---
EOF
printf '%s\n' '---' 'description: >-   ' '  preview text' '  more text' '---' >"$TEST_DIR/trailing.md"
TRAILING=$("$FRONTMATTER" --summary "$TEST_DIR/trailing.md")
[[ "$TRAILING" == *'preview text…'* ]] || fail "Summary block indicator with trailing spaces"
cat >"$TEST_DIR/simple.md" <<'EOF'
---
title: Plain
empty: scalar
---
EOF
OUTPUT=$("$FRONTMATTER" --summary "$TEST_DIR/complex.md" "$TEST_DIR/simple.md")
HEADER=$(printf '%s\n' "$OUTPUT" | sed -n '1p')
COMPLEX=$(printf '%s\n' "$OUTPUT" | sed -n '2p')
SIMPLE=$(printf '%s\n' "$OUTPUT" | sed -n '3p')
[[ "$HEADER" == *tags* && "$HEADER" == *description* && "$HEADER" != *nested* ]] || fail "Summary complex columns: $HEADER"
COMPLEX=${COMPLEX#"$TEST_DIR/complex.md"}
SIMPLE=${SIMPLE#"$TEST_DIR/simple.md"}
[[ "$COMPLEX" == *'"|"'* && "$COMPLEX" == *'…'*'…'*'some text…'* ]] || fail "Summary complex values: $COMPLEX"
[[ "$COMPLEX" == *'single line'* && "$COMPLEX" != *'single line…'* ]] || fail "Summary single-line block: $COMPLEX"
[[ "$COMPLEX" == *null* && "$COMPLEX" == *' 0 '* && "$COMPLEX" == *false* && "$COMPLEX" == *'"[one|two]"'* ]] || fail "Summary scalar values: $COMPLEX"
[[ "$SIMPLE" == *Plain* && "$SIMPLE" == *scalar* && "$SIMPLE" == *' - '* && "$SIMPLE" != *'…'* ]] || fail "Summary missing values: $SIMPLE"
pass "Summary distinguishes complex, empty, and missing values"

# Field selection preserves complete blocks and follows the requested order.
OUTPUT=$("$FRONTMATTER" --fields flag,tags,title,missing "$TEST_DIR/complex.md")
EXPECTED=$(printf '%s\n' 'flag: false' 'tags:' '  # comment' '  - alpha' 'title: "|"')
[[ "$OUTPUT" == "$EXPECTED" ]] || fail "Selected blocks and order: $OUTPUT"
OUTPUT=$("$FRONTMATTER" --summary --fields missing,title,tags,title "$TEST_DIR/simple.md" "$TEST_DIR/complex.md")
HEADER=$(printf '%s\n' "$OUTPUT" | sed -n '1p')
[[ "$HEADER" == *'missing'*'title'*'tags'* && "$HEADER" != *'title'*'title'* ]] || fail "Selected summary columns: $HEADER"
SIMPLE=$(printf '%s\n' "$OUTPUT" | sed -n '2p')
COMPLEX=$(printf '%s\n' "$OUTPUT" | sed -n '3p')
SIMPLE=${SIMPLE#"$TEST_DIR/simple.md"}
COMPLEX=${COMPLEX#"$TEST_DIR/complex.md"}
[[ "$SIMPLE" == *'-'*Plain*'-'* && "$COMPLEX" == *'-'*'"|"'*'…'* ]] || fail "Selected summary values: $OUTPUT"
printf '%s\n' '---' 'status: active' '-private: value' '# comment' 'next: other' '---' >"$TEST_DIR/hyphen.md"
OUTPUT=$("$FRONTMATTER" --fields status,-private "$TEST_DIR/hyphen.md")
EXPECTED=$(printf '%s\n' 'status: active' '-private: value')
[[ "$OUTPUT" == "$EXPECTED" ]] || fail "Hyphenated field boundary: $OUTPUT"
OUTPUT=$("$FRONTMATTER" --fields -private "$TEST_DIR/hyphen.md")
[[ "$OUTPUT" == '-private: value' ]] || fail "Select hyphenated field: $OUTPUT"
printf '%s\n' '---' 'tags:' '- alpha' '# separator' '- beta' 'status: ready' '---' >"$TEST_DIR/list-comment.md"
OUTPUT=$("$FRONTMATTER" --fields tags "$TEST_DIR/list-comment.md")
EXPECTED=$(printf '%s\n' 'tags:' '- alpha' '- beta')
[[ "$OUTPUT" == "$EXPECTED" ]] || fail "List items separated by comment: $OUTPUT"
OUTPUT=$("$FRONTMATTER" --fields title --titles "$TEST_DIR/title.md")
[[ "$OUTPUT" == 'title: Inferred title' ]] || fail "Selected inferred title"
OUTPUT=$("$FRONTMATTER" --fields status --titles "$TEST_DIR/title.md")
[[ -z "$OUTPUT" ]] || fail "Unselected inferred title"
for LIST in '' ',title' 'title,' 'title,,status'; do
    STATUS=0
    "$FRONTMATTER" --fields "$LIST" "$FIXTURES/valid.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
    [[ $STATUS -ne 0 && ! -s "$TEST_DIR/out" ]] || fail "Invalid fields list: $LIST"
done
STATUS=0
"$FRONTMATTER" --fields --summary "$FIXTURES/valid.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS -ne 0 && ! -s "$TEST_DIR/out" ]] || fail "Option mistaken for fields list"
STATUS=0
"$FRONTMATTER" --check --fields title "$FIXTURES/valid.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 && ! -s "$TEST_DIR/out" ]] || fail "Check and fields conflict"
pass "Field selection and ordering"

# CRLF delimiters work in extraction, summary and check modes.
printf '%s\r\n' '---' 'title: CRLF' 'status: ready' '---' '# Heading' >"$TEST_DIR/crlf.md"
printf '%s\r\n' 'title: CRLF' 'status: ready' >"$TEST_DIR/crlf-expected"
"$FRONTMATTER" "$TEST_DIR/crlf.md" >"$TEST_DIR/out" || fail "CRLF extraction status"
cmp -s "$TEST_DIR/crlf-expected" "$TEST_DIR/out" || fail "CRLF extraction must preserve line endings"
printf '%s\r\n' 'status: ready' 'title: CRLF' >"$TEST_DIR/crlf-expected"
"$FRONTMATTER" --fields status,title "$TEST_DIR/crlf.md" >"$TEST_DIR/out" || fail "CRLF field selection"
cmp -s "$TEST_DIR/crlf-expected" "$TEST_DIR/out" || fail "CRLF selected field order"
OUTPUT=$("$FRONTMATTER" --summary "$TEST_DIR/crlf.md")
[[ "$OUTPUT" == *CRLF* && "$OUTPUT" == *ready* && "$OUTPUT" != *$'\r'* ]] || fail "CRLF summary"
"$FRONTMATTER" --check "$TEST_DIR/crlf.md" || fail "CRLF check"
printf '%s\r\n' '---' 'status: ready' '---' '# CRLF heading' >"$TEST_DIR/crlf-title.md"
printf '%s\r\n' 'status: ready' 'title: CRLF heading' >"$TEST_DIR/crlf-expected"
"$FRONTMATTER" --titles "$TEST_DIR/crlf-title.md" >"$TEST_DIR/out" || fail "CRLF title status"
cmp -s "$TEST_DIR/crlf-expected" "$TEST_DIR/out" || fail "CRLF title inference"
pass "CRLF delimiters and output"

# Strip preserves the exact body, including CRLF and missing final newline.
printf '%s\r\n' '---' 'title: test' '---' '' >"$TEST_DIR/strip.md"
printf 'Body\r\nLast line' >>"$TEST_DIR/strip.md"
printf '\r\nBody\r\nLast line' >"$TEST_DIR/strip-expected"
"$FRONTMATTER" --strip "$TEST_DIR/strip.md" >"$TEST_DIR/out" || fail "Strip status"
cmp -s "$TEST_DIR/strip-expected" "$TEST_DIR/out" || fail "Strip must preserve exact body"
"$FRONTMATTER" --strip "$FIXTURES/../regression/internal-rules.md" >"$TEST_DIR/out" || fail "Strip missing status"
cmp -s "$FIXTURES/../regression/internal-rules.md" "$TEST_DIR/out" || fail "Strip must pass through missing front-matter"
printf '%s\n' '---' '---' >"$TEST_DIR/strip-empty.md"
"$FRONTMATTER" --strip "$TEST_DIR/strip-empty.md" >"$TEST_DIR/out" || fail "Strip empty block"
[[ ! -s "$TEST_DIR/out" ]] || fail "Strip empty body"
STATUS=0
"$FRONTMATTER" --strip "$TEST_DIR/broken.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 && ! -s "$TEST_DIR/out" && -s "$TEST_DIR/err" ]] || fail "Strip malformed block"
STATUS=0
"$FRONTMATTER" --strip --check "$TEST_DIR/strip.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 && ! -s "$TEST_DIR/out" ]] || fail "Strip conflicting options"
mkdir "$TEST_DIR/strip-dir"
cp "$TEST_DIR/strip.md" "$TEST_DIR/strip-dir/good.md"
cp "$TEST_DIR/broken.md" "$TEST_DIR/strip-dir/broken.md"
cp "$FIXTURES/no-fm.md" "$TEST_DIR/strip-dir/missing.md"
STATUS=0
"$FRONTMATTER" --strip "$TEST_DIR/strip-dir" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
OUTPUT=$(cat "$TEST_DIR/out")
[[ $STATUS == 2 && "$OUTPUT" == *'good.md'* && "$OUTPUT" != *'broken.md'* && "$OUTPUT" != *'missing.md'* ]] || fail "Strip directory filtering and errors"
STATUS=0
"$FRONTMATTER" --strip "$TEST_DIR/broken.md" "$TEST_DIR/strip.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
OUTPUT=$(cat "$TEST_DIR/out")
[[ $STATUS == 2 && "$OUTPUT" == *'strip.md'* && "$OUTPUT" != *'broken.md'* ]] || fail "Strip mixed files"
cp "$TEST_DIR/strip.md" "$TEST_DIR/topic=example.md"
(cd "$TEST_DIR" && "$FRONTMATTER" --strip topic=example.md </dev/null >out) || fail "Strip filename with equals sign"
cmp -s "$TEST_DIR/strip-expected" "$TEST_DIR/out" || fail "Strip filename with equals sign output"
pass "Strip preserves document bytes"

# Check mode has no stdout and distinguishes missing blocks from errors.
check-status() {
    local EXPECTED_STATUS=$1 STATUS=0
    shift
    "$FRONTMATTER" --check "$@" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
    [[ $STATUS -eq $EXPECTED_STATUS && ! -s "$TEST_DIR/out" ]] || fail "--check status $STATUS, expected $EXPECTED_STATUS: $*"
}
check-status 0 "$FIXTURES/valid.md" "$FIXTURES/empty-fm.md"
[[ ! -s "$TEST_DIR/err" ]] || fail "--check valid inputs should be quiet"
check-status 1 "$FIXTURES/no-fm.md"
[[ ! -s "$TEST_DIR/err" ]] || fail "--check missing front-matter should be quiet"
check-status 2 "$TEST_DIR/broken.md" "$FIXTURES/no-fm.md"
[[ -s "$TEST_DIR/err" ]] || fail "--check malformed input should report an error"
check-status 2 "$FIXTURES/no-fm.md" "$TEST_DIR/nonexistent"
check-status 2 --summary "$FIXTURES/valid.md"
mkdir "$TEST_DIR/check-empty" "$TEST_DIR/check-mixed"
check-status 0 "$TEST_DIR/check-empty"
cp "$FIXTURES/valid.md" "$TEST_DIR/check-mixed/valid.md"
cp "$FIXTURES/no-fm.md" "$TEST_DIR/check-mixed/missing.md"
check-status 1 "$TEST_DIR/check-mixed"
ln -s "$TEST_DIR/check-mixed" "$TEST_DIR/check-link"
check-status 1 "$TEST_DIR/check-link"
cp "$TEST_DIR/broken.md" "$TEST_DIR/check-mixed/broken.md"
check-status 2 "$TEST_DIR/check-mixed"
OUTPUT=$(find "$FIXTURES" -name valid.md -exec "$FRONTMATTER" --check {} \; -print)
[[ "$OUTPUT" == "$FIXTURES/valid.md" ]] || fail "--check with find -exec"
printf '%s\n' '#!/bin/sh' 'printf "%s\\0" "$CHECK_FILE"' 'exit 1' >"$TEST_DIR/mock/find"
STATUS=0
CHECK_FILE="$FIXTURES/no-fm.md" PATH="$TEST_DIR/mock:$PATH" "$FRONTMATTER" --check "$FIXTURES" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 && ! -s "$TEST_DIR/out" ]] || fail "--check must propagate traversal failure over missing"
pass "Check mode statuses and find integration"

# Explicit standard input behaves like a file in each output mode.
OUTPUT=$("$FRONTMATTER" - <"$FIXTURES/valid.md")
EXPECTED=$(printf '%s\n' 'title: Valid File' 'author: Test')
[[ "$OUTPUT" == "$EXPECTED" ]] || fail "Extract standard input"
OUTPUT=$("$FRONTMATTER" --fields author - <"$FIXTURES/valid.md")
[[ "$OUTPUT" == 'author: Test' ]] || fail "Fields from standard input"
OUTPUT=$("$FRONTMATTER" --summary --fields title - <"$FIXTURES/valid.md")
[[ "$OUTPUT" == *'Valid File'* ]] || fail "Summary from standard input"
OUTPUT=$("$FRONTMATTER" --titles - <"$TEST_DIR/title.md")
[[ "$OUTPUT" == 'title: Inferred title' ]] || fail "Title from standard input"
OUTPUT=$("$FRONTMATTER" "$FIXTURES/valid.txt" - <"$FIXTURES/valid.md")
[[ "$OUTPUT" == *"$FIXTURES/valid.txt"*'==> - <=='*'title: Valid File'* ]] || fail "Mixed standard input markers"
"$FRONTMATTER" --strip - <"$TEST_DIR/strip.md" >"$TEST_DIR/out" || fail "Strip standard input"
cmp -s "$TEST_DIR/strip-expected" "$TEST_DIR/out" || fail "Strip standard input bytes"
"$FRONTMATTER" --check - <"$FIXTURES/valid.md" || fail "Check standard input"
STATUS=0
"$FRONTMATTER" --check - <"$FIXTURES/no-fm.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 1 && ! -s "$TEST_DIR/out" && ! -s "$TEST_DIR/err" ]] || fail "Check missing standard input"
STATUS=0
"$FRONTMATTER" - <"$TEST_DIR/broken.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 && ! -s "$TEST_DIR/out" && $(cat "$TEST_DIR/err") == *'front-matter: -'* ]] || fail "Malformed standard input diagnostic"
STATUS=0
"$FRONTMATTER" - - <"$FIXTURES/valid.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 && ! -s "$TEST_DIR/out" ]] || fail "Duplicate standard input"
STATUS=0
"$FRONTMATTER" --fields - <"$FIXTURES/valid.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS -ne 0 && ! -s "$TEST_DIR/out" ]] || fail "Fields missing list before standard input"
mkdir "$TEST_DIR/spool-dir"
cp "$FIXTURES/valid.md" "$TEST_DIR/spool-dir/document.md"
OUTPUT=$(TMPDIR="$TEST_DIR/spool-dir" "$FRONTMATTER" --summary - "$TEST_DIR/spool-dir" <"$FIXTURES/valid.md")
[[ $(printf '%s\n' "$OUTPUT" | wc -l | tr -d ' ') == 3 ]] || fail "Temporary input appeared in directory results"
[[ $(find "$TEST_DIR/spool-dir" -type f | wc -l | tr -d ' ') == 1 ]] || fail "Temporary input not cleaned up"
mkdir "$TEST_DIR/-" "$TEST_DIR/-docs"
cp "$FIXTURES/valid.md" "$TEST_DIR/-docs/document.md"
OUTPUT=$(cd "$TEST_DIR" && "$FRONTMATTER" --summary - <"$FIXTURES/valid.md")
[[ "$OUTPUT" == *'Valid File'* ]] || fail "Standard input with directory named dash"
(cd "$TEST_DIR" && "$FRONTMATTER" --check - <"$FIXTURES/valid.md") || fail "Check standard input with directory named dash"
(cd "$TEST_DIR" && "$FRONTMATTER" --strip - <"$TEST_DIR/strip.md" >out) || fail "Strip standard input with directory named dash"
cmp -s "$TEST_DIR/strip-expected" "$TEST_DIR/out" || fail "Strip bytes with directory named dash"
printf 'literal content without newline' >"$TEST_DIR/-n"
(cd "$TEST_DIR" && "$FRONTMATTER" --strip -- -n </dev/null >out) || fail "Strip dash-prefixed file"
cmp -s "$TEST_DIR/-n" "$TEST_DIR/out" || fail "Strip dash-prefixed file bytes"
OUTPUT=$(cd "$TEST_DIR" && "$FRONTMATTER" --summary -- -docs)
[[ "$OUTPUT" == *'Valid File'* ]] || fail "Dash-prefixed directory"
pass "Explicit standard input"

# Get returns raw field values and preserves block content.
OUTPUT=$("$FRONTMATTER" --get title "$TEST_DIR/complex.md")
[[ "$OUTPUT" == '"|"' ]] || fail "Get quoted value"
OUTPUT=$("$FRONTMATTER" --get tags "$TEST_DIR/complex.md")
EXPECTED=$(printf '%s\n' '  # comment' '  - alpha')
[[ "$OUTPUT" == "$EXPECTED" ]] || fail "Get block list: $OUTPUT"
OUTPUT=$("$FRONTMATTER" --get description "$TEST_DIR/complex.md")
EXPECTED=$(printf '%s\n' '>-' '  some text' '  another line')
[[ "$OUTPUT" == "$EXPECTED" ]] || fail "Get multiline value: $OUTPUT"
OUTPUT=$("$FRONTMATTER" --get missing "$TEST_DIR/complex.md")
[[ -z "$OUTPUT" ]] || fail "Get missing field"
OUTPUT=$("$FRONTMATTER" --get title --titles "$TEST_DIR/title.md")
[[ "$OUTPUT" == 'Inferred title' ]] || fail "Get inferred title"
OUTPUT=$("$FRONTMATTER" --get title "$TEST_DIR/simple.md" "$TEST_DIR/complex.md")
[[ "$OUTPUT" == *'simple.md'*Plain*'complex.md'*'"|"'* ]] || fail "Get multiple files"
OUTPUT=$("$FRONTMATTER" --get title - <"$FIXTURES/valid.md")
[[ "$OUTPUT" == 'Valid File' ]] || fail "Get standard input"
printf '%s\n' '---' 'status: active' '' 'body: |' '  line' '' 'title: Next' 'empty:' '' '' '---' >"$TEST_DIR/get-separators.md"
printf 'active\n' >"$TEST_DIR/get-expected"
"$FRONTMATTER" --get status "$TEST_DIR/get-separators.md" >"$TEST_DIR/out" || fail "Get scalar status"
cmp -s "$TEST_DIR/get-expected" "$TEST_DIR/out" || fail "Get scalar separator"
printf '|\n  line\n\n' >"$TEST_DIR/get-expected"
"$FRONTMATTER" --get body "$TEST_DIR/get-separators.md" >"$TEST_DIR/out" || fail "Get block status"
cmp -s "$TEST_DIR/get-expected" "$TEST_DIR/out" || fail "Get block trailing blank line"
printf '\n' >"$TEST_DIR/get-expected"
"$FRONTMATTER" --get empty "$TEST_DIR/get-separators.md" >"$TEST_DIR/out" || fail "Get empty status"
cmp -s "$TEST_DIR/get-expected" "$TEST_DIR/out" || fail "Get empty value"
OUTPUT=$("$FRONTMATTER" --get title "$TEST_DIR/strip-empty.md" "$TEST_DIR/simple.md")
[[ "$OUTPUT" == *'simple.md'*Plain* && "$OUTPUT" != *'strip-empty.md'* ]] || fail "Get missing field marker"
STATUS=0
"$FRONTMATTER" --get title --summary "$FIXTURES/valid.md" >"$TEST_DIR/out" 2>"$TEST_DIR/err" || STATUS=$?
[[ $STATUS == 2 && ! -s "$TEST_DIR/out" ]] || fail "Get conflicting options"
pass "Get raw field values"

echo -e "\n${GREEN}All tests passed!${NC}"
