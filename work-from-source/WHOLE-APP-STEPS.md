# Changing where Source's rules reach (for the AI)

It starts when the person asks, in any words, for Source's rules to reach every chat in an app, or only the chats in their Source projects, or asks which it is now. The words you say are in SETUP-WORDS.md in this folder. Say each message word for word, changing only what is in brackets: never reword it, shorten it or end it with a question of your own. A message is the last thing in its reply. This is the same choice setup asks once for each app (message 40); setup runs the same program.

1. Which app: the one they name, else the app you are running in. The program's names for them are `claude` (the Claude app) and `chatgpt` (the ChatGPT app).
2. If they want every chat, run as the whole command: `sh "$HOME/.work-from-source/kit/whole-app.sh" on APP`. If they want only their projects, run: `sh "$HOME/.work-from-source/kit/whole-app.sh" off APP`. Their words are enough: do not ask them to say it again. If they ask what each would mean first, say 40 and wait.
3. Say the words after "Tell the person:" on the line the program prints (everything between the first quotation mark after it and the last one on the line). They are message 42 (a line beginning ON), 43 (OFF), 41 (KEPT) or 44 (LEFT). Say nothing about any other line.
4. If they ask which it is now, run `sh "$HOME/.work-from-source/kit/whole-app.sh" status APP` and tell them in one plain sentence. choice=on means every chat in that app follows Source's rules, and choice=off or none means only their Source projects do. file=theirs means the app has a rules file of their own, which Source never changes.

The program does all the writing. Never create, edit, move or delete the app's rules file yourself, and never touch the person's own.
