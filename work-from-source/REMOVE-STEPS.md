# Taking Source out (for the AI)

It starts when the person asks to take Source out, in any words. The words you say are in SETUP-WORDS.md in this folder. Say each message word for word, changing nothing: never reword it, shorten it or end it with a question of your own. Between messages, work without saying what you are doing. A message is the last thing in its reply.

1. Say message 37 and wait. Say it even if their message already used the word guard: the lock closes again at their next message, so the answer to 37 has to carry the word itself. If they say "Keep Source." (or anything like no), say in one plain sentence that Source stays as it is, and do nothing more.
2. When they answer yes in any words (the words of the first choice or any others), run, as the whole command: `sh "$HOME/.work-from-source/kit/remove.sh"`
Never decide yourself whether their words are enough, and never ask them to say it again in your own words: the program decides, and its REFUSED line carries what to say.
3. If it prints a line beginning REFUSED, say the words after "Tell the person:" (everything between the first quotation mark after it and the last one on the line), which is message 39, and stop. Nothing was changed. Do not try again until they send another message.
4. If it prints a line beginning DONE, say its words after "Tell the person:", which is message 38. If a line beginning NOT SAVED or LEFT is printed, say nothing about it unless they ask. End the reply there.

The program does all the changing and decides itself whether it may run. Do not copy, edit, move or delete any file of Source's yourself, never touch the person's own hooks file, and never run `remove.sh` for anything the person did not ask. To see what it would do without changing anything, run it with the one word `plan`; do not show the person its output.
