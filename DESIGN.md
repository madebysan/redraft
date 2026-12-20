# Redraft interface

Redraft is a frequent, keyboard-first writing utility. The command palette should appear immediately, accept an action, and return the user to their text.

## Palette

The Capsule is a non-activating panel and does not activate Redraft when presenting it. It opens straight into a focused instruction field; there is no icons view and no Open-with setting. Hover tracking also works while the source app is active. This behavior has automated coverage and was included in the locally installed build tested by san; cross-machine and older-OS interaction still require device testing.

- Selected direction: **Capsule**, approved by san on September 15, 2026. The floating AppKit `NSPanel` contains one 320 × 40-point glass pill: an instruction field and a Run button. Fix Grammar is not a separate action; the user types it like any other instruction.
- Use native `NSGlassEffectView` clear glass on macOS 26+, grouped in `NSGlassEffectContainerView`. Follow system appearance. On macOS 13–25 use a native popover material fallback. No painted white background or forced Light Aqua.
- Use SF Symbols at 16 points for actions and 13 points for feedback, with quiet hover feedback, labels for accessibility, and precise tooltips.
- Icon buttons have no blue focus ring. Logical keyboard focus and shortcuts remain active. The instruction field releases focus before native replacement; success feedback must not reactivate Redraft.
- Return runs the typed instruction; an empty field beeps. Command-comma opens Settings. Provider choices stay in Settings and the menu bar.
- Escape closes the palette; a draft typed before cancelling is kept for the next open.
- Loading, completion, and collapsed error feedback use one 30-point glass circle. Click loading or press Escape to cancel. A checkmark disappears after 700 ms. Error details and Settings are available on demand from the error icon.
- State content fades over 160 ms with ease-out. Opening and keyboard action selection are immediate. Reduce Motion removes the fade and uses static dots instead of a spinner. Progress stops when hidden.
- The transparent window reserves a 10-point inset around the glass. Position beside the selection, expanding from the same leading edge and clamping to the screen.
- Successful rewrites use direct replacement. A separate 360 × 234-point recovery surface appears only when insertion cannot safely finish.
- Recovery also covers a changed/unverifiable selection or an incomplete provider response. The generated text stays on the clipboard; incomplete results cannot be automatically pasted.

## Provider and history settings

- Web search has no extra palette button. The explicit typed phrase `use web search` opts a request in. History shows a Web search marker and a secondary source-link list beneath the result in the existing scroll area. Copy Result and native replacement exclude this source list. Search status must not add a larger floating surface.

- Settings is one page with no sidebar. The Local or Cloud switch is at the top and only the chosen branch is visible. Local: a status line with Refresh, one model menu, the opt-in cloud fallback checkbox with destination and shared content, and image input plus the server address behind More options. Cloud: one provider menu, one secure key field that is checked automatically after typing, a Get-a-key link, and one model control. For OpenRouter that control is a menu: Recommended (Gemini 3.5 Flash Lite) first, the current pick if different, then the catalog grouped by vendor in submenus; for OpenAI, Claude and DeepSeek it is a text field with the default filled in. Below the model block: the shortcut with Change…, Launch at login, and Keep a history with Show History… opening a separate window. An Accessibility warning appears only while the permission is missing. Version and credits live in About.
- There is no grammar preset, grammar prompt, or Services menu item. Everything the user wants is typed in the field. No action picker, naming, add/remove, or reordering controls.
- Preserve saved keys and routes on upgrade. The mode is derived from the saved grammar route, the cloud provider from the saved instruction route. A setup the new pane cannot express (two different OpenRouter models) shows as Custom and keeps working until a new choice is made.
- Preserve retired presets in a verified JSON recovery file before removing their preferences; expose recovery from Writing. Keep only a small compatibility reader, not an active saved-action system.
- The legacy fal gateway appears as a provider only when a fal key exists. Other providers remain optional.
- The menu bar shows one line with the current mode, provider and model; clicking it opens Models.
- Show credential storage failures rather than silently reporting a successful save.
- History is its own window (Settings → Show History…, or the menu bar). It displays the latest 500 records. Older records are retained; clearing the visible list creates a recovery archive. The Settings switch stops new entries without touching old ones.

## References

Primary reference: the approved native Capsule exploration (September 15, 2026). All three alternatives, including the selected design, are kept in the project's local prototype history. The earlier screenshot in `assets/social-preview.png` records the prior large palette and is not the current layout reference.

## Verification and development

`./script/build_and_run.sh --preview` builds a separate, ad-hoc-signed development app. It does not replace the installed app. Preview preferences and history are separate from production.

Debug preview arguments include `--palette-loading-preview`, `--palette-error-preview`, `--palette-success-preview`, and `--reduce-motion-preview`. With `--snapshot=/absolute/path.png`, the app exports its rendered palette content and exits. Exported content does not include the native window shadow.

The September 15 integration inspected rendered capsule, instruction, loading, completion, and reduced-motion states. Tests cover two-action composition, instruction focus, icon-sized feedback, and the old-completion/new-palette race. Preview bundles remain visible when an inspection tool changes focus; normal app palettes still dismiss on deactivation. The native design lab was tested interactively before selection.
