
# Installation Profiles

Installation profiles define reusable desktop preferences
independently of machine-specific hardware.

## Requirements

- Bash
- jq

## Built-in Profiles

| Profile | Description |
|---------|-------------|
| `default` | Recommended portable desktop configuration |
| `nikichhh` | Repository author's personal preferences |

## Loading Profiles

Load the default profile:

```bash
bash installer/profile.sh default
```

Load the personal profile:

```bash
bash installer/profile.sh nikichhh
```

Load a custom profile:

```bash
bash installer/profile.sh /path/to/profile.json
```

## Profile Inheritance

Every profile must specify its `profileVersion` and `name`.

All profiles inherit the shared settings from
`profiles/default.json`.

Custom profiles only need to specify the fields they want
to override. Nested objects are merged recursively, while
arrays are replaced.

## Creating a Custom Profile

```json
{
  "profileVersion": 1,
  "name": "my-desktop",
  "description": "My preferred desktop configuration",

  "applications": {
    "browser": "brave",
    "terminal": "kitty"
  },

  "features": {
    "gaming": true,
    "development": true
  }
}
```

Save the file and load it using its path.

## Exporting Profiles

```bash
bash installer/profile.sh --export-profile nikichhh my-profile.json
```

Exported profiles contain all resolved preferences,
including inherited defaults.

Existing destination files will not be overwritten.

## Validation

Profiles are validated before being loaded or exported.

Validation checks:

- JSON structure
- Supported profile version
- Recognized configuration fields
- Application selection format
- Keyboard configuration
- Appearance settings
- Feature, plugin and scratchpad settings

Package availability and hardware compatibility will be
validated by future installer modules.

## Privacy and Portability

Profiles should not contain passwords, tokens, private
information or machine-specific hardware identifiers.

## Testing

Run the automated profile test suite:

```bash
bash tests/test-profile.sh
```

## Development Status

The profile system currently supports loading, inheritance,
validation and export.

Integration with the main installation script is planned
for a future development phase.
