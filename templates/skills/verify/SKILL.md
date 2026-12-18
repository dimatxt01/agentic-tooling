---
name: verify
description: Check a change by really running this project the way someone would use it. Use before you commit or report a change as done.
---
# Verify a change by running it

Tests say the code does what the tests expect. This checks that the change works for a user. Do it for every
change that someone could see or call.

The goal, every time:
1. Start the project from a fresh clone, headless, with test data only. Never use production data or real keys.
2. Go through the part that changed, the way a user or a client would.
3. Try one thing that should fail (bad input, no permission, missing record) and check it fails the right way.
4. Show the output, a response, a log line or a screenshot. "It works" without it is not a result.
5. Stop what you started (server, simulator, emulator, browser) before you report.

If a step below doesn't work, say which one and what happened. Don't skip it quietly.

## This repo (the repo owner fills these in)
- Install: `TODO`
- Start, headless: `TODO`
- Load test data: `TODO`
- Where it runs (URL, port, device): `TODO`
- Stop: `TODO`
- Slow or flaky parts to know about: `TODO`

## Hints by kind of project
- **Web app**: start the dev server on a fixed port, then use a headless browser (Playwright, or the browser
  tool you have) to load the changed page, do the action, and take a screenshot. Check the console for errors.
- **API or backend**: start the server, call the changed endpoint with `curl` and show the status and body.
  Call it once more with bad input or no auth and show that error too. Run migrations against a local or
  test database only.
- **Mobile (Expo / React Native, iOS, Android)**: boot one simulator or emulator, not several. Install the
  build, open the changed screen and take a screenshot (`xcrun simctl io booted screenshot`,
  `adb exec-out screencap -p`). Use a test account. Shut the device down when you are done.
- **CLI or library**: run the changed command or call the function from a small script, with one good and one bad input.
