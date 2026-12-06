# 006 — safaridriver must launch Safari itself; drivers' Get Element Text disagree

Two things about driving Safari that the code can't tell you. Both were found while getting
`tests/e2e/safari-smoke.tcyr` green on ecb (macOS 27.2.1, Safari 27.2) for yantra 1.2.0.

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
