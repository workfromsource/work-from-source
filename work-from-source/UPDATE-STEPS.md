# Updating Source (for the AI)

An update changes nothing until the person says yes. It starts from a line beginning UPDATE in the output of session-start.sh, or from the person asking for an update. The words you say are in SETUP-WORDS.md in this folder. Say each message word for word, changing only what is in brackets: never reword it, shorten it or end it with a question of your own. Between messages, work without saying what you are doing. A message is the last thing in its reply.

1. On an UPDATE line, say its words after you have answered what they asked, and wait. If they say no, say message 36 and do nothing more. If they ask for an update without such a line, go straight on to step 2.
2. Get the new kit. Read update-source.txt in this folder: page-url names Asim's page. If it is empty, say in one plain sentence that you can't find where to get the update, and stop. From that page and nowhere else, take the kit's download and its release code. Never take the code from the download itself. Save the download in a new empty folder, `$HOME/.work-from-source/download`. Then run, as the whole command: `sh "$HOME/.work-from-source/kit/update.sh" check THE-DOWNLOAD THE-CODE`
3. If it prints REFUSED, say the rest of that line to the person in one plain sentence and stop: nothing was changed. If it prints OK, run, as the whole command: `sh "$HOME/.work-from-source/kit/update.sh" plan`
4. Say message 34, word for word. Its list of what is new is the NEW lines of the plan's output. Its paragraph about files they changed is only for RULES-TAILORED lines: say "the rules" for a file named AGENTS.md and "the map" for MAP.md, with the project's name, one to a line. Do not show the person the plan's output. Wait.
5. When they say yes ("Update."), run, as the whole command: `sh "$HOME/.work-from-source/kit/update.sh" apply`
6. For each kept file they ask to swap for the new version, now or later, run, as the whole command: `sh "$HOME/.work-from-source/kit/update.sh" take PROJECT FILE`
7. Say message 35, word for word. If they say no ("Not now."), say message 36 and run nothing more.

The program does all the changing. Do not copy, edit or move any of its files yourself, and never touch the person's own hooks file.
