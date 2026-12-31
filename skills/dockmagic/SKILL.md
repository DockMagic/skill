---
name: dockmagic
description: Build, change, test and publish Widgets and Dock looks (skins) for DockMagic, the macOS Dock app, on the user's own Mac, without any MCP setup. Use it whenever the user wants something on their DockMagic Dock ("make me a Widget that…", "add a water counter to my Dock", "make my Dock look like glass", in any language), wants to fix, undo, publish or delete a Widget or look they made, or asks whether their Mac is ready to build one. Not for Apple's own Dock, WidgetKit or Notification Center widgets, or for using DockMagic's built-in Widgets.
---

# DockMagic

You write a Widget or a Dock look in Swift; DockMagic compiles it, sandboxes it and puts it on the user's Dock. DockMagic's own tools do this, and `scripts/dockmagic.pl` in this skill's folder runs them.

If you already have DockMagic's tools as MCP tools (`dm_guide`, `dm_build`, …), use those and not the script. They are the same tools.

## Run a tool

```bash
/usr/bin/perl <this skill's folder>/scripts/dockmagic.pl <tool> name=value name="a longer value"
```

Use the script's full path and run it **from the user's project folder**: DockMagic picks the Widget project by the working folder, and uses `~/DockMagicWidgets` when that folder isn't one.

- With no tool it lists them all. `help <tool>` says what one does and takes. Look there instead of guessing an argument.
- `name=@/path/to/file` takes a value from a file. Use it for Swift code (`dm_test code=@/tmp/check.swift`), so the shell can't change it.
- Repeat a name for a list: `permissions=network:api.github.com permissions=notifications`.
- Nested arguments go in as one JSON object, or `-` to read that JSON from standard input.
- A `Picture` line names a PNG. Open it and look at it: it shows what the Widget really looks like.
- Give `dm_build`, `dm_check_layout`, `dm_test` and `dm_setup` a time limit of 5 minutes. The first build is the slowest.

## Work in this order

1. `dm_guide`, always first. It is the manual of the DockMagic version on this Mac, so follow it rather than what you remember. Then `dm_guide topic=design` before you draw a Widget, or `topic=dock` before a Dock look; `topic=data` for the network, permissions, saved data and refreshing.
2. `dm_status` for the project folder and what is already there, and `dm_setup` when something says this Mac can't build yet.
3. `dm_new_widget` or `dm_new_skin`, then edit the files in the project folder.
4. `dm_check_layout`, and `dm_test` for logic. Fix every problem they report.
5. `dm_build`. Every change ends with it; until then the user's Dock shows the build before.
6. `dm_publish` when nothing is left to fix.

Where the guide says to call a tool, run it with the script.

## The user's decisions

Permissions, refresh intervals, publishing, deleting and installing Apple's tools are for the user to decide. When a tool needs such a decision, it does nothing yet, prints `ask_user` and exits with code 4:

1. Show the user the question and all of its options in chat, and stop until they answer.
2. Run the same command again with `answer="<the option they chose, word for word>"`.

Never pick an option yourself, not even an obvious one, and never bring an answer to a question that hasn't been shown. One build can ask several questions, one after another; pass only the newest answer each time. Add `lang=<language code>` so that DockMagic asks in the user's language where it can.

For a choice of your own, ask the user directly in chat. `dm_ask_user` and `dm_wait_gate` aren't needed here.

Never ask for an API key or password in chat: `dm_set_secret` returns a Terminal command with which the user saves it themselves. The one exception is their DockMagic license key, for `dm_premium`.

## When it doesn't work

| What you see | What to do |
| --- | --- |
| DockMagic isn't installed, or the version is too old | Tell the user, with the link the script printed. Don't download or install it for them |
| `connect errno 1` or `Operation not permitted` | Your sandbox blocks DockMagic, not the user's Mac. Run the same command outside the sandbox, with the user's approval |
| `connect errno 61` or `errno 2`, "DockMagic isn't answering" | DockMagic is closed. Run `open -b com.dockmagic.app`, wait a few seconds and try once more |
| Premium is needed | `dm_premium` shows the free trial and the plans. The user decides and pays |
| `sandbox-exec` or compiler cache errors in a build | Also your sandbox: run the build outside it |

This works only on the user's Mac. In a cloud session, say so and stop.
