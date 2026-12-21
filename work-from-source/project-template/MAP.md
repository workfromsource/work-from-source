# Map of this project

| File | What it is |
|---|---|
| AGENTS.md | The rules any AI follows here |
| CLAUDE.md | One line that points one app at AGENTS.md. Part of that app's connection |
| MAP.md | This list |
| NOTE-FOR-NEXT-TIME.md | Where things stand, for the next chat |
| guards/before-action.sh | Runs every checking guard before the AI acts |
| guards/after-turn.sh | Runs the saving guard when the AI finishes a turn |
| guards/on-message.sh | Reads your message when you send it, and unlocks the guards for one turn if you asked for a guard change |
| guards/checks/guards-lock.sh | The lock: no guard changes unless your own message asked |
| guards/checks/keep-out.sh | The guard for what you said never to open or change |
| guards/checks/secrets.sh | The guard that keeps the AI out of files with passwords and keys |
| guards/checks/delete-for-good.sh | The guard that stops what can't be undone |
| guards/secret-names.sh, guards/guard-words.sh | Lists those guards read |
| guards/keep-out.txt | The list of what you said never to open or change. It appears the first time you say so |
| guards/add-keep-out.sh | Adds one file or folder to that list |
| guards/lift-keep-out.sh | Takes one off that list for one request, or for good, when your own message asks |
| guards/restore-keep-out.sh | Puts back what was lifted for one request, when the turn ends |
| .ignore | What a search across the project skips: everything you said never to open. Kept by the guards. It appears with the first such thing |
| guards/checks/stop-forbidden.sh | A guard: stops one forbidden thing, so you can see a guard work |
| guards/turn-end/save-at-turn-end.sh | The guard that saves your work |
| .source-held/ | Only there if an app would not let your work be saved the usual way: the versions saved in that stretch are kept here |
| .claude/, .codex/ | What connects this project to the Claude app and the ChatGPT app |
| check.sh | Checks that setup worked |
| session-start.sh | What the AI runs at the start of every session: it tells the AI whether your guards are running in the app you opened |
| guard-test-forbidden.txt | A harmless file the guard protects, so you can see a guard work |
| SETUP-LOG.md | What happened when this project was set up. It appears during setup |
