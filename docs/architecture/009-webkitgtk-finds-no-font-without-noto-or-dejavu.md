# 009 — WebKitGTK finds no font without Noto or DejaVu, and then every link is hidden

Found on Arch Linux with WebKitGTK 2.54.6 and fontconfig 2.19.0, for yantra 1.3.6. Six rows of
`tests/e2e/webkit-smoke.tcyr` failed there and in no other browser: `yantra_is_visible` of a link
answered 0, and a click on a wrapped link ended in the driver's "element not interactable".

## What happens

A page that names no font asks for `serif`, `sans-serif` or `monospace`. WebKitGTK takes the font
fontconfig offers for that word only when fontconfig's list for the word has the font's own name in it.
The stock list has Noto and DejaVu, and Arial and Times, but not Liberation. fontconfig offers
Liberation all the same (it stands in for Arial), Chromium and Firefox take it, and WebKitGTK does not.

With no font, WebKitGTK still draws the text, each letter from any font that has it, but the line gets
the height of a font it does not have: 0. So a link, a `<span>`, everything inline, is a box like
57.6 × 0 pixels:

- its box is empty, so `yantra_is_visible` answers 0, and `yantra_click` says "hidden";
- a driver's click on it, W3C's or a pointer action, lands on what lies behind it;
- a person's mouse goes through it too.

A `<button>` has a height of its own and works, so does a page that names an installed font.

## What yantra does about it

Nothing in `src/`: an element with no height is hidden, and a click that said otherwise would be a click
nobody can make. The cure is a font: install Noto or DejaVu, or name an installed family in
`~/.config/fontconfig/fonts.conf`:

```xml
<alias><family>serif</family><prefer><family>Liberation Serif</family></prefer></alias>
```

`scripts/e2e-local.sh webkit` gives its own session such a file, made from what `fc-match` finds. CI's
Ubuntu image does not need it: its rows pass there without.

To tell the two cases apart, ask the page:
`yantra_eval_str(s, "document.querySelector('a').getBoundingClientRect().height")`.
