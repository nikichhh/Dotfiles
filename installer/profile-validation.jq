# Require a condition to be true.
def require($condition; $message):
    if $condition then .
    else error($message)
    end;

# Check whether a value is a nonempty string.
def nonempty_string:
    type == "string" and length > 0;

# Check whether every value in an object is a boolean.
def boolean_object:
    if type == "object" then
        all(.[]; type == "boolean")
    else
        false
    end;


# Check whether an object contains exactly the expected keys.
def exact_keys($expected):
    if type == "object" then
        keys == ($expected | sort)
    else
        false
    end;

# Validate an application or package identifier.
def valid_identifier:
    if type == "string" then
        test("\\A[A-Za-z0-9][A-Za-z0-9._+@-]*\\z")
    else
        false
    end;

# Accept predefined and custom application selections.
def valid_application:
    if type == "string" then
        valid_identifier
    elif type == "object" then
        .type == "custom" and
        (.package | valid_identifier) and
        (
            if .source == "flatpak" then
                exact_keys(["type", "source", "package"])
            elif .source == "native" or .source == "aur" then
                exact_keys(["type", "source", "package", "executable"]) and
                (.executable | valid_identifier)
            else
                false
            end
        )
    else
        false
    end;


# Check the keyboard configuration.
def valid_keyboard:
    if type != "object" then
        false
    elif .mode == "keep-existing" then
        exact_keys(["mode"])
    elif .mode == "custom" then
        exact_keys(["mode", "layouts", "variants", "toggle"]) and
        (.layouts | type == "array") and
        (.variants | type == "array") and
        (.layouts | length > 0) and
        (.layouts | all(.[]; valid_identifier)) and
        (.variants | all(.[]; . == "" or valid_identifier)) and
        ((.layouts | length) == (.variants | length)) and
        (.toggle | valid_identifier)
    else
        false
    end;


# Validate the resolved profile.
require(exact_keys([
    "profileVersion",
    "name",
    "description",
    "applications",
    "keyboard",
    "appearance",
    "features",
    "plugins",
    "scratchpads"
]); "Invalid or unknown profile fields") |

require(.profileVersion == 1;
    "Unsupported profile version") |

require(.description | nonempty_string;
    "Invalid profile description") |

require(.name | nonempty_string;
    "Invalid profile name") |

require(.applications |
    exact_keys(["browser", "terminal", "fileManager", "editor", "shell"]);
    "Invalid or unknown application categories") |

require(.applications | all(.[]; valid_application);
    "Invalid application selection") |

require(.keyboard | valid_keyboard;
    "Invalid keyboard configuration") |

require(.appearance |
    exact_keys([
        "cursorTheme",
        "cursorSize",
        "dynamicTheming"
    ]);
    "Invalid or unknown appearance settings") |

require(.appearance.cursorTheme | nonempty_string;
    "Invalid cursor theme") |

require(.appearance.cursorSize |
    type == "number" and . > 0 and . == floor;
    "Invalid cursor size") |

require(.appearance.dynamicTheming | type == "boolean";
    "dynamicTheming must be a boolean") |

require(.features |
    exact_keys([
        "screenRecording",
        "clipboardHistory",
        "desktopWidgets",
        "silentSDDM",
        "gaming",
        "development"
    ]) and boolean_object;
    "Invalid or unknown feature settings") |

require(.plugins |
    exact_keys([
        "cavaVisualizer",
        "desktopWeather",
        "mediaPlayer",
        "keybindingCheatSheet"
    ]) and boolean_object;
    "Invalid or unknown plugin settings") |

require(.scratchpads |
    exact_keys(["spotify", "discord", "todoist"]) and boolean_object;
    "Invalid or unknown scratchpad settings") |

true
