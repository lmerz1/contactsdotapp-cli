# contactsdotapp-cli

A CLI for accessing macOS' `Contacts.app` data, read-only.  
This also enables use by agents to figure out email or phone numbers of
relevant people, if you're so inclined.

An interactive TUI mode is work-in-progress.

Currently implemented:

- Browse contacts from the terminal
- Inspect a contact by identifier
- Search contacts
- Export contacts as `json`, `csv`, or `vcard`
- ~~Launch a basic terminal UI~~ technically functional, but not yet usable
  _nicely_
- Read-only without any editing capabilities, i.e. non-destructive access
  by design!

## Compile

Debug build:

```bash
swift build
# artifact will be located at ./.build/debug/contacts
```

Production build:

```bash
swift build -c release
# artifact will be located at ./.build/release/contacts
```

The `debug` and `release` directories under `.build` are symlinks for your
architecture target, e.g. `./.build/arm64-apple-macosx/release/`.


## Run

```bash
contacts list
contacts list --show-id
contacts list --show-all
contacts list --format json
contacts list --sort-by last-name
contacts show <id>
contacts search "Firstname"
contacts search "Lastname" --show-id --show-all --sort-by last-name
contacts export --format json --output contacts.json
# contacts tui  # Not quite yet!
```

## Notes

- macOS-only (duh)
- Might require Contacts permission (?)
- Default `list` output hides macOS' internal contact identifiers;
  use `--show-id` or `--format json` when (if) you need them
- `--show-all` expands to display all email addresses and phone numbers
  in `list` and `search`
- `list` and `search` support
  `--sort-by display-name|given-name|family-name|organization|email`
- I'm not great at naming things so I've stuck to the obvious for the repo name

