# yantra

> **Sovereign UI automation** — browser + mobile, as a Cyrius library.

**yantra** (Sanskrit यन्त्र — *instrument, device, automation machine*) is a library that lets `.tcyr` test files drive browsers and mobile devices. It is **not** a test framework. `cyrius test` stays the runner. yantra just adds the verbs.

The refusal is of the *ecosystem pattern* (separate test framework, separate runner, separate CI path — Selenium/Playwright/Appium's shape), not of the *testing activity*. Your existing test runner is enough.

## What a test looks like

```cyrius
# tests/login_e2e.tcyr
include "lib/yantra.cyr"

fn test_login_redirects_to_dashboard() {
    var session = yantra_web_open("chromium");
    yantra_navigate(session, "https://example.com/login");
    yantra_type(session, "#username", "alice");
    yantra_type(session, "#password", "secret");
    yantra_click(session, "button[type=submit]");
    assert_streq(yantra_url(session), "https://example.com/dashboard", "redirect");
    yantra_close(session);
    return assert_summary();   # non-zero when an assertion failed
}

var exit_code = test_login_redirects_to_dashboard();
yantra_exit(exit_code);   # tears down any leaked session, then exits
```

Same assertions, same runner, same `cyrius test` invocation — yantra just gave the test the ability to drive the browser.

Mobile shape is identical:

```cyrius
var session = yantra_mobile_open("android", "com.example.app");
yantra_tap(session, "@id/login_button");
```

## Modules

- `src/main.cyr` — selector convention, the `Transport` trait every verb dispatches through ([ADR 0004](docs/adr/0004-transport-trait.md)), session layout, check modes
- `src/runtime.cyr` — structured errors, session registry (auto-teardown), tracing, retry
- `src/security.cyr` — sigil-verified TLS cert pins for remote WebDriver / Appium endpoints
- `src/web.cyr` — browser verbs, the auto-wait loop, the element-state verbs
- `src/mobile.cyr` — mobile verbs (Android via UiAutomator2; iOS via XCUITest, both through Appium)
- `src/protocol/cdp.cyr` — Chrome DevTools Protocol (WebSocket frames, page JS) and its `Transport` impl
- `src/protocol/webdriver.cyr` — W3C WebDriver (and Appium) over the stdlib `sandhi` HTTP client, and its `Transport` impl

## Status

**1.x — stable.** The public API is additive-only since 1.0.0
([ADR 0002](docs/adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md)). 1.2.0 made
auto-wait mean *actionable* (visible, stable, enabled, receives events) and added
`yantra_text` / `yantra_attr` / `yantra_is_visible` / `yantra_is_enabled`, for 50 verbs
([ADR 0003](docs/adr/0003-auto-wait-means-actionability.md)). All five planned backends **live**, each gated by its own CI e2e
job:
- **Chromium via CDP** (M1) — `yantra_web_open("chromium")`, with a Playwright
  parity benchmark.
- **Firefox / WebKit / Chrome / Safari via W3C WebDriver** (M2) —
  `yantra_web_open("firefox"/"webkit"/"chrome"/"safari")`, on the stdlib `sandhi` RPC layer.
- **iOS via Appium/XCUITest** (M4) — `yantra_mobile_open("ios", "<bundleId>")`
  + `yantra_tap` / `yantra_type` / `yantra_close`. **Live** (e2e in CI on an iOS
  simulator).
- **Android via Appium/UiAutomator2** (M3) — same API. **Live** (e2e in CI on an
  Android emulator).

**Resilience (M5):** auto-teardown of leaked sessions (`yantra_exit` /
`yantra_teardown_all`), a structured error surface (`yantra_last_error`),
retry-on-transient connects, and opt-in tracing spans (`yantra_trace_enable`).

Every backend's e2e suite runs live in CI; the current pass counts are in
[`docs/development/state.md`](docs/development/state.md). Runs on Linux x86_64
and **macOS arm64**.

**CI (M6):** the e2e suite runs against all five backends on every push/PR —
Chromium + chromedriver + Firefox + WebKit on Linux, Android on an emulator
(KVM), iOS on a macOS-runner simulator. Parity harnesses
(`scripts/parity-playwright.mjs`, `scripts/parity-appium.py`) produce the
Playwright / Appium comparison columns. See [the roadmap](docs/development/roadmap.md).

**Docs + examples (M7), security audit + sigil-verified cert pinning (M8)** are
done. On web, yantra beats Playwright on the client round trips (eval ~2.7×,
type ~5×) and the navigate+click+assert flow (~1.35×; since 1.2.0 both clicks run
the same actionability checks). Mobile is at parity with Appium, since both ride
the same Appium server. Start at [`docs/guides/`](docs/guides/).

**The thesis, with receipts:** [*Every other language draws the line before what
you can see. Cyrius draws it after.*](docs/articles/draw-the-line-after.md) — why
UI automation belongs in the language, and the numbers behind it.

## Build

`src/main.cyr` is the library (no `main()`); build the smoke program to
link-check it, and bundle with `cyrius distlib`.

```sh
cyrius lib sync --full                              # sync vendored lib/ to the pin (--full pulls transport libs)
cyrius build programs/smoke.cyr build/yantra-smoke  # link-check
cyrius test tests/yantra.tcyr                       # unit tests
cyrius bench tests/yantra.bcyr                       # micro-benchmarks
cyrius distlib                                      # → dist/yantra.cyr
```

**The optimized build** is your program's own switch, and yantra is optimized with it: run your tests with
`CYRIUS_RELEASE=1 cyrius test`, build a program with `cyrius build --release`, or put `release = true` under `[build]` in your
manifest (cyrius 6.8.8 and later; x86_64 Linux, Intel macOS and AGNOS).

## License

GPL-3.0-only.
