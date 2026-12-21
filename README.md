<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/banner-dark.svg">
  <img src=".github/readme/banner.svg" alt="Work from Source. Your AI is a forgetful genius." width="100%">
</picture>

Work from Source gives it **your rules**, your preferences, and one true copy of every project.

**Turning a forgetful genius into a company of AI-agents that makes you feel as though they've worked for you for years.** You can plug into or unplug from any AI-agent provider whenever you want, without losing any of your work.

<a href="https://workfromsource.com/"><img src=".github/readme/button-get.svg" alt="Get it on your computer" height="58"></a>

## What you need

- A Mac
- A paid subscription to an AI-agent provider
- A free GitHub account (setup helps you make one)
- About 20 minutes
- No commands to type

## How it works

Say you write a neighborhood newsletter. On Monday you tell your AI you like short headlines. On Tuesday, in a new session, it has forgotten. With Work from Source, Tuesday's session already knows. Here's how.

### They work your way

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/cole-write-dark.svg">
  <img src=".github/readme/cole-write.svg" alt="C.O.L.E writing on a clipboard" width="100%">
</picture>

You tell your AI how you like to work, one time:

> **You:** Keep your answers short.
>
> **Your AI:** Done. I wrote it down as: "Keep answers short." That is now one of your rules. I'll follow it in every session, in every project, and in any other AI app you set up. You can change it or take it out any time. Just tell me.

The rule goes into a note in your project, a plain file you can open and read. Every session reads that note before it answers you. The rules in your first project are copied into every new one. A rule you give in a later project stays in that project.

### They know your work

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/cole-fetch-dark.svg">
  <img src=".github/readme/cole-fetch.svg" alt="C.O.L.E pulling a folder out of a drawer" width="100%">
</picture>

Every project lives in one folder on your computer, with its history. The project's note says what you did last time and what comes next, so a new session starts like this:

> **Your AI:** Welcome back to neighborhood-newsletter. Last time, we drafted three ideas for your first issue. Next, you pick the one to start with. Want to carry on with that?

Your AI also keeps a record of every change it makes in your projects, so you can see what it did and take it back:

> **You:** What changed?
>
> **You:** Undo that.

### Your work stays yours

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/cole-keep-dark.svg">
  <img src=".github/readme/cole-keep.svg" alt="C.O.L.E holding a locked folder beside a hard drive" width="100%">
</picture>

Your work stays on your computer, in your own folders. It's saved after every reply, and its online copy goes to your own private space on GitHub. Common kinds of key and password files are left out of what's saved, and your AI tells you. An ordinary file with a password typed in it can still be saved.

Your AI also comes with guards. They stop it from:

- Opening or sending common kinds of key and password files, like `.env` and `.pem`. They go by the file's name, so files with passwords in them are safer kept outside your project folder.
- Deleting anything outside your project, or deleting your saved versions
- Opening or changing a file or folder in your project that you've told it never to touch
- Changing the guards, unless your own message uses the word "guard"

The guards are there to stop the worst mistakes. They can't stop everything.

You can take Source out any time. The rules, the guards and the saving stop. Your files, your saved versions and your private copy on GitHub all stay. The GitHub sign-in stays too, until you remove it in your GitHub settings.

### Always ready for what's new

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/cole-unbox-dark.svg">
  <img src=".github/readme/cole-unbox.svg" alt="C.O.L.E lifting something new out of a box" width="100%">
</picture>

Your rules, notes and projects are plain files that any AI app can read. So when a new model or app comes out, you can try it the same day with all your context, and you aren't locked to one company's models.

I've tested this version in the Claude app and the ChatGPT app, on a Mac. Set it up in one, and when you start using the other, your AI sets Source up there too, with everything you already have. The ChatGPT app asks you to approve the guards yourself. You only do this once, and it covers every project. What the guards do can change when Source is updated, and the app won't ask you again each time.

You can try it in any other app, but I haven't tested one. Your AI can still follow your rules there. No guard will stop it if it makes a mistake, and some of your work may not be saved.

## Before you start

These are the first words your AI will say to you:

> Before I set anything up, here are a few things to know. It takes a minute to read.
>
> Source is free. Asim Williams made it and shares it as it is. There's no business behind it and no support line. Anthropic, OpenAI and GitHub didn't make it and don't stand behind it.
>
> Source is the start of your own company of AI-agents. It grows one project at a time.
>
> Here's what I'll do on this Mac:
>
> - Make a folder called Source and keep your projects in it.
> - Add rules I follow, and guards that stop me from doing things I shouldn't.
> - Connect a private space on GitHub, so your work is saved online.
> - Look at Asim's page about once a week, to see if there's a newer version of Source. I send nothing about you or your work, and nothing is updated unless you say yes.
>
> I can make mistakes. Inside your projects I keep a record of every change, so we can undo what I get wrong. The guards are there to stop the worst of them. They can't stop everything.
>
> I work for you. What I do, I do because you asked, and the result is yours. If something goes wrong, Asim Williams isn't responsible for it. Neither are those companies.

Here's what that means on your Mac:

