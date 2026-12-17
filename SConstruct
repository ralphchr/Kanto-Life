#!/usr/bin/env python
import os
import sys

env = DefaultEnvironment()

if "tests" in COMMAND_LINE_TARGETS:
    test_env = Environment()
    if sys.platform == "win32":
        test_env.Append(CXXFLAGS=["/std:c++17", "/EHsc", "/W4"])
        exe_name = "bin/tests.exe"
    else:
        test_env.Append(CXXFLAGS=["-std=c++17", "-Wall", "-Wextra"])
        exe_name = "bin/tests"

    test_sources = [
        "tests/tests.cpp",
        "tests/test_kevin_store.cpp",
        "src/rules/store_rules.cpp",
        "src/rules/pogs_rules.cpp",
        "src/rules/patintero_rules.cpp",
        "src/rules/game_state.cpp",
        "src/rules/event_scheduler.cpp",
        "src/rules/bunot_rules.cpp",
    ]
    test_bin = test_env.Program(target=exe_name, source=test_sources)
    Alias("tests", test_bin)
    Return()

# GDExtension build (requires godot-cpp submodule at godot-cpp/)
if not os.path.exists("godot-cpp/SConstruct"):
    print("ERROR: godot-cpp/SConstruct not found. Run: git submodule update --init --recursive")
    Exit(1)

env = SConscript("godot-cpp/SConstruct")

if sys.platform == "win32":
    env.Append(CXXFLAGS=["/std:c++17"])
else:
    env.Append(CXXFLAGS=["-std=c++17"])

env.Append(CPPPATH=["src"])

sources = Glob("src/rules/*.cpp") + Glob("src/bind/*.cpp")

if env["platform"] == "macos":
    library = env.SharedLibrary(
        "game/bin/libkanto_life.{}.{}.framework/libkanto_life.{}.{}".format(
            env["platform"], env["target"], env["platform"], env["target"]
        ),
        source=sources,
    )
else:
    library = env.SharedLibrary(
        "game/bin/libkanto_life{}{}".format(env["suffix"], env["SHLIBSUFFIX"]),
        source=sources,
    )

Default(library)
