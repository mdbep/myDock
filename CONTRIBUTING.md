# Contributing to myDock

Thanks for wanting to improve myDock. This page explains how to report a bug, propose an idea and
send a change.

## Reporting a bug

Open an issue in [Issues](https://github.com/mdbep/myDock/issues) with:

- **macOS version** (`sw_vers -productVersion`) and Mac model.
- **What you did, what you expected and what happened.** The steps to reproduce it, one per line.
- **A screenshot or recording** if it is a visual bug.
- **The log**, if you can: quit myDock and open it with logging on, reproduce the bug and attach
  the file.

  ```bash
  MYDOCK_LOG=/tmp/mydock.log /Applications/myDock.app/Contents/MacOS/myDock
  ```

> [!IMPORTANT]
> For glass background bugs (the background does not update, or keeps an old image), describe what
> you see on screen or record it with another device. Screenshots recomposite the glass and look
> fine even when the screen does not.

Before opening an issue, check [Troubleshooting](docs/troubleshooting.md): it may already be
solved.

## Proposing an idea

Open an issue saying what you are missing and what you would use it for. If it is a new widget,
say where the data would come from: myDock only uses services that need no key and no account.

## Sending a change

1. Fork the repository and create a branch from `main`.
2. Read [Development](docs/development.md): code layout, building and testing.
3. Build and try the change without touching your own Dock:

   ```bash
   ./build.sh
   ```

   ```bash
   build/myDock.app/Contents/MacOS/myDock --snapshot /tmp/test.png --lift 110
   ```

4. Open a pull request that explains what changes and why. If something visible changes, attach a
   before and after screenshot.

### Criteria

- **No external dependencies.** The package has none and should stay that way.
- **No keys, no accounts.** Data comes from free public services.
- **Nothing leaves the Mac without a reason.** A widget only asks the network for what it needs to
  draw itself, and only while it is visible. If your change adds a connection, list it in
  [docs/permissions-and-privacy.md](docs/permissions-and-privacy.md#what-goes-over-the-network).
- **Private macOS interfaces need a fallback.** If you use an undocumented function, check for it
  at launch and leave reasonable behavior for when it is missing. List it in the table in
  [Development](docs/development.md#private-macos-interfaces).
- **Match the existing code.** The interface strings and the code comments are in Spanish today.
- **Document what you change.** If you add a widget or a setting, update
  [docs/widgets.md](docs/widgets.md) or [docs/usage.md](docs/usage.md).
