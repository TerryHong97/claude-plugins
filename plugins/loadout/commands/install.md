---
description: Install a plugin and place it at a tier (native | resident | guest), disabling user scope unless native.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <github-url | plugin@marketplace> [native|resident|guest]
---

The user invoked the **install** intent. Their words — natural language is fine — are:
$ARGUMENTS

Pull out the plugin's GitHub URL or `id@marketplace`, and the tier if they named one
(`native` | `resident` | `guest`). Ignore conversational filler like "이거 설치해줘". Then run:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" install <url-or-id> [tier] --json

Follow the exit-2 protocol in `references/errors.md`: on `TIER_REQUIRED` ask which tier and
re-run; on `CHOICE_REQUIRED` ask which plugin from the list and re-run as
`<plugin>@<marketplace> <tier>`. Relay the result in the user's language.
