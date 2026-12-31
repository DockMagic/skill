<h1 align="center">DockMagic Skill</h1>

<p align="center">
  <strong>Describe a Widget. Your coding agent builds it and puts it on your Mac's Dock.</strong>
</p>

<p align="center">
  <a href="https://dockmagic.app">Website</a> ·
  <a href="https://dockmagic.app/docs">Documentation</a> ·
  <a href="https://dockmagic.app/download">Download DockMagic</a> ·
  <a href="https://github.com/DockMagic/skill/issues">Report an issue</a>
</p>

---

[DockMagic](https://dockmagic.app) is a macOS app that adds its own customizable Dock, with live Widgets, next to Apple's. This repository contains the agent skill that lets Claude Code, Codex and other coding agents build for it.

Install the skill, start a new chat and ask:

> Build a DockMagic Widget that shows how many glasses of water I've had today and lets me add one from the popup.

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [How it works](#how-it-works)
- [Security and privacy](#security-and-privacy)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [License](#license)

## Features

- **Widgets and Dock looks.** Create a tile with its popup, or restyle the whole Dock.
- **The full workflow.** Scaffold, preview, test, build, undo and publish, all from the chat.
- **One command to install.** The skill talks to the helper that ships inside DockMagic.
- **No extra runtime.** The bridge is one script that uses the Perl included with macOS.
- **You stay in control.** Permissions, refresh intervals, publishing and deleting always wait for your answer.
- **Always in step with your app.** The agent reads its guide from the DockMagic version on your Mac.

## Requirements

| | |
| --- | --- |
| **Mac** | Apple silicon, macOS 14 or later |
| **DockMagic** | [Version 1.7 or later](https://dockmagic.app/download), open, with Premium or its [free trial](https://dockmagic.app/trial) (no payment card needed) |
| **Agent** | Claude Code, Codex or another agent that supports skills and runs commands on your Mac |
| **Build tools** | Apple's free Command Line Tools, or Xcode |

If the build tools are missing, your agent asks first and then opens Apple's installer for you.

## Installation

### Skills CLI

Works with Claude Code, Codex and many other agents. Requires Node.js.

```bash
npx skills add DockMagic/skill -g
```

### Claude Code plugin

```bash
claude plugin marketplace add DockMagic/skill
claude plugin install dockmagic@dockmagic
```

### Manual

Requires neither Node.js nor Git.

```bash
# Claude Code
mkdir -p ~/.claude/skills && curl -fsSL https://github.com/DockMagic/skill/archive/refs/heads/main.tar.gz | tar -xz -C ~/.claude/skills --strip-components 2 '*/skills/dockmagic'
```

```bash
# Codex
mkdir -p ~/.agents/skills && curl -fsSL https://github.com/DockMagic/skill/archive/refs/heads/main.tar.gz | tar -xz -C ~/.agents/skills --strip-components 2 '*/skills/dockmagic'
```

Start a new chat after installing.

### Updating

| Installed with | Update with |
| --- | --- |
| Skills CLI | `npx skills update dockmagic -g` |
| Claude Code plugin | `claude plugin marketplace update dockmagic`, then `claude plugin update dockmagic@dockmagic` |
| Manual | Run the same command again |

## Usage

Ask in your own words and in your own language. The agent loads the skill when you mention DockMagic.

| Goal | Example |
| --- | --- |
| Create a Widget | "Add a DockMagic Widget that counts down to my next vacation." |
| Restyle the Dock | "Make my DockMagic Dock look like frosted glass with a warm tint." |
| Change something | "Make the number bigger and use my brand color, #315BEE." |
| Go back | "Undo the last build." |
| Keep it | "Publish it." |

A build appears on your Dock right away, so you can try it for real. Publishing locks that version on your Mac. It doesn't post anything online.

## How it works

```mermaid
flowchart LR
  you("You") -->|describe| agent("Coding agent")
  agent -->|runs| script("dockmagic.pl")
  script -->|MCP over stdio| helper("Helper inside<br/>DockMagic.app")
  helper -->|local socket| app("DockMagic")
  app -->|shows| dock("Your Dock")
```

1. The agent follows [`SKILL.md`](skills/dockmagic/SKILL.md) and writes the Widget in Swift.
2. For each step, it runs [`dockmagic.pl`](skills/dockmagic/scripts/dockmagic.pl), which starts DockMagic's helper, calls one tool and exits.
3. DockMagic compiles the source, runs the result in a sandbox and places it on your Dock.

You can call the same tools from Terminal. From the root of this repository:

```bash
# List every tool
perl skills/dockmagic/scripts/dockmagic.pl

# Show what a tool does and which arguments it takes
perl skills/dockmagic/scripts/dockmagic.pl help dm_build

# Check whether this Mac is ready to build
perl skills/dockmagic/scripts/dockmagic.pl dm_setup
```

| Exit code | Meaning |
| --- | --- |
| `0` | Done |
| `1` | The tool reported an error |
| `2` | Invalid tool or argument |
| `3` | DockMagic is missing, too old or its helper didn't start |
| `4` | You need to answer a question first |

### Repository layout

```text
.claude-plugin/          Claude plugin and marketplace manifests, and the icon
skills/dockmagic/
├── SKILL.md             Instructions for the agent
└── scripts/
    └── dockmagic.pl     Bridge to DockMagic's helper
plugins/dockmagic/       Edition for the Claude directory: instructions only, needs the MCP connection
```

### Skill or MCP?

They are two ways to connect your agent to the same tools. Choose the skill if you like to add abilities to your agent as skills. Choose [MCP](https://dockmagic.app/docs/build/connect-your-agent) if you want your agent to show DockMagic's questions as native forms, where the agent supports them. If you have both, the skill uses the MCP tools.

## Security and privacy

- **Local bridge.** The script makes no network requests of its own. It only starts DockMagic's helper, which talks to the app on your Mac.
- **What it runs.** Your agent runs `dockmagic.pl` with the Perl included with macOS. The script starts DockMagic's helper, uses `mdfind` to find DockMagic if it isn't in an Applications folder, and uses `getconf` to find your temporary folder. If DockMagic is closed, the agent may open it.
- **Explicit approval.** A Widget has no network, calendar or notification access until you allow it. See [Data and permissions](https://dockmagic.app/docs/build/data-and-permissions).
- **Secrets stay out of the chat.** You enter API keys in Terminal, and DockMagic stores them in your Keychain. The one exception is your DockMagic license key, which you can give to the agent in the chat to activate Premium.
- **Little left behind.** Preview images and permissions you refused are kept in your private temporary folder. Refusals expire after two hours.

The DockMagic app is covered by [DockMagic's privacy policy](https://dockmagic.app/privacy). Your coding agent has its own data policy, which covers what you type in the chat and the code it writes.

## Troubleshooting

| Problem | Solution |
| --- | --- |
| **DockMagic isn't installed**, or the version is too old | Install [the latest version](https://dockmagic.app/download) and open it once |
| **DockMagic isn't answering** | Open DockMagic and keep it open while you build |
| **`connect errno 1`** or **Operation not permitted** | The agent's sandbox is blocking DockMagic. Allow the command to run outside the sandbox. Codex needs this |
| **This Mac can't build Widgets yet** | Ask your agent to run `dm_setup` and follow Apple's installer |
| **The agent doesn't use the skill** | Start a new chat and mention DockMagic in your request |

Still stuck? [Open an issue](https://github.com/DockMagic/skill/issues) with your macOS version, DockMagic version, agent and the full error message. Remove any private data first.

## Contributing

Bug reports and pull requests are welcome. Before you open a pull request:

1. Keep `dockmagic.pl` free of dependencies. It must run with the Perl included with macOS 14.
2. Keep `SKILL.md` short. Anything that depends on the app version belongs in DockMagic's own guide.
3. Check your changes:

   ```bash
   perl -c skills/dockmagic/scripts/dockmagic.pl
   claude plugin validate .
   ```

4. Try the change with DockMagic open, and describe what you tested.

For questions about the app itself, use the [feedback page](https://dockmagic.app/feedback).

## License

The code in this repository is available under the [MIT License](LICENSE). The DockMagic app is a separate product and isn't covered by it.
