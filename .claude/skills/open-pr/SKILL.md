---
name: open-pr
description: Open a GitHub pull request for Kreen, with a Conventional Commits title and a short video when the UI changed significantly. Use whenever the user asks to open a PR in this project. Without a significant UI change, the PR is opened without a video.
---

# Open PR

Opens a PR against `main`. Nothing goes straight to `main`. The body is a short summary. **A video is only needed for a significant UI change.**

## 1. Get the branch ready

- `git fetch origin -q`, then look at `git status`, `git log --oneline origin/main..HEAD` and `git diff origin/main`.
- On `main`, create a branch first: `<type>/<short-description>`, for example `feat/browse-phone-storage`.
- `./build.sh` must finish without warnings.
- Commits follow [Conventional Commits](https://www.conventionalcommits.org), in English, with no attribution lines. Use a single commit unless the user asks to split.
- With a significant UI change, the README GIF goes in the same PR: add the feature to the tour, run `./scripts/make_demo.sh` and check every frame. If the user asked to hold the GIF while changes are still coming, ask again before opening the PR; never open it with an outdated GIF without saying so.

## 2. Record the video

**Only record a video for a significant UI change**, such as a new screen, tab or flow, or a clear redesign. Skip this step, step 5 and the `## Demo` section for everything else: small tweaks (a label, spacing, an icon, a format), fixes with little to see, refactors, docs, adb commands and build changes.

Only record the demo build: its phone and files are invented. The repository is public, so never use a screenshot or recording of the real app, which shows the user's own files.

1. Each feature has a scene: a function like `browseScene` in `Sources/Kreen/Demo`, picked by name in `Demo.run`. Add one for the new feature if there is none, with invented data, and captions in English. Keep it under 30 seconds or so.
2. `./scripts/make_demo.sh <scene>` writes `build/<scene>.mp4`. The window takes focus while it records.
3. Look at the video frame by frame before using it, for example with `ffmpeg -i build/<scene>.mp4 -vf "fps=1,scale=250:-1,tile=5x6" -frames:v 1 <scratchpad>/frames.png`. Check that the cursor lands on what it clicks; if not, adjust the targets and record again. It must stay under 10 MB.

## 3. Write the title and body, and show them

- **Title:** Conventional Commits, `<type>(<optional scope>): <short description in the imperative>`, in English.
- **Body:** in English. One sentence on what the PR does, then `## Demo` (only with a video), `## What's new`, `## Other changes` and `## Notes`, leaving out the empty ones. Describe what changes for the user, not file by file.
- No "Testing" or "Test plan" section. Never claim something was tested if it was not; say what was not tested in one line under Notes.
- No attribution lines and no session links.

Show the user the title, the body and the video, and wait for a yes before committing, pushing or opening anything.

## 4. Open the PR

```bash
git push -u origin <branch>
gh pr create --base main --head <branch> --assignee @me --title "..." --body-file <file in the scratchpad>
```

Every PR is assigned to the user (`@me` is the account `gh` is signed in to).

## 5. Attach the video

GitHub has no API for attachments, so this goes through the web editor, with the claude-in-chrome tools (load them with ToolSearch). The user has to be signed in to GitHub in Chrome; if not, ask them to sign in.

1. Open the PR in a new tab.
2. Edit the description: the "..." menu of the first comment, then "Edit".
3. Use `find` to get the file input of that editor, not the one of "Add a comment", and call `file_upload` with the absolute path of `build/<scene>.mp4`. Do not click the attach button: it opens a dialog you cannot see. The inputs are hidden and look alike: the editor's is `fc-issue-<number>-body`, so give it a unique `aria-label` with `javascript_tool` first and `find` that.
4. Wait until a `https://github.com/user-attachments/assets/...` link shows up in the text.
5. Move the link to its own line under `## Demo`, which makes GitHub show a player, keep the rest of the body as approved, and save with "Update comment".
6. Reload and check that the player is there.

Never commit the video, or host it anywhere else. If the upload fails, say so and give the user the file to drag in.

## 6. Report

Give the PR link, say whether the video is in it, and mention what was not tested. Do not merge.
