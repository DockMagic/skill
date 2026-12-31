# DockMagic for Claude

Describe a Widget, and Claude Code builds it and puts it on your Mac's Dock.

[DockMagic](https://dockmagic.app) is a macOS app that adds its own customizable Dock, with live Widgets, next to Apple's. This plugin contains one skill, which teaches Claude how to build for DockMagic with the tools the app provides.

## What you need

- A Mac with Apple silicon and macOS 14 or later.
- [DockMagic 1.7 or later](https://dockmagic.app/download), open, with Premium or its [free trial](https://dockmagic.app/trial).
- DockMagic connected to Claude Code. You do this once with the [setup guide](https://dockmagic.app/docs/build/connect/claude-code).
- Apple's free Command Line Tools, or Xcode. If they are missing, Claude asks first and then opens Apple's installer.

The plugin works in Claude Code on your Mac. It can't build Widgets from a cloud session or a chat that has no access to your Mac.

## Examples

Start a new chat and ask in your own words and your own language:

- "Build a DockMagic Widget that shows how many glasses of water I've had today and lets me add one from the popup."
- "Add a DockMagic Widget that counts down to my next vacation."
- "Make my DockMagic Dock look like frosted glass with a warm tint."
- "Is this Mac ready to build a DockMagic Widget?"

A build appears on your Dock right away. When you publish it, that version stays on your Mac. Nothing is posted online.

## What it does on your Mac

- **The plugin contains only instructions.** It has no scripts, hooks or servers, and it doesn't change your settings.
- **DockMagic does the work.** Claude writes the Widget in Swift and calls the tools of the DockMagic app you installed and connected. The app compiles the Widget and runs it in a sandbox.
- **You decide.** A Widget has no network, calendar or notification access until you allow it. Publishing and deleting also wait for your answer. See [Data and permissions](https://dockmagic.app/docs/build/data-and-permissions).

The plugin collects no data. The DockMagic app is covered by [its privacy policy](https://dockmagic.app/privacy).

## Help

| Problem | Solution |
| --- | --- |
| Claude says the DockMagic tools are missing | Follow the [setup guide](https://dockmagic.app/docs/build/connect/claude-code), then start a new chat |
| DockMagic isn't answering | Open DockMagic and keep it open while you build |
| Something else about the connection | See [Fix the connection](https://dockmagic.app/docs/build/connect/fix-connection) |

Still stuck, or have a security concern? [Open an issue](https://github.com/DockMagic/skill/issues) or use the [feedback page](https://dockmagic.app/feedback).

## License

[MIT](LICENSE). The DockMagic app is a separate product and isn't covered by this license.
