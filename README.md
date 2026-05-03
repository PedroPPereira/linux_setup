# Linux Setup — Automated WSL/Ubuntu Environment for C++ Development

Automated provisioning of a **WSL (Windows Subsystem for Linux) Ubuntu** environment tailored for **modern C++ development**, including compiler toolchains, static analysis, code formatting, build automation, and a fully pre-configured Visual Studio Code editor.

---

## Table of Contents

- [Overview](#overview)
- [Quick Start](#quick-start)
- [Step-by-Step Setup Guide](#step-by-step-setup-guide)
  - [Step 1 — Install System Packages (`linux_setup.sh`)](#step-1--install-system-packages-linux_setupsh)
  - [Step 2 — Install & Configure VS Code (`install_vscode.sh`)](#step-2--install--configure-vs-code-install_vscodesh)
  - [Step 3 — Apply VS Code Workspace Settings (`general_workspace.code-workspace`)](#step-3--apply-vs-code-workspace-settings-general_workspacecode-workspace)
  - [Step 4 — (Optional) Configure ZSH Shell (`to_add_zshrc.txt`)](#step-4--optional-configure-zsh-shell-to_add_zshrctext)
- [Scripts — C++ Development Automation](#scripts--c-development-automation)
  - [`autobuild.sh` — Automated CMake Build System](#autobuildsh--automated-cmake-build-system)
  - [`formatcode.sh` — Code Formatting & Static Analysis on Git Diffs](#formatcodesh--code-formatting--static-analysis-on-git-diffs)
  - [`clang-tidy-diff.py` — Clang-Tidy Diff Checker](#clang-tidy-diffpy--clang-tidy-diff-checker)
  - [`run-clang-tidy.py` — Full / Aggregate / Diff / Single-File Clang-Tidy Runner](#run-clang-tidypy--full--aggregate--diff--single-file-clang-tidy-runner)
  - [`cppcheck-htmlreport.py` — Cppcheck XML → HTML Report Generator](#cppcheck-htmlreportpy--cppcheck-xml--html-report-generator)
  - [`clang-tidy-html/` — Clang-Tidy Log → HTML Visualizer](#clang-tidy-html--clang-tidy-log--html-visualizer)
- [Typical Workflow](#typical-workflow)

---

## Overview

This repository provides everything needed to go from a fresh WSL Ubuntu installation to a fully-operational C++ development workstation in minutes:

| Capability | Provided by |
|---|---|
| **C++ compilers & debugger** | GCC, G++, Clang, GDB |
| **Build systems** | CMake, Make, Ninja |
| **Code intelligence (LSP)** | clangd with extensive configuration |
| **Formatting** | clang-format, cmake-format |
| **Static analysis** | clang-tidy, cppcheck |
| **Code coverage** | lcov, gcovr, diff-cover |
| **Build caching** | ccache |
| **HTML reports** | clang-tidy → HTML, cppcheck → HTML |
| **IDE** | VS Code with 20+ curated extensions |
| **Shell** | ZSH + Oh My Zsh (optional) |
| **Containers** | Docker Engine |

---

## Quick Start

```bash
# 1. Clone this repository inside your WSL Ubuntu
git clone <repo-url> ~/linux_setup
cd ~/linux_setup

# 2. Install all system packages and C++ tooling
source linux_setup.sh

# 3. Install VS Code and all recommended extensions
source install_vscode.sh

# 4. Open a project with the pre-configured workspace
code general_workspace.code-workspace
```

---

## Step-by-Step Setup Guide

### Step 1 — Install System Packages (`linux_setup.sh`)

> **Run:** `source linux_setup.sh`

This script updates the system and installs all packages required for C++ development. Every command is echoed to the terminal for transparency.

#### What it installs:

1. General packages: git, curl, Python, Docker, etc.
2. C++ compiler toolchain: GCC, GDB, Make, Ninja, CMake, clang-tools, clangd, etc.
3. Recommended C++ development tools (commented out, uncomment as needed): ZSH, ccmake, Graphviz, code coverage, static analyzers

---

### Step 2 — Install & Configure VS Code (`install_vscode.sh`)

> **Run:** `source install_vscode.sh`

Installs VS Code via snap and automatically installs all recommended extensions. Includes:
1. General extensions: WSL support, Git support, design improvements
2. C++ Development: syntax highlighter, static analysis, language server
3. Python support
4. Shell linting and formatting

---

### Step 3 — Apply VS Code Workspace Settings (`general_workspace.code-workspace`)

> **Open:** `code general_workspace.code-workspace`

Pre-configured VS Code workspace. Copy and adapt it for each C++ project. Includes:
1. **clangd LSP** with background indexing, clang-tidy integration (comprehensive check set), missing-include suggestions, and strict fallback warning flags (C++17, sanitizers)
2. **IntelliSense disabled** in favor of clangd to avoid conflicts
3. **Format-on-save** via clang-format (C++) and Black (Python)
4. **Editor defaults**: auto-save, trim trailing whitespace, semantic highlighting
5. **File associations** for C++ extensions (`.ipp`, `.tcc`, `.in`) and clang config files
6. **Example debug/launch configs** for C++ GDB and Python
7. **Example build tasks** using Bazel

---

### Step 4 — (Optional) Configure ZSH Shell (`to_add_zshrc.txt`)

> **Action:** Copy relevant sections into your `~/.zshrc` after installing ZSH and Oh My Zsh.

1. ZSH theme (`eastwood`) and 12 plugins (autosuggestions, syntax highlighting, git, fzf, z, etc.)
2. Paste speed fix for zsh-autosuggestions
3. Proxy config (`no_proxy`)

---

## Scripts — C++ Development Automation

These scripts (placed in `~/scripts/`) automate the C++ build, format, and analysis workflow.

---

### `autobuild.sh` — Automated CMake Build System

> **Run:** `source ~/scripts/autobuild.sh [options]`

CMake build automation: generation, compilation, and code coverage in one command. Smart regeneration — only rebuilds CMake when files change.

1. Auto-installs missing dependencies (cmake, ninja, gcc, clang, ccache, gcovr)
2. Configurable: compiler (`g++`/`clang++`), build system (`ninja`/`make`), linker (`gold`/`lld`/`mold`)
3. Three warning levels (`low`/`medium`/`high`), sanitizers (ASan + UBSan), LTO, unity builds, ccache
4. Code coverage pipeline: build → test → gcovr HTML → diff-cover report

#### Example:

```bash
source ~/scripts/autobuild.sh -p ~/my_project -c clang++ -s        # Debug + sanitizers
source ~/scripts/autobuild.sh -p ~/my_project -bt Release -cov     # Release + coverage
```

Run `source ~/scripts/autobuild.sh --help` or see the script header for the full list of flags (`-p`, `-bt`, `-bs`, `-c`, `-l`, `-w`, `-s`, `-cov`, `-j`, etc.).

---

### `formatcode.sh` — Code Formatting & Static Analysis on Git Diffs

> **Run:** `source ~/scripts/formatcode.sh [options]`

Formats changed files and runs static analysis **only on changed lines** vs a git branch. Generates HTML reports.

1. Applies **clang-format** to changed C++ files and **cmake-format** to changed CMake files
2. Runs **clang-tidy** on diff lines → HTML report (via `clang-tidy-html`)
3. Runs **cppcheck** on diff files → HTML report (via `cppcheck-htmlreport.py`)
4. Optional auto-fix (`-f`) or disable static analysis (`-dsa`)

#### Example:

```bash
source ~/scripts/formatcode.sh -p ~/my_project -b main     # format + analyze vs main
source ~/scripts/formatcode.sh -p ~/my_project -dsa         # format only
source ~/scripts/formatcode.sh -p ~/my_project -f           # format + auto-fix
```

---

### `clang-tidy-diff.py` — Clang-Tidy Diff Checker

> **Run:** `git diff -U0 <branch> | python3 ~/scripts/clang-tidy-diff.py [options]`

Runs clang-tidy **only on changed lines** from a unified diff (stdin). Parallel execution, auto-fix support, and YAML export for `clang-apply-replacements`. Used internally by `formatcode.sh`.

---

### `run-clang-tidy.py` — Multi-Mode Clang-Tidy Runner

> **Run:** `python3 ~/scripts/run-clang-tidy.py -b <build_folder> [mode]`

Clang-tidy wrapper with four modes: **diff** (default, changed lines only), **full** (`--full`), **aggregate** (`--aggregate`, groups warnings by category), and **single-file** (`--single --file <name>`). Auto-detects build folder and supports auto-fix.

---

### `cppcheck-htmlreport.py` — Cppcheck XML → HTML Report Generator

Converts cppcheck XML output into a browsable HTML report with syntax-highlighted source code, inline warnings, and severity filtering. Used internally by `formatcode.sh`.

---

### `clang-tidy-html/` — Clang-Tidy Log → HTML Visualizer

> **Run:** `python3 -m clang_html <log_file> -o report.html`

Converts clang-tidy text logs into an interactive HTML report, categorizing warnings by check type with links to LLVM docs. Used internally by `formatcode.sh`.

---

## License

The `clang-tidy-diff.py` script is part of the LLVM Project (Apache License v2.0 with LLVM Exceptions). The `clang-tidy-html` visualizer has its own LICENSE file. All other scripts are provided as-is for development use.
