# Build and setup

Kanto Life builds on Windows (MSVC) and macOS (Apple clang). The first build compiles godot-cpp and takes 5 to 15 minutes; later builds take seconds.

## Requirements

| Tool | Windows | macOS |
|---|---|---|
| C++17 compiler | [Build Tools for Visual Studio 2022](https://visualstudio.microsoft.com/downloads/), workload "Desktop development with C++" | `xcode-select --install` |
| Git | [Git for Windows](https://git-scm.com/download/win), then `git config --global core.longpaths true` | included with the Xcode tools |
| Python 3.10+ and SCons | [Python](https://www.python.org/downloads/windows/) with "Add python.exe to PATH", then `py -m pip install scons` | `brew install python scons` |
| Godot 4.6.2, standard build (not .NET) | [win64](https://godotengine.org/download/archive/) | [macOS universal](https://godotengine.org/download/archive/) |

## Get the source

The Godot C++ bindings are not part of this repository. Clone them into `godot-cpp/` inside it:

```sh
git clone https://github.com/ralphchr/Kanto-Life.git
cd Kanto-Life
git clone --branch 10.0.0-stable --depth 1 https://github.com/godotengine/godot-cpp.git
```

## Build

```sh
scons api_version=4.6 -j8   # game library, into game/bin/
scons tests -j8             # test runner, into bin/
./bin/tests                 # Windows: .\bin\tests.exe
```

The test runner ends with `Summary: N passed, 0 failed`.

## Run

Import `game/project.godot` in Godot and press Run. The first import takes about a minute.

## Export for Windows

1. In Godot, install the 4.6.2 export templates (Editor > Manage Export Templates).
2. Build the release library: `scons api_version=4.6 target=template_release -j8`.
3. In Project > Export, add the "Windows Desktop" preset and export with its default settings.

Keep the exported `.exe`, `.pck` and `libkanto_life` `.dll` together in one folder.

## Troubleshooting

| Problem | Fix |
|---|---|
| `scons` is not recognized | Windows: use `py -m SCons`. macOS: `brew install scons`, then open a new terminal |
| SCons cannot find a compiler | Windows: check that "Desktop development with C++" is installed, or build from "x64 Native Tools Command Prompt for VS 2022". macOS: run `xcode-select --install` again |
| `godot-cpp/SConstruct not found` | Clone godot-cpp as shown above |
| Paths too long (Windows) | `git config --global core.longpaths true`, then clone again |
| Cannot open the `.dll` when linking | Close Godot, which locks the library, then build again |
| "Can't open dynamic library" in Godot | The library is not built yet. Run the build and read the first error |
| "Godot.app is damaged" (macOS) | `xattr -dr com.apple.quarantine /Applications/Godot.app` |
