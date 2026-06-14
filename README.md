<div align="center">

# zsh-local-history

**Directory-aware command history for Zsh.**

Recall what you ran *here* — not everywhere.

<br>

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Zsh](https://img.shields.io/badge/Zsh-%3E%3D5.0-blue.svg)](https://www.zsh.org/)
[![Oh My Zsh](https://img.shields.io/badge/Oh%20My%20Zsh-compatible-green.svg)](https://ohmyz.sh/)
[![Zinit](https://img.shields.io/badge/Zinit-compatible-blue.svg)](https://github.com/zdharma-continuum/zinit)
[![Antigen](https://img.shields.io/badge/Antigen-compatible-purple.svg)](https://github.com/zsh-users/antigen)
[![macOS](https://img.shields.io/badge/macOS-supported-lightgrey.svg)]()
[![Linux](https://img.shields.io/badge/Linux-supported-lightgrey.svg)]()

</div>

---

## The problem

You work across dozens of directories every day. Your global shell history is a flat, unordered soup of `git`, `docker`, `npm`, `kubectl`, `make`, and `ls` commands from everywhere at once. Pressing `↑` to recall a project-specific command means scrolling past dozens of unrelated entries.

## The solution

`zsh-local-history` silently tracks every command you run per directory. Press **Alt/Option + ↑** to cycle through commands run **only in your current directory** — most recent first, prefix-filtered to whatever you've already typed. Press **Alt/Option + ↓** to move forward again. Your global `↑`/`↓` arrows are completely untouched.

---

## Demo

```
~/projects/my-api  $ git[Alt+↑]       ← type prefix, then press Alt+Up
~/projects/my-api  $ git push          ← most recent "git …" from this dir
              [Alt+↑]
~/projects/my-api  $ git commit -m "…" ← older "git …" command
              [Alt+↑]
~/projects/my-api  $ git status
              [Alt+↓]
~/projects/my-api  $ git commit -m "…" ← forward again
              [Alt+↓]
~/projects/my-api  $ git               ← restore original buffer

~/documents  $ git[Alt+↑]
local-history: no history for /Users/you/documents
```

No global-history contamination. No re-binding your arrow keys.

---

## Features

- **Per-directory history** — each directory gets its own isolated command log.
- **Prefix filtering** — type `docker` then press `Alt+↑` to see only `docker …` commands from this directory.
- **Seamless cycling** — `Alt+↑` goes back, `Alt+↓` comes forward. Releasing forward past the newest entry restores your original typed text exactly.
- **Automatic deduplication** — repeated commands appear only once (most recent wins).
- **Zero interference** — standard `↑`/`↓` arrows, `Ctrl+R`, and all global history behaviour are completely untouched.
- **Collision-safe storage** — history files live in `~/.local/share/zsh-local-history/` as MD5-hashed filenames. Directories with spaces, unicode, or restricted permissions are handled correctly.
- **Portable** — only depends on `awk`, `wc`, `tail`, and `md5`/`md5sum`, all present on any Unix system.
- **Configurable** — keybindings, storage path, and entry limits are all environment-variable overrides.
- **Utility command** — run `local-history` to inspect or grep your per-directory logs.

---

## Requirements

| Requirement | Version |
|---|---|
| Zsh | ≥ 5.0 |
| macOS or Linux | any modern version |
| Oh My Zsh *(if using OMZ method)* | any |

---

## Installation

Choose the method that matches your plugin manager.

### Oh My Zsh

```zsh
# 1. Clone into your OMZ custom plugins directory
git clone https://github.com/vishwajayawickrama/zsh-local-history \
    "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/local-history"
```

Then add `local-history` to the `plugins` array in your `~/.zshrc`:

```zsh
plugins=(
    git
    local-history   # ← add this
)
```

Reload your shell:

```zsh
source ~/.zshrc
```

---

### Zinit

```zsh
# In ~/.zshrc
zinit light vishwajayawickrama/zsh-local-history
```

---

### Antigen

```zsh
# In ~/.zshrc
antigen bundle vishwajayawickrama/zsh-local-history
```

---

### Zplug

```zsh
# In ~/.zshrc
zplug "vishwajayawickrama/zsh-local-history"
```

---

### Manual (no plugin manager)

```zsh
# Clone anywhere you like
git clone https://github.com/vishwajayawickrama/zsh-local-history \
    ~/.zsh/zsh-local-history

# Add to ~/.zshrc
source ~/.zsh/zsh-local-history/local-history.plugin.zsh
```

---

## Terminal Setup

The default keybindings require your terminal to send **`\e[1;3A`** and **`\e[1;3B`** when you press **Alt/Option + ↑/↓**. Most modern terminals do this, but you may need to enable "Meta" or "Esc+" mode for the Option key.

### How to check what your terminal sends

Open a terminal and run:

```zsh
cat -v
```

Press **Alt/Option + ↑**, then **Alt/Option + ↓**, then `Ctrl-C`. You'll see the raw escape sequences — for example `^[[1;3A`. This is what to set as your keybinding if it differs from the default.

---

### macOS Terminal.app

1. Open **Terminal → Settings** → **Profiles** → select your profile.
2. Click the **Keyboard** tab.
3. Check **"Use Option as Meta Key"**.

<img alt="macOS Terminal Option as Meta Key setting" width="480" src="https://raw.githubusercontent.com/vishwajayawickrama/zsh-local-history/main/docs/terminal-app-setup.png">

> If the screenshot above isn't loading yet, look for the checkbox labelled **"Use Option as Meta key"** in the Keyboard tab of your Terminal profile settings.

---

### iTerm2

1. Open **iTerm2 → Settings → Profiles** → select your profile → **Keys** tab.
2. Set **Left Option Key** to **`Esc+`**.
3. Optionally set **Right Option Key** to **`Esc+`** as well.

<img alt="iTerm2 Option key set to Esc+" width="480" src="https://raw.githubusercontent.com/vishwajayawickrama/zsh-local-history/main/docs/iterm2-setup.png">

> Look for the **"Left Option Key"** dropdown in the **Keys** tab of your iTerm2 profile.

---

### WezTerm

Add to `~/.wezterm.lua`:

```lua
config.send_composed_key_when_left_alt_is_pressed  = false
config.send_composed_key_when_right_alt_is_pressed = false
```

---

### Kitty

Add to `~/.config/kitty/kitty.conf`:

```
macos_option_as_alt yes    # macOS only; Linux Kitty works out of the box
```

---

### Alacritty

Add to `~/.config/alacritty/alacritty.toml`:

```toml
[keyboard]
bindings = [
  { key = "Up",   mods = "Alt", chars = "[1;3A" },
  { key = "Down", mods = "Alt", chars = "[1;3B" },
]
```

---

### GNOME Terminal / Linux

GNOME Terminal sends `\e[1;3A` and `\e[1;3B` by default — no extra setup is needed.

---

## Usage

### Keyboard shortcuts

| Key | Action |
|---|---|
| **Alt/Option + ↑** | Cycle backward through commands run in the current directory |
| **Alt/Option + ↓** | Cycle forward (toward most recent); past the newest, restores your original text |
| **↑** / **↓** | Standard global history — completely untouched |
| **Ctrl + R** | Standard reverse history search — completely untouched |

### Prefix search

Whatever text you have typed on the command line before pressing **Alt+↑** becomes the search prefix. Only commands from the current directory that **start with** that text are shown.

```zsh
# Type "docker" then press Alt+↑ to cycle through docker commands only
$ docker[Alt+↑]
$ docker compose up -d
         [Alt+↑]
$ docker ps
         [Alt+↑]
$ docker build -t myapp .
```

An empty line shows **all** commands from the current directory.

### The `local-history` command

Inspect or search the stored history for any directory:

```zsh
local-history                   # history for $PWD
local-history /some/other/path  # history for any directory
local-history | grep "docker"   # grep within directory history
```

Output is most-recent first with line numbers.

---

## Configuration

Set these variables in `~/.zshrc` **before** `source $ZSH/oh-my-zsh.sh` (or before `plugins=(...)`):

| Variable | Default | Description |
|---|---|---|
| `ZSH_LOCAL_HIST_DIR` | `~/.local/share/zsh-local-history` | Directory where history files are stored |
| `ZSH_LOCAL_HIST_BACKWARD_KEY` | `^[[1;3A` | ZLE key sequence for backward navigation (Alt+↑) |
| `ZSH_LOCAL_HIST_FORWARD_KEY` | `^[[1;3B` | ZLE key sequence for forward navigation (Alt+↓) |
| `ZSH_LOCAL_HIST_MAX_ENTRIES` | `1000` | Maximum commands stored per directory |

**Example — change keybindings:**

```zsh
# ~/.zshrc — set BEFORE plugins=() or source oh-my-zsh.sh

# Use Ctrl+Alt+Up / Ctrl+Alt+Down instead
ZSH_LOCAL_HIST_BACKWARD_KEY="^[[1;7A"
ZSH_LOCAL_HIST_FORWARD_KEY="^[[1;7B"

# Or use custom letter shortcuts: Alt+k (back) / Alt+j (forward)
ZSH_LOCAL_HIST_BACKWARD_KEY="^[k"
ZSH_LOCAL_HIST_FORWARD_KEY="^[j"
```

**Example — change storage directory:**

```zsh
ZSH_LOCAL_HIST_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zsh-local-history"
```

**Example — reduce max entries per directory:**

```zsh
ZSH_LOCAL_HIST_MAX_ENTRIES=500
```

---

## How it works

```
┌─────────────────────────────────────────────────────────┐
│  Command executed (preexec hook)                        │
│                                                         │
│  $PWD  → MD5 hash → ~/.local/share/zsh-local-history/  │
│                        <hash>  ← append command         │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│  Alt+↑ pressed (ZLE widget)                             │
│                                                         │
│  1. Read history file for $PWD                          │
│  2. Reverse lines (newest first)                        │
│  3. Deduplicate (most recent occurrence wins)           │
│  4. Filter by current buffer prefix                     │
│  5. Show next match → replace buffer                    │
└─────────────────────────────────────────────────────────┘
```

History files use the MD5 hash of the directory path as filenames. This means:
- Directories with spaces or special characters work perfectly.
- Restricted directories (read-only filesystems, `/`) never cause permission errors.
- The storage location is entirely outside your projects.

---

## Troubleshooting

### Alt+↑ does nothing

1. Run `cat -v`, press your Alt+Up key, note the sequence printed.
2. Set that sequence in `~/.zshrc`:
   ```zsh
   ZSH_LOCAL_HIST_BACKWARD_KEY="<what cat -v showed>"
   ```
3. Make sure you have followed the [terminal setup](#terminal-setup) for your app.

### "no history for …" on the first use

This is normal. The plugin only records commands going forward from installation. There is no migration of existing global history.

### `local-history` shows duplicate commands

Duplicates are deduplicated on read. If you see them via `local-history`, run:

```zsh
# Inspect the raw file for $PWD
cat $(printf '%s' "$PWD" | md5sum | awk '{print $1}' | xargs -I{} echo ~/.local/share/zsh-local-history/{})
```

### Conflicts with another plugin that uses the same keys

Override the keys to sequences nothing else uses:

```zsh
ZSH_LOCAL_HIST_BACKWARD_KEY="^[k"
ZSH_LOCAL_HIST_FORWARD_KEY="^[j"
```

### macOS: `md5` produces a different format

On macOS, `md5` prints only the hex digest (no filename suffix), which is the expected input. If you have GNU coreutils installed via Homebrew and `md5sum` takes precedence, it also works — both produce the same 32-character hex digest.

---

## Uninstalling

```zsh
# Remove the plugin
rm -rf "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/local-history"

# Remove the history store (optional — contains no secrets, just command strings)
rm -rf ~/.local/share/zsh-local-history

# Remove 'local-history' from plugins=() in ~/.zshrc
```

---

## Contributing

Contributions are welcome. Please open an issue before submitting a large pull request so we can discuss the approach.

```
zsh-local-history/
├── local-history.plugin.zsh   ← main plugin file
├── README.md
└── LICENSE
```

**Testing manually:**

```zsh
# Source the plugin directly without a plugin manager
source /path/to/zsh-local-history/local-history.plugin.zsh

# Run a few commands in a directory, then press Alt+↑
cd /tmp && echo hello && ls
# Now press Alt+↑ to cycle through "echo hello" and "ls"
```

---

## License

MIT © [Vishwa Jayawickrama](https://github.com/vishwajayawickrama)

See [LICENSE](LICENSE) for the full text.
