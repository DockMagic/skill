---
name: dockmagic
description: Build, change, test and publish Widgets and Dock looks (skins) for DockMagic, the macOS Dock app, on the user's own Mac. Use it whenever the user wants something on their DockMagic Dock ("make me a Widget that…", "add a water counter to my Dock", "make my Dock look like glass", in any language), wants to fix, undo, publish or delete a Widget or look they made, or asks whether their Mac is ready to build one. Not for Apple's own Dock, WidgetKit or Notification Center widgets, or for using DockMagic's built-in Widgets.
---

# DockMagic

You write a Widget or a Dock look in Swift; DockMagic compiles it, sandboxes it and puts it on the user's Dock. You do this with DockMagic's own tools (`dm_guide`, `dm_build`, …), which the DockMagic app provides once the user has connected it to Claude Code.

## If the DockMagic tools are missing

Look for tools whose names contain `dm_`. If there are none, stop and tell the user what is needed:

1. A Mac with Apple silicon and macOS 14 or later, with [DockMagic](https://dockmagic.app/download) 1.7 or later installed and open.
2. DockMagic connected to Claude Code. The user does this once, with the [setup guide](https://dockmagic.app/docs/build/connect/claude-code).
3. A new chat in Claude Code on that Mac.

Don't install DockMagic or change the user's settings for them, and don't look for another way to reach the app. In a cloud session or a chat without access to the user's Mac, say that this works only in Claude Code on their Mac.

## Work in this order

1. `dm_guide`, always first. It is the reference for the DockMagic version on this Mac: which Swift components and tools it has. Then use the topic `design` before you draw a Widget, or `dock` before a Dock look; `data` covers the network, permissions, saved data and refreshing.
2. `dm_status` for the project folder and what is already there, and `dm_setup` when something says this Mac can't build yet.
3. `dm_new_widget` or `dm_new_skin`, then edit the files in the project folder.
4. `dm_check_layout`, and `dm_test` for logic. Look at the pictures they return and fix every problem they report.
5. `dm_build`. Every change ends with it; until then the user's Dock shows the build before.
6. `dm_publish` when nothing is left to fix. It keeps that version on the user's Mac and posts nothing online.

## The user's decisions

Permissions, refresh intervals, publishing, deleting and installing Apple's tools are for the user to decide. DockMagic asks them in a form. When a tool returns `ask_user` instead, show the user the question and all of its options in chat, wait for their answer, then call the same tool again with `answer` set to the option they chose, word for word.

Never pick an option yourself, not even an obvious one. Add `lang` with the user's language code to the tools that take it.

Never ask for private values in chat. When a Widget needs one, `dm_set_secret` lets the user save it on their Mac themselves.

## When it doesn't work

| What you see | What to do |
| --- | --- |
| DockMagic isn't answering | Ask the user to open DockMagic, then try again |
| The version is too old | Ask the user to update DockMagic |
| Premium is needed | Tell the user that building needs Premium and that they can turn it on in DockMagic under **Settings > License**. Leave the choice to them |
| This Mac can't build yet | Call `dm_setup` and follow what it says |
