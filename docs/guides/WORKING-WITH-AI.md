# Working with AI tools on Kanto Life

This guide is for everyone. Your own task file (`docs/tasks/<your name>.md`) tells you **what** to build. This guide tells you **how** to work with your AI tool, build, test and open a pull request.

## 1. Which tool for which job

| Tool | Sees the repo and runs commands? | Best for | Used by |
|---|---|---|---|
| **Codex** | yes | C++: data structures, rules, tests, fixing compiler errors | Yesha, Alyanna, (Kevin if he gets it) |
| **Antigravity** | yes | Godot and GDScript: screens, wiring, running the game, screenshots | Alyanna, Ralph |
| **Claude Code** | yes | anything in the repo; used by Ralph for UI and review | Ralph |
| **Gemini (web), ChatGPT (free)** | **no**, it only knows what you paste | one small file at a time, explanations, writing documents | Kevin |

Rule of thumb: tools that **see the repo** can build and run the tests themselves. Chat AIs cannot, so **you** build and test what they write.

## 2. One-time setup

1. Install the tools: [SETUP-WINDOWS.md](../SETUP-WINDOWS.md) or [SETUP-MACOS.md](../SETUP-MACOS.md).
2. Clone with the submodule: `git clone --recurse-submodules https://github.com/ralphchr/Kanto-Life.git`
3. Tell your terminal where Godot is (do this each time you open a terminal, or save it in your profile):
   - Windows (PowerShell): `$env:GODOT = "C:\path\to\Godot_v4.6.2-stable_win64_console.exe"`
   - macOS: `export GODOT="/Applications/Godot.app/Contents/MacOS/Godot"`
4. Check the build: `scons tests -j8`, then run the tests (see "Commands").

## 3. Commands

| What | Windows (PowerShell) | macOS |
|---|---|---|
| Build the test program | `scons tests -j8` | `scons tests -j8` |
| Run the tests | `.\bin\tests.exe` | `./bin/tests` |
| Build the game library | `scons -j8` (close Godot first: it locks the file) | `scons -j8` |
| Import after pulling new files (once) | `& $env:GODOT --headless --path game --import` | `"$GODOT" --headless --path game --import` |
| **Godot check**: scripts have no errors | `& $env:GODOT --headless --path game --quit-after 60` | `"$GODOT" --headless --path game --quit-after 60` |
| Look at a screen (screenshot) | see below | see below |

**The tests are good** when the last line says `Summary: N passed, 0 failed`.
**The Godot check is good** when the output has no line with `SCRIPT ERROR` or `Parse Error`. (The messages about leaked resources at exit are normal.)
If `--import` crashes the first time, run it again.

**Screenshots** (needs a real window, so no `--headless`). One command takes a picture of any scene, and the picture shows up in the `shots/` folder:

```powershell
& $env:GODOT --path game --resolution 1280x720 --script res://scripts/tools/screenshot.gd -- res://scenes/patintero/patintero_view.tscn shots/patintero.png 30 demo
```

(macOS: replace `& $env:GODOT` with `"$GODOT"`.) The last word `demo` makes the activity screens fill themselves with sample data. Open the PNG to look at it,
or give it to your AI tool and ask what is wrong. Replace the scene path to see other screens.

**Play the game:** open `game/project.godot` in Godot and press F5. Build the library first (`scons -j8`) if you changed C++.

## 4. Adding your tests

All tests are in `tests/tests.cpp`. A test is a function that uses `CHECK(condition, "what it checks")`. To add yours:

1. Write the test function in `tests/tests.cpp` (copy the style of `test_stack`).
2. Add one line to `main()` to call it.
3. Header-only data structures need nothing else (add the `#include` at the top).
4. If you added a new `.cpp` file in `src/rules/` (for example `patintero_rules.cpp`), add its path to `test_sources` in `SConstruct` (one line). The game library picks up `src/rules/*.cpp` and `src/bind/*.cpp` by itself.

If two people add a line in the same place, git shows a conflict. Keep **both** lines.

## 5. The daily loop (git, step by step)

```text
git checkout main
git pull origin main                      (get everyone's latest work)
git checkout -b yesha/hash-table          (a new branch named yourname/topic)
... work with your AI tool ...
scons tests -j8   and run the tests       (must be green)
git status                                (only YOUR files should be listed)
git add src/adt/hash_table.h tests/tests.cpp
git commit -m "Add the Hash Table with tests"
git push -u origin yesha/hash-table
```

Then open a **pull request** on GitHub (a green "Compare & pull request" button appears) and paste the checklist from section 9. Ralph reviews and merges.
Commit messages are written by **you**. No "Co-Authored-By" or "generated with" lines from any AI tool. If a tool adds them, delete them before committing.

