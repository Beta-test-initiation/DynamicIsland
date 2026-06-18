# Noctuary ❦

A quiet macOS menu-bar app for keeping a **nightly startup-idea ritual**. Every night at 11pm it slides a prompt out of the notch ("the island"), you jot one idea, rate it, tag it — and it's saved as a Markdown note in your Obsidian vault, queryable forever.

Built as a Swift Package — **no Xcode required**, just the Command Line Tools.

---

## What it does

- **Nightly summons** — at 23:00 a prompt animates out of the notch with a soft chime. It survives sleep/wake and won't fire twice in a day.
- **One idea, captured** — type the idea, give it a verdict (rating), add tags.
- **Saved to Obsidian** — each idea becomes one Markdown note in `<vault>/Ideas/` with analysis-ready YAML frontmatter, plus a Dataview dashboard note (`Startup Ideas — Ledger.md`) at the vault root.
- **Streaks** — tracks your consecutive-day streak to keep the habit alive.
- **Lives in the menu bar** — the `❦` leaf in the menu bar is the only UI chrome; the app itself is an accessory (no Dock icon).

A static design mockup of the island lives in [`mockup.html`](mockup.html) — open it in a browser to preview the look.

---

## Requirements

- **macOS 13 (Ventura) or later** — the app uses the notch area and `SMAppService`.
- **Xcode Command Line Tools** (for the Swift toolchain). If you don't have them:
  ```bash
  xcode-select --install
  ```

You do **not** need the full Xcode app.

---

## Build & run

```bash
git clone <your-fork-url> StartupIdeas
cd StartupIdeas
./build.sh
open Noctuary.app
```

[`build.sh`](build.sh) compiles a release binary, assembles `Noctuary.app`, and ad-hoc signs it. Look for the `❦` in your menu bar — click it for the menu.

> **Gatekeeper note:** the app is ad-hoc signed (not notarized). On first launch macOS may warn it's from an unidentified developer — right-click the app → **Open**, or allow it under **System Settings → Privacy & Security**.

To quit: menu bar `❦` → **Quit Noctuary**.

---

## Configuration

Most of this is adjustable at runtime from the `❦` menu — no rebuild needed:

| Setting | How to change it |
| --- | --- |
| **Vault folder** | `❦` → **Choose vault folder…** (or **Reveal vault in Finder**) |
| **Write an idea now** | `❦` → **Write an idea now** (⌘N when the menu is open) |
| **Backdrop** | `❦` → **Ground** → `Crimson` / `Parchment` / `Rose` |
| **Launch at login** | `❦` → **Open at login** |

### Where your ideas are saved (the vault path variable)

The vault defaults to a folder under your home directory and is stored in `UserDefaults` once you pick one:

```swift
// Sources/Noctuary/IdeaStore.swift
private let defaultVault = NSHomeDirectory() + "/Desktop/Obsidian/Startup_Ideas"

var vaultPath: String {
    get { defaults.string(forKey: "vaultPath") ?? defaultVault }
    set { defaults.set(newValue, forKey: "vaultPath") }
}
```

- **Recommended:** just run the app and use **Choose vault folder…** to point it anywhere (it doesn't have to be an Obsidian vault — any folder works; the app creates an `Ideas/` subfolder).
- **To change the built-in default** (used until you pick one), edit the `defaultVault` line in [`Sources/Noctuary/IdeaStore.swift`](Sources/Noctuary/IdeaStore.swift) and rebuild. `NSHomeDirectory()` keeps it user-agnostic — no hardcoded usernames.
- **To reset everything** (vault choice, streak, last-prompt day) from the command line:
  ```bash
  defaults delete io.movmint.noctuary
  ```

### Prompt time

The nightly trigger is fixed at **23:00**. To change it, edit the two constants in [`Sources/Noctuary/Scheduler.swift`](Sources/Noctuary/Scheduler.swift) and rebuild:

```swift
private let hour = 23
private let minute = 0
```

### Bundle identifier

Set in [`build.sh`](build.sh) (`BUNDLE_ID="io.movmint.noctuary"`). If you fork and distribute your own build, change this to your own reverse-DNS identifier — it's also the key `UserDefaults` are stored under.

---

## Getting the most out of the notes (Obsidian + Dataview)

Each idea is saved as Markdown with frontmatter like:

```yaml
---
date: 2026-06-19
time: "23:04"
rating: keeper
tags: ["startup-idea", "ai", "b2b"]
prompt: "What problem refused to leave you alone today?"
source: noctuary
---
```

The auto-generated `Startup Ideas — Ledger.md` uses [Dataview](https://github.com/blacksmithgu/obsidian-dataview) queries to roll all entries up into tables by verdict and tag. Install the **Dataview** community plugin in Obsidian to light those up. (Plain Markdown works fine without it — Dataview just adds the dashboards.)

---

## Project structure

```
Package.swift              SwiftPM manifest (executable target, macOS 13+)
build.sh                   Compile → assemble Noctuary.app → ad-hoc sign
mockup.html                Static design reference for the island
Resources/Statues/         Bundled marble statue images
Sources/Noctuary/
  main.swift               Entry point
  AppDelegate.swift        Menu bar, status item, global shortcuts
  AppState.swift           App-wide state & phases
  Scheduler.swift          Nightly 23:00 trigger (sleep/wake-safe)
  IdeaStore.swift          Writes notes + ledger to the vault; streaks
  NotchPanel.swift         The notch "island" panel
  IslandView.swift         SwiftUI view for the island
  Prompts.swift            The nightly prompt pool
  StatueLibrary.swift      Statue selection
  Theme.swift              Grounds (colour fields) & palettes
  Chime.swift              The summons sound
  Grain.swift              Film-grain texture
```

---

## License

No license file is included yet — add one before distributing if you intend others to reuse the code.
