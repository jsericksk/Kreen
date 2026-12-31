# Kreen

macOS app (SwiftUI, Swift Package Manager) to take screenshots, record, mirror and send files to an Android phone over USB or Wi-Fi. See `README.md` for features and requirements.

## Commands

```bash
./build.sh && open build/Kreen.app
```

There is no Xcode project and there are no automated tests: `build.sh` must finish without warnings, and changes are checked by using the app.

## Demo GIF

`Resources/demo.gif` is shown in the README. When a change is visible in something the demo shows, run `./scripts/make_demo.sh`, check the new GIF frame by frame and commit it with that change. Skip it for small tweaks: each version adds to the repository history.

`./scripts/make_demo.sh browse` records only the Browse tab, as a video in `build/browse.mp4`, and leaves the GIF alone.

The script replaces the same file. Its code lives in `Sources/Kreen/Demo` and behind `#if DEMO`; the cursor targets in `Demo.swift` are window coordinates, so adjust them when the layout changes.

## Commits

Use [Conventional Commits](https://www.conventionalcommits.org), written in English:

```
<type>(<optional scope>): <short description in the imperative>
```

- Types: `feat`, `fix`, `refactor`, `style`, `docs`, `build`, `chore`, `test`, `perf`
- Examples: `feat(files): add selection mode`, `fix(wifi): keep labels inside the dialog`
- One logical change per commit
- Never commit to `main`: work on a branch and open a pull request with the `open-pr` skill

## Architecture

Keep it simple. Do not add layers, protocols, dependencies or patterns until there is a real need for them.

```
Sources/Kreen/
  App/         Entry point and app lifecycle
  Models/      Plain data types and the translation helper
  Services/    adb, scrcpy, recording and network discovery
  ViewModels/  AppModel: the app's state and actions
  Views/       SwiftUI screens; reusable pieces in Views/Components
  Demo/        Scripted tour recorded for the README, only in demo builds
```

- Views talk to `AppModel`, `AppModel` talks to the services, and models know about neither.
- Keep view-only state (selection, hover, tab) inside the view.
- One main type per file; split a file when it gets hard to read.

## Code conventions

- Code, comments and documentation are written in English.
- Comments explain why, not what.
- Every text shown to the user goes through `tr(english, portuguese, spanish)`.
- The theme is dark, black and red: use the colors in `Theme` and the existing styles instead of new ones.
- Deleting a user's file moves it to the Trash, never removes it permanently.
