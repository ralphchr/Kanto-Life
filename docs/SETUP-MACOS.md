# Setup Guide: macOS

For the two MacBook members. Takes about 1 hour, mostly downloads. Do it **before Session 0**.
Works on both Apple Silicon (M1–M4) and Intel Macs.

What you'll install:

| Tool | Why |
|---|---|
| Xcode Command Line Tools | Apple clang (the C++ compiler) and Git |
| Homebrew | installs the rest |
| Python 3 and SCons | the build system for godot-cpp and our C++ |
| Godot 4.6.2 (standard, macOS universal) | the engine |
| VS Code (optional) | editor with C++ autocomplete |

Run all commands below in **Terminal**.

---

## 1. Xcode Command Line Tools (compiler and Git)

```sh
xcode-select --install
```

Click **Install** in the dialog. You don't need the full Xcode app. Check it:

```sh
clang --version
```

## 2. Homebrew

If `brew --version` doesn't work, install Homebrew from <https://brew.sh> (one command on
that page). At the end, run the two `echo ... >> ~/.zprofile` / `eval ...` lines it prints,
then open a new Terminal window.

## 3. Python and SCons

```sh
brew install python scons
```

```sh
scons --version
```

## 4. Git identity

```sh
git config --global user.name "Your Name"
```

```sh
git config --global user.email "you@example.com"
```

## 5. Godot 4.6.2

1. Go to <https://godotengine.org/download/archive/> and open **4.6.2-stable**.
2. Download the **macOS standard** build (`Godot_v4.6.2-stable_macos.universal.zip`). **Not** the .NET build.
3. Unzip it and drag **Godot.app** into **Applications**.
4. On first launch, **right-click Godot.app → Open → Open**, because macOS blocks apps
   downloaded outside the App Store. If it still refuses, run:

```sh
xattr -dr com.apple.quarantine /Applications/Godot.app
```

5. Optional: add a `godot` command so you can run it from Terminal:

```sh
echo 'alias godot="/Applications/Godot.app/Contents/MacOS/Godot"' >> ~/.zshrc && source ~/.zshrc
```

## 6. Verify your tools

All of these should print a version:

```sh
git --version
```

```sh
clang --version
```

```sh
scons --version
```

```sh
/Applications/Godot.app/Contents/MacOS/Godot --version
```

The last one should print `4.6.2.stable...`.

**Stop here until member A has pushed the skeleton in Session 0.**

---

## 7. Clone the repo (with the submodule)

```sh
git clone --recurse-submodules https://github.com/ralphchr/Kanto-Life.git
```

```sh
cd Kanto-Life
```

If you already cloned without `--recurse-submodules`:

```sh
git submodule update --init --recursive
```

## 8. Build

From the repo root (the folder with `SConstruct`):

```sh
scons -j8
```

- The **first build compiles godot-cpp** and takes 5–15 minutes. Later builds take seconds.
- On macOS the build produces a **universal** library (Apple Silicon + Intel) in `game/bin/`,
  so one `.gdextension` entry works for both Macs.

Build and run the tests:

```sh
scons tests -j8
```

```sh
./bin/tests
```

Every line should say PASS.

## 9. Open the game

1. Start Godot, click **Import**, and pick `game/project.godot` in the repo.
2. Press **⌘B** (or the ▶ button) to run. You should see `KantoHello` print in the **Output** panel.
   That's Gate 1 for your machine.

## 10. Daily loop

```sh
git pull && git submodule update --init --recursive && scons -j8
```

Then refocus Godot. If your C++ changes don't show up, restart the editor
(**Project → Reload Current Project**).

---

## Optional: VS Code with C++ autocomplete

1. Install VS Code and the **C/C++** extension (Microsoft), or **clangd**.
2. Generate a compile database once (and again whenever files are added):

```sh
scons compiledb=yes
```

3. C/C++ extension: set **C_Cpp › Default: Compile Commands** to `${workspaceFolder}/compile_commands.json`.
   clangd picks the file up automatically.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `xcrun: error: invalid active developer path` | Run `xcode-select --install` again (macOS updates sometimes remove the tools) |
| `scons: command not found` | `brew install scons`, then open a new Terminal |
| `godot-cpp` folder is empty | `git submodule update --init --recursive` |
| "Godot.app is damaged" or "can't be opened" | `xattr -dr com.apple.quarantine /Applications/Godot.app` |
| Godot says "Can't open dynamic library" | You haven't built yet, or the build failed. Run `scons -j8` and read the first error |
| Errors mentioning `arm64` vs `x86_64` | Tell member A. The `SConstruct` must build macOS as `arch=universal` |
| Not sure which Mac you have | `uname -m` prints `arm64` (Apple Silicon) or `x86_64` (Intel) |
