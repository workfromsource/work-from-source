#!/bin/sh
# Connects the guards to the ChatGPT app, once for every project in Source.
# The guards come in a plugin of Source's own, in the kit copy
# (~/.work-from-source/kit/chatgpt-plugin). This program registers that plugin by
# adding two entries to the app's settings file (~/.codex/config.toml): one that
# names the folder the plugin is in, one that turns the plugin on. Entries already
# there are not added again; nothing else in the file is read for any other purpose
# or changed. The person's own hooks file (~/.codex/hooks.json) is never written,
# read or moved. The app asks the person to approve the plugin's hooks once, on its
# Hooks page, where they show under "From Plugins".
# It prints facts only.
plugin="$HOME/.work-from-source/kit/chatgpt-plugin"
dir="$HOME/.codex"
file="$dir/config.toml"
[ -f "$plugin/.agents/plugins/marketplace.json" ] || { echo "The ChatGPT plugin is not in the kit copy ($plugin). Nothing was changed."; exit 1; }
mkdir -p "$dir" && touch "$file" || { echo "Could not write the app's settings file. Nothing was changed."; exit 1; }
added=0
if ! grep -q '^\[marketplaces\.work-from-source\][[:space:]]*$' "$file"; then
  # A last line with no line end gets one, so the new entry starts on a line of its own.
  [ -s "$file" ] && [ -n "$(tail -c 1 "$file")" ] && echo >> "$file"
  {
    echo
    echo '[marketplaces.work-from-source]'
    echo 'source_type = "local"'
    echo "source = \"$plugin\""
  } >> "$file" || { echo "Could not write the app's settings file."; exit 1; }
  added=1
fi
if ! grep -q '^\[plugins\."source@work-from-source"\][[:space:]]*$' "$file"; then
  [ -s "$file" ] && [ -n "$(tail -c 1 "$file")" ] && echo >> "$file"
  {
    echo
    echo '[plugins."source@work-from-source"]'
    echo 'enabled = true'
  } >> "$file" || { echo "Could not write the app's settings file."; exit 1; }
  added=1
fi
if [ "$added" = 1 ]; then
  echo "The ChatGPT app's settings file now registers Source's plugin."
else
  echo "Source's plugin is already registered in the ChatGPT app's settings file. Nothing was changed."
fi
echo "The app sees the plugin only after it is quit and opened again. It then asks for the plugin's hooks to be approved once, on its Hooks page, under \"From Plugins\"."
