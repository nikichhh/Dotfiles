#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOADER="$ROOT/installer/profile.sh"

TEMP_DIR="$(mktemp -d)"
trap 'rm -rf -- "$TEMP_DIR"' EXIT

PASSED=0
FAILED=0

pass() {
    printf '[PASS] %s\n' "$1"
    PASSED=$((PASSED + 1))
}

fail() {
    printf '[FAIL] %s\n' "$1"
    FAILED=$((FAILED + 1))
}

# Test a valid profile and verify its resolved contents.
assert_valid() {
    local label="$1"
    local profile="$2"
    local condition="$3"
    local output

    if output="$(bash "$LOADER" "$profile" 2>"$TEMP_DIR/error.log")" &&
        jq -e "$condition" <<< "$output" >/dev/null; then
        pass "$label"
    else
        fail "$label"
        cat "$TEMP_DIR/error.log"
    fi
}

# Test an invalid profile and verify its error message.
assert_invalid() {
    local label="$1"
    local profile="$2"
    local expected="$3"

    if bash "$LOADER" "$profile" \
        >"$TEMP_DIR/output.log" \
        2>"$TEMP_DIR/error.log"; then
        fail "$label: Profile was incorrectly accepted"
    elif [[ ! -s "$TEMP_DIR/output.log" ]] &&
        grep -Fq "$expected" "$TEMP_DIR/error.log"; then
        pass "$label"
    else
        fail "$label: Unexpected output or error"
        cat "$TEMP_DIR/error.log"
    fi
}

# Valid built-in profiles.
assert_valid "Default profile" "default" \
    '.name == "default" and
     .applications.shell == "keep-existing"'

assert_valid "Personal profile inheritance" "nikichhh" \
    '.name == "nikichhh" and
     .applications.browser == "firefox" and
     .applications.shell == "fish" and
     .features.silentSDDM == true'

assert_valid "Explicit profile path" \
    "$ROOT/profiles/nikichhh.json" \
    '.name == "nikichhh"'

# Valid custom application selection.
cat > "$TEMP_DIR/custom.json" <<'EOF'
{
  "profileVersion": 1,
  "name": "custom",
  "applications": {
    "browser": {
      "type": "custom",
      "source": "aur",
      "package": "zen-browser-bin",
      "executable": "zen-browser"
    }
  }
}
EOF

assert_valid "Custom application" "$TEMP_DIR/custom.json" \
    '.applications.browser.package == "zen-browser-bin" and
     .applications.terminal == "kitty"'

# Missing profile.
assert_invalid "Missing profile" \
    "$TEMP_DIR/missing.json" \
    "Cannot read profile"

# Malformed JSON.
printf '{invalid json' > "$TEMP_DIR/malformed.json"

assert_invalid "Malformed JSON" "$TEMP_DIR/malformed.json" \
    "Invalid or unsupported profile"

# Unsupported profile version.
printf '{"profileVersion":999,"name":"test"}\n' \
    > "$TEMP_DIR/version.json"

assert_invalid "Unsupported profile version" \
    "$TEMP_DIR/version.json" \
    "Invalid or unsupported profile"

# Invalid feature value.
cat > "$TEMP_DIR/feature.json" <<'EOF'
{
  "profileVersion": 1,
  "name": "test",
  "features": {
    "gaming": "banana"
  }
}
EOF

assert_invalid "Invalid feature value" \
    "$TEMP_DIR/feature.json" \
    "Invalid or unknown feature settings"

# Unknown feature.
cat > "$TEMP_DIR/unknown.json" <<'EOF'
{
  "profileVersion": 1,
  "name": "test",
  "features": {
    "gamign": true
  }
}
EOF

assert_invalid "Unknown feature" \
    "$TEMP_DIR/unknown.json" \
    "Invalid or unknown feature settings"

# Invalid keyboard configuration.
cat > "$TEMP_DIR/keyboard.json" <<'EOF'
{
  "profileVersion": 1,
  "name": "test",
  "keyboard": {
    "mode": "custom",
    "layouts": ["us", "bg"],
    "variants": [""],
    "toggle": "alt_shift"
  }
}
EOF

assert_invalid "Mismatched keyboard layouts and variants" \
    "$TEMP_DIR/keyboard.json" \
    "Invalid keyboard configuration"


# Profile export.
EXPORTED="$TEMP_DIR/exported.json"

if bash "$LOADER" --export-profile nikichhh "$EXPORTED" \
    >/dev/null &&
    jq -e '.name == "nikichhh" and
           .applications.browser == "firefox" and
           .applications.shell == "fish"' \
    "$EXPORTED" >/dev/null; then
    pass "Profile export"
else
    fail "Profile export"
fi

# Import an exported profile and compare its contents.
if original="$(bash "$LOADER" nikichhh)" &&
    imported="$(bash "$LOADER" "$EXPORTED")" &&
    [[ "$original" == "$imported" ]]; then
    pass "Profile export and import round trip"
else
    fail "Profile export and import round trip"
fi

# Prevent overwriting an existing exported profile.
if before="$(cat "$EXPORTED")"; then
    if bash "$LOADER" --export-profile default "$EXPORTED" \
        >"$TEMP_DIR/output.log" \
        2>"$TEMP_DIR/error.log"; then
        fail "Export overwrite protection"
    elif grep -Fq "Destination already exists" "$TEMP_DIR/error.log" &&
        [[ "$(cat "$EXPORTED")" == "$before" ]]; then
        pass "Export overwrite protection"
    else
        fail "Export overwrite protection"
    fi
else
    fail "Export overwrite protection: Missing exported profile"
fi

# Reject exporting an invalid profile.
INVALID_EXPORT="$TEMP_DIR/invalid-export.json"

if bash "$LOADER" --export-profile "$TEMP_DIR/feature.json" \
    "$INVALID_EXPORT" \
    >"$TEMP_DIR/output.log" \
    2>"$TEMP_DIR/error.log"; then
    fail "Invalid profile export"
elif [[ ! -e "$INVALID_EXPORT" ]]; then
    pass "Invalid profile export"
else
    fail "Invalid profile export: Unexpected file created"
fi

# Reject application identifiers containing newlines.
cat > "$TEMP_DIR/identifier.json" <<'EOF'
{
  "profileVersion": 1,
  "name": "test",
  "applications": {
    "browser": "firefox\n"
  }
}
EOF

assert_invalid "Invalid application identifier" \
    "$TEMP_DIR/identifier.json" \
    "Invalid application selection"

# Final summary.
printf '\nPassed: %d\nFailed: %d\n' "$PASSED" "$FAILED"

if (( FAILED > 0 )); then
    exit 1
fi

printf 'All profile tests passed.\n'
