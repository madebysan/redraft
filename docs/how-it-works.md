# How Redraft works

The shortcut, web search, model choices and the one permission it needs, in full. The short version is the [README](../README.md).

## One shortcut, one field

Select text and press **⌘⇧E**, then type what should change: “fix grammar,” “make this warmer,” “translate to Spanish,” “summarize in three bullets.” Return runs it.

The result replaces your selection and stays on the clipboard. Your editor's normal **⌘Z** undoes the paste. If Redraft can't safely verify the selection, it leaves your text alone, copies the result to the clipboard, and tells you to paste it with **⌘V**.

With nothing selected, write something new at the cursor.

## Search when you need it

Add **“use web search”** to your instruction to look things up. Sources stay in History, not in the inserted text. Otherwise, no search runs.

Search adds cost and delay, and sends context to a search provider. Review important claims; AI output isn't guaranteed accurate.

## Bring your own model

Pick Local or Cloud at the top of Settings. Local sends your request to the LM Studio address you configure, which defaults to this Mac. Cloud uses one provider, one API key and one model; the recommended choice is Gemini Flash Lite through OpenRouter.

Cloud retry is off by default in the source on `main`. It is on by default in [version 0.5.10](https://github.com/madebysan/redraft/releases/tag/v0.5.10). Under **Local**, enable **If the local model fails, use the cloud model** only if you want eligible failures retried with the provider shown there. The retry includes the instruction, selected text and any supported images. Check the destination after changing cloud keys. Cloud fees may apply. Redraft preserves your explicit choice on upgrade. Turn the option off to keep failed requests local.

Keys live in macOS Keychain. Redraft has no backend or analytics.

## History and recovery

History shows the latest 500 results. Older results remain on disk. Switch off **Keep a history** in Settings to stop saving new ones. **Clear History** moves entries into a local recovery folder.

To inspect the archive, open Finder, press ⇧⌘G and enter `~/Library/Application Support/Companion/`. Each `cleared-…` folder contains an earlier history. Treat the contents as private. To remove a recovery copy, quit Redraft and move only the unwanted `cleared-…` folder to Trash. Leave `entries` and `history.json` in place.

## Permissions, plainly

macOS asks you to allow one thing. Here is what Redraft does with it:

- **Accessibility** lets Redraft read the text you selected, open its panel next to it, and press **⌘C** and **⌘V** for you to copy the selection and paste the result. It does this only when you call Redraft. If you cancel, your previous clipboard comes back.

The shortcut works in every app without Input Monitoring, so Redraft doesn't ask for it.
