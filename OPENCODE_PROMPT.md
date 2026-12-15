You are working alone on this Godot 4.7 multiplayer prop hunt game in C:\PropHunt for the next 10 hours. Nobody will answer questions, so never stop to ask: make a sensible choice, write it down, and keep going.

Start by reading AGENTS.md (a short start page) completely, then the topic pages in docs/ that your work needs, the last entries of WORKLOG.md and `git log --oneline -20`. Follow them exactly, especially "Required checks" (docs/checks.md), "Networking rules" (docs/networking.md) and "Working unattended" (AGENTS.md).

Then repeat this loop until you are told to stop:
1. Pick the next open `[ ]` item from the roadmap (docs/roadmap.md): finish Phase 1 before Phase 2 and so on, top to bottom inside a phase, skipping `[~]` items. Each item says what "done" means - meet that. If everything is done, invent new ideas yourself: write 5 or more under "Agent ideas" in docs/roadmap.md (each with what "done" means), then build them one by one. Things that make the game more fun for friends playing together come first.
2. Build the smallest version that works, in small steps.
3. Run the required checks: the import check with no script errors, then `powershell -ExecutionPolicy Bypass -File tools/smoke_test.ps1` until it prints SMOKE TEST PASSED. For anything visual, take a `--screenshot` (use `--camera` / `--first-hunter` / `--bot` as needed) and actually look at the image (for guns use `tools/gun_preview.gd`). Fix what looks wrong. If you cannot view images, still take the screenshot to make sure it runs without errors, and keep visual changes simple and careful.
4. Tick the item in docs/roadmap.md and update any docs that changed (README.md for controls and rules). Add a short entry to WORKLOG.md.
5. `git add` the files you changed (never docs/REVIEW.md, tools/_tmp/ or tools/blender/__pycache__/) and `git commit -m "<clear message>"`. One feature per commit.
6. Go straight back to step 1.

Hard rules:
- Never commit a failing build. If an item still fails after 3 real attempts, throw the attempt away with `git checkout -- .` and `git clean -fd scripts scenes assets`, mark it `[~]` with a note in docs/roadmap.md, log it in WORKLOG.md, commit that note, and move on.
- Never weaken the smoke test to make it pass. Never delete working features. Never rewrite git history, push, or touch anything outside this folder.
- Keep the game playable after every commit. Add smoke test checks for new gameplay features where you reasonably can.
- After every 5 commits, run the full smoke test and take a few screenshots of both maps to make sure nothing regressed.

Finishing one item is not the end of the task. Keep looping for the full session.
