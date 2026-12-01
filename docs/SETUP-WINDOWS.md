# Setup Guide: Windows

For the two Windows members. Takes about 1–2 hours, mostly downloads. Do it **before Session 0**.

What you'll install:

| Tool | Why |
|---|---|
| Git for Windows | clone the repo and the `godot-cpp` submodule |
| Python 3.10+ and SCons | the build system for godot-cpp and our C++ |
| Visual Studio 2022 Build Tools (MSVC) | the C++ compiler |
| Godot 4.6.2 (standard, win64) | the engine |
| VS Code (optional) | editor with C++ autocomplete |

Run all commands below in **PowerShell** unless a step says otherwise.

---

## 1. Git

1. Download and install **Git for Windows**: <https://git-scm.com/download/win>. The default options are fine.
2. Configure it:

```powershell
git config --global user.name "Your Name"
```

```powershell
git config --global user.email "you@example.com"
```

```powershell
git config --global core.longpaths true
```

`core.longpaths` matters because godot-cpp has deep folder paths.

## 2. Python and SCons

1. Install **Python 3.10 or newer** from <https://www.python.org/downloads/windows/>.
   On the first installer screen, tick **"Add python.exe to PATH"**.
2. Close and reopen PowerShell, then install SCons:

```powershell
py -m pip install --upgrade scons
```

3. Check it:

```powershell
scons --version
```

If PowerShell says `scons` is not recognized, use `py -m SCons` everywhere this guide says `scons`.

## 3. Visual Studio 2022 Build Tools (the C++ compiler)

1. Download **Build Tools for Visual Studio 2022**: <https://visualstudio.microsoft.com/downloads/>.
   If the page only offers a newer version first, scroll to "Older downloads" or "All downloads".
   The full Visual Studio 2022 Community IDE also works.
2. In the installer, tick the workload **"Desktop development with C++"**. Keep its default
   components, which include **MSVC v143** and a **Windows 11 SDK**. It's about 6–8 GB.
3. Restart your PC after installing.

You don't need to put `cl.exe` on PATH. SCons finds MSVC by itself.

> Do **not** use an old MinGW (e.g. `C:\MinGW`, GCC 6.x). It's 32-bit and can't build godot-cpp.
> You can leave it installed. SCons uses MSVC by default on Windows.

## 4. Godot 4.6.2

1. Go to <https://godotengine.org/download/archive/> and open **4.6.2-stable**.
2. Download the **Windows 64-bit standard** build (`Godot_v4.6.2-stable_win64.exe.zip`). **Not** the .NET build.
3. Unzip it somewhere permanent, e.g. `C:\Godot\`. You get two files:
   - `Godot_v4.6.2-stable_win64.exe`: the editor
   - `Godot_v4.6.2-stable_win64_console.exe`: the same editor, but it also prints logs in a console window. Use this one when debugging C++ crashes.
4. Optional: pin it to the taskbar.

## 5. Verify your tools

Run each of these. All of them should print a version:

```powershell
git --version
```

```powershell
py --version
```

```powershell
scons --version
```

```powershell
& "C:\Godot\Godot_v4.6.2-stable_win64_console.exe" --version
```

(Change the path if you unzipped Godot somewhere else.) The last command should print `4.6.2.stable...`.

**Stop here until member A has pushed the skeleton in Session 0.**

---

## 6. Clone the repo (with the submodule)

```powershell
git clone --recurse-submodules https://github.com/ralphchr/Kanto-Life.git
```

If you already cloned without `--recurse-submodules`, run this inside the repo:

```powershell
git submodule update --init --recursive
```

## 7. Build

From the repo root (the folder with `SConstruct`):

```powershell
scons -j8
```

- The **first build compiles godot-cpp** and takes 5–15 minutes. Later builds take seconds.
- The library lands in `game\bin\`.

Build and run the tests:

```powershell
scons tests -j8
```

```powershell
.\bin\tests.exe
```

Every line should say PASS.

## 8. Open the game

1. Start Godot, click **Import**, and pick `game\project.godot` in the repo.
2. Press **F5** to run. You should see `KantoHello` print in the **Output** panel.
   That's Gate 1 for your machine.

## 9. Daily loop

```powershell
git pull
```

```powershell
git submodule update --init --recursive
```

```powershell
scons -j8
```

Then reopen or refocus Godot.

**Close Godot before rebuilding if the build fails with "cannot open file ... .dll".**
Windows locks a DLL while Godot has it loaded.

---

## Optional: VS Code with C++ autocomplete

1. Install VS Code and the **C/C++** extension (Microsoft).
2. Generate a compile database once (and again whenever files are added):

```powershell
scons compiledb=yes
```

3. In VS Code settings, set **C_Cpp › Default: Compile Commands** to `${workspaceFolder}/compile_commands.json`.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `scons` not recognized | Use `py -m SCons`, or reinstall Python with "Add to PATH" ticked |
| SCons can't find a compiler or `cl` | Re-run the VS Installer and confirm "Desktop development with C++" is installed. As a fallback, run the build from **"x64 Native Tools Command Prompt for VS 2022"** (Start menu) |
| `godot-cpp` folder is empty | `git submodule update --init --recursive` |
| Errors about paths too long | `git config --global core.longpaths true`, then clone again |
| Link error: cannot open `...dll` | Close Godot, then build again |
| Godot says "Can't open dynamic library" | You haven't built yet, or the build failed. Run `scons -j8` and read the first error |
| Build is very slow | Exclude the repo folder from Windows Defender real-time scanning |
