# 006 — safaridriver must launch Safari itself; Get Element Text differs; a bad selector is a "timeout"

Things about driving Safari that the code can't tell you. The first two were found while getting
`tests/e2e/safari-smoke.tcyr` green on ecb (macOS 27.2.1, Safari 27.2) for yantra 1.2.0, the others
on ach (macOS 13.7.8, Safari 18.6) for 1.3.5.

## An already-running Safari refuses automation

safaridriver does not attach to a Safari you started. It launches its own instance, as
`Safari … --automation`. If your own Safari is already open, a new session doesn't fail quickly.
Instead:

- `safaridriver` answers `/status` as ready, and `POST /session` hangs for 30 s, then returns
  500 `session not created`: "The session timed out while connecting to a Safari instance. The
  following asynchronous operation timed out: Request creation of a new automation session".
- safaridriver's own `--diagnose` log (`~/Library/Logs/com.apple.WebDriver/`) shows nothing
  between the request and the timeout.
- Only Safari's unified log names the cause:

  ```
  Safari[pid] [com.apple.Safari:Automation] Rejecting session (<uuid>): Safari was not launched for automation.
  ```

  Read it with `/usr/bin/log show --predicate 'process == "Safari"'`. In zsh, a bare `log`
  is a shell builtin and silently prints nothing.

Remote automation being enabled (`sudo safaridriver --enable`, or Safari → Settings → Developer →
"Allow remote automation") is necessary but not enough. **Quit Safari before a run.** It makes no
difference whether safaridriver is started from SSH or inside the GUI launchd domain.

The automation Safari stays open after the session is deleted (its window has the striped,
automation-only address bar). Close that pid when the run is over: on a developer's own Mac, it
isn't their browser.

The hosted macOS CI runner starts with Safari closed, so the `e2e-safari` job never meets this.

## Get Element Text is not the same across drivers

W3C Get Element Text (`GET …/element/{id}/text`) is meant to return the element's rendered text.
For `<p>x<br>y</p>`:

| driver | Get Element Text | the element's `innerText` |
|---|---|---|
| chromedriver 158 | `x\ny` | `x\ny` |
| safaridriver (Safari 27.2) | `xy` | `x\ny` |

So `yantra_text` on a **browser** WebDriver session reads `arguments[0].innerText` through W3C
execute: the same text CDP reads, from one definition, on every engine. Only **Appium**
sessions use the Get Element Text endpoint, because a native element has no `innerText`.
`wd_text` in `src/protocol/webdriver.cyr` makes that split.

## A selector that does not parse is answered with "timeout"

W3C's answer to a find whose selector the page refuses is 400 `invalid selector`. safaridriver
(Safari 18.6) says this, after about 3 ms, by `/element` and by `/elements`:

```
HTTP 408  {"value":{"error":"timeout","message":"","stacktrace":""}}
```

| find | safaridriver | the page's own parser |
|---|---|---|
| css `div[`, `a:nosuch`, `svg\|a`, empty | 408 `timeout` | `SyntaxError` |
| xpath `//div[`, `//a[nosuch()]` | 408 `timeout` | `SyntaxError` |
| xpath `//foo:bar` (an undeclared prefix) | 408 `timeout` | `NamespaceError` |
| xpath `count(//a)` (gives no elements) | 408 `timeout` | parses; `evaluate` for a node throws `TypeError` |
| css `#nothing`, xpath `//nothing` | 404 `no such element` | parses |

CI has a newer Safari. There the smoke's click on `div[` failed at once in earlier runs, and on
2026-12-25 it took over 2 s and then said "invalid selector". So its driver does not always answer the
same; the answers themselves were not recorded.

A real timeout has the same name, so the word alone can't end a wait. `wd_locate` in
`src/protocol/webdriver.cyr` asks the page after a "timeout": `document.querySelector` or
`document.createExpression`, with the selector as the script's argument. A `SyntaxError` or a
`NamespaceError` makes it a bad selector. Anything else is tried again until the deadline; so an
XPath that parses and gives no elements (`//a|1`) still waits 5 s on Safari and ends as `NO_ELEMENT`.

## Behind a locked screen no click lands

On ach, with the screen locked and the display off, a session opens and scripts, typing and finds
work, but the page is `hidden` (`document.visibilityState`), and a W3C click answers 200 and does
nothing. Twelve rows of the smoke then fail, each at a click that should have landed; CI's Safari job
passes them. Unlock the screen before a run.