- **New folders.** Your projects go in a folder called Source. Source keeps its own files in hidden ones, mainly `.work-from-source`.
- **Two free tools, if you don't have them.** One is from Apple and keeps track of each change. The other is from GitHub and saves your work there. Your AI tells you before either one is installed.
- **GitHub.** If you've used Google Drive, it's the same idea. It's a place online where your files are stored. Your AI uses it to make your private space and save your work there. GitHub will ask if "GitHub CLI" can have access. That's the tool your AI uses. GitHub gives this access to your whole account, including anything you already keep there.
- **The ChatGPT app's settings.** If you use that app, Source adds itself there so the guards can run. They run on your Mac, outside the app's sandbox, which is why the app warns you about them.
- **What you say to your AI.** It still goes to the company that makes the app, the same as any chat. On your own account, your AI asks during setup whether you want that company to train on it. If you don't, it shows you where the switch is.

## Get it on your computer

[The website](https://workfromsource.com/) walks you through this one step at a time. The same steps are here.

1. [Download Work from Source](https://github.com/workfromsource/work-from-source/releases/latest/download/work-from-source.zip). It lands in your Downloads folder.
2. In Downloads, **double-click the zip**. You'll get a folder called `work-from-source`. If you already see that folder, your browser opened it for you.
3. Open the part for the app on your computer:

<details>
<summary><b>The Claude app</b></summary>
<br>

1. In the Claude app, click **Code**. You won't be writing any code. It's just the part of the app that can work in a folder on your computer.

   <img src=".github/readme/claude-code.png" alt="The Claude app with the Code tab highlighted" width="290">

2. Under the message box, choose **Open a folder** and pick `work-from-source`.

   <img src=".github/readme/claude-open-folder.png" alt="The Open a folder option under the message box in the Claude app" width="294">

3. If the app asks **Trust this workspace?**, click **Trust workspace**.

   <img src=".github/readme/claude-trust.png" alt="The Trust workspace prompt in the Claude app" width="380">

</details>

<details>
<summary><b>The ChatGPT app</b></summary>
<br>

1. In the ChatGPT app, go to **Codex** and open the `work-from-source` folder.

   <img src=".github/readme/chatgpt-codex.png" alt="The ChatGPT app with Codex selected" width="232">

   <br>

   <img src=".github/readme/chatgpt-open-folder.png" alt="The Choose project button in Codex, in the ChatGPT app" width="500">

</details>

4. Send your AI this message:

   ```text
   Please set this up for me.
   Before you set anything up, please check that the kit's
   release code is 350cb0bbf30d9e21, and stop if it isn't.
   ```

   The part about the code lets your AI confirm it has the right version of the kit.

From here, your AI completes the setup and walks you through a test drive.

## What's in the folder

Every file is plain text, so you can read all of it before you run it. To see what happens at setup, start with [START-HERE.md](work-from-source/START-HERE.md). To see how your AI works after that, read the [project rules](work-from-source/project-template/AGENTS.md).

| File or folder | What it is |
|---|---|
| [START-HERE.md](work-from-source/START-HERE.md) | The steps your AI follows to set you up, in order |
| [SETUP-WORDS.md](work-from-source/SETUP-WORDS.md) | What your AI says to you during setup |
| [TEST-DRIVE-WORDS.md](work-from-source/TEST-DRIVE-WORDS.md) | What your AI says to you in the test drive |
| [setup.sh](work-from-source/setup.sh) | The program that makes your Source folder and your projects |
| [get-github-tool.sh](work-from-source/get-github-tool.sh) | Gets GitHub's free tool from GitHub, if you don't have it |
| [connect-chatgpt.sh](work-from-source/connect-chatgpt.sh) | Connects the guards to the ChatGPT app |
| [project-template](work-from-source/project-template) | What every new project starts with |
| [project-template/AGENTS.md](work-from-source/project-template/AGENTS.md) | The rules your AI follows in every project |
| [project-template/NOTE-FOR-NEXT-TIME.md](work-from-source/project-template/NOTE-FOR-NEXT-TIME.md) | Where things stand, and how you like to work |
| [project-template/guards](work-from-source/project-template/guards) | The guards. Each one starts with a comment that says what it stops |
| [kit-code.sh](work-from-source/kit-code.sh) | Works out the release code, so your AI can confirm it has the right version |
| [update.sh](work-from-source/update.sh) and [UPDATE-STEPS.md](work-from-source/UPDATE-STEPS.md) | How a new version goes in, after you say yes |
| [remove.sh](work-from-source/remove.sh) and [REMOVE-STEPS.md](work-from-source/REMOVE-STEPS.md) | How Source comes out, leaving your projects as they are |
| [LICENSE](work-from-source/LICENSE) | The license, Apache 2.0 |

The rest are a few more instructions for your AI, the pieces that connect the apps, and small helper programs. Each program starts with a comment that says what it does.

## Tried it? Tell me how it went.

What worked, what confused you, what you'd change. This is an early version, and your notes shape the next one.

<a href="https://docs.google.com/forms/d/e/1FAIpQLSds0GQ_lUWzrQ5IBDRrsF5LL3oK2EshuuNa3pV4ipHYRe01UA/viewform"><img src=".github/readme/button-feedback.svg" alt="Leave feedback" height="58"></a>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/garden-dark.svg">
  <img src=".github/readme/garden.svg" alt="A row of paper flowers and a butterfly" width="100%">
</picture>

Work from Source, early version, December 2026. Tested with the Claude app and the ChatGPT app on a Mac. It hasn't been built for a PC. You can have your AI agent convert it for a PC, but we haven't tested that.