## 6. Codex (Yesha, Alyanna, and Kevin if he gets it)

- Start Codex in the repo folder. It reads `AGENTS.md` automatically, so it already knows our rules. If it seems not to, say: "Read AGENTS.md first."
- Give it **one task at a time**, using the "kickoff prompt" in your task file.
- Good habit: "write the tests first, then the code, then run `scons tests -j8` and the test program until all PASS."
- It runs commands on your computer. Keep its approval setting on, so it asks before it does anything surprising. Say **no** if it wants to edit files that are not yours (see "Who owns which files" in `docs/TEAM.md`).
- After it finishes: run `git status` and `git diff`. Only your files should be changed. Read the code. If you cannot explain a line, ask it to explain or simplify it.
- Codex cannot see the screen. For Godot work use the Godot check and a screenshot (section 3), then look at the picture yourself.

## 7. Antigravity (Alyanna, Ralph)

- Open the repo folder in Antigravity. Tell it: "Read AGENTS.md, docs/TEAM.md and my task file first."
- Use it for the Godot side: controllers, wiring screens to C++ sessions, running the game, taking screenshots and checking the result.
- Ask it to **run the Godot check and take a screenshot** before it says it is done, and to show you the picture.
- Do not let two tools edit the same files at once. Finish in one tool, commit, then switch.
- If you hit a usage limit, switch the job: C++ goes to Codex, Godot goes to Antigravity.

## 8. Chat AIs: Gemini web, ChatGPT free (Kevin)

These tools cannot see our repo and often forget long chats, so we work in **small, complete pieces**.

**Every time:**
1. New chat per task (or per file).
2. Paste the **context pack** from your task file. Usually: the short rules below, `src/adt/stack.h` as the style example, the interface from `docs/TEAM.md`, and the task text.
3. Ask for **the complete file**, then a short explanation. Do not accept "...rest of the code stays the same".
4. Copy the file into the repo at the path in your task, build, and run the tests.
5. If there is an error, paste the **whole error text** into the same chat and ask for the complete fixed file.
6. If the answer is cut off, say "continue from the last line", or ask for the second half in a new chat with the first half pasted.

**The short rules to paste at the top of any chat** (so the AI does not break our rules):

```text
Rules for this C++17 school project: no standard library containers (no std::vector, std::list, std::deque, std::map, std::queue, std::stack, std::priority_queue, std::unordered_map, std::set).
Use raw arrays with new[] and delete[], or nodes with new and delete. std::string and <cassert> are allowed. Header-only class templates in namespace kanto, include guard like KANTO_ADT_DEQUE_H,
rule of three (destructor, copy constructor, copy assignment), assert() for preconditions, a one-line comment with the time complexity above each public method.
Code must compile on MSVC and Apple clang with no warnings. Write simple, readable code: students must explain every line.
```

**Always check the AI's code** (checklist is at the end of `docs/tasks/kevin.md`). Never paste passwords, keys or private data into a chat.

## 9. Pull request checklist (copy into the description)

```text
## What this does
(one or two sentences)

## Checklist
- [ ] scons tests -j8 builds and the tests print no FAIL (OS: ______)
- [ ] no standard containers and no Godot headers in src/adt/ or src/rules/
- [ ] tests added for everything new
- [ ] every public method of a data structure has a one-line complexity comment
- [ ] if I touched the game: scons -j8 builds, the Godot check is clean, and I looked at a screenshot
- [ ] only my own files changed (git status)
- [ ] my commit messages have no AI attribution lines
- [ ] I can explain every line in the presentation
```

## 10. When something goes wrong

| Problem | What to do |
|---|---|
| `scons` is not found, or the compiler is not found | Re-read your setup guide. On Windows, open the "x64 Native Tools Command Prompt for VS 2022" and try again. |
| Tests fail after you pulled | Someone else's change broke something, or yours did. Run the tests on `main` (`git stash`, `git checkout main`) to see which. Tell Ralph. |
| Merge conflict | Open the file, keep **both** sides when both added something (for example two lines in `main()`), delete the `<<<<`, `====`, `>>>>` marks, build, test, commit. Ask for help if it is not an "add a line" conflict. |
| Godot says it cannot open the dynamic library | You have not built yet (`scons -j8`), or Godot is open and locking the file. Close Godot and build. |
| Your AI tool wants to change someone else's file | Say no. Write down the change you need and message the owner (`docs/TEAM.md`). |
| You are blocked on someone's structure | Code against the **frozen interface** in `docs/TEAM.md`. Ask the owner when it will be merged. |
