
#!/usr/bin/env bash

# Perform basic validation of a profile file.
validate_profile_file() {
    local file="$1"

    if [[ ! -f "$file" || ! -r "$file" ]]; then
        printf 'Error: Cannot read profile: %s\n' "$file" >&2
        return 1
    fi

    if ! jq -e -s '
        length == 1 and
        (.[0] | if type == "object" then
            .profileVersion == 1 and
            (.name | type == "string" and length > 0)
        else false end)
    ' "$file" > /dev/null; then
        printf 'Error: Invalid or unsupported profile: %s\n' "$file" >&2
        return 1
    fi
}

# Load a profile and merge it with the project defaults.
load_profile() {
    local selection="${1:-default}"
    local profile_dir
    local default_profile
    local selected_profile

    if ! command -v jq >/dev/null 2>&1; then
        printf 'Error: jq is required to load profiles.\n' >&2
        return 1
    fi

    profile_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../profiles" && pwd)" || return 1
    default_profile="$profile_dir/default.json"

    case "$selection" in
        default|nikichhh)
            selected_profile="$profile_dir/$selection.json"
            ;;
        /*)
            selected_profile="$selection"
            ;;
        *)
            selected_profile="$PWD/$selection"
            ;;
    esac

    validate_profile_file "$default_profile" || return 1
    validate_profile_file "$selected_profile" || return 1

    local merged_profile

    merged_profile="$(jq -s '.[0] * .[1]' \
        "$default_profile" "$selected_profile")" || return 1

    if ! jq -e -f "$profile_dir/../installer/profile-validation.jq" \
        <<< "$merged_profile" > /dev/null; then
        printf 'Error: Profile validation failed.\n' >&2
        return 1
    fi

    printf '%s\n' "$merged_profile"
}


# Export a fully resolved profile to a JSON file.
export_profile() {
    local selection="$1"
    local destination="$2"
    local resolved_profile

    if [[ -e "$destination" || -L "$destination" ]]; then
        printf 'Error: Destination already exists: %s\n' \
            "$destination" >&2
        return 1
    fi

    resolved_profile="$(load_profile "$selection")" || return 1

    if ! (
        umask 077
        set -o noclobber
        printf '%s\n' "$resolved_profile" > "$destination"
    ); then
        printf 'Error: Could not export profile to: %s\n' \
            "$destination" >&2
        return 1
    fi

    printf 'Profile exported successfully: %s\n' "$destination"
}


# Allow standalone execution for testing.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    if [[ "${1:-}" == "--export-profile" ]]; then
        if [[ "$#" -ne 3 ]]; then
            printf 'Usage: %s --export-profile <profile> <destination>\n' \
                "$0" >&2
            exit 1
        fi

        export_profile "$2" "$3"
    else
        if [[ "$#" -gt 1 ]]; then
            printf 'Error: Too many arguments.\n' >&2
            exit 1
        fi

        load_profile "${1:-default}"
    fi
fi
