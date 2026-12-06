# Writing E2E tests with yantra

> Assumes you've done [Getting started](getting-started.md). This guide covers
> the things that make E2E tests *reliable*: auto-waiting, selector strategies,
> sharing a session across steps, structured errors, and teardown.

## Auto-waiting (the default)

Every action verb waits for the element to be actionable before operating —
Playwright's single biggest reliability win, copied deliberately. You do **not**
write `sleep`s:

```cyrius
var s = yantra_web_open("chromium");
yantra_navigate(s, url);          # waits for document.readyState
yantra_click(s, "#submit");       # waits until #submit is clickable, then clicks
yantra_type(s, "#name", "alice"); # waits until #name is typeable, then types
```

What each verb waits for (since 1.2.0;
[ADR 0003](../adr/0003-auto-wait-means-actionability.md)):

| Verb | Waits until the element is |
|------|----------------------------|
| `yantra_click`, `yantra_tap` | visible, stable (not animating), enabled, and not covered by another element |
| `yantra_type` | visible, enabled, and not read-only |
| `yantra_text`, `yantra_attr` | present |

On mobile, "visible" and "enabled" are Appium's `displayed` and `enabled`; there
is no stability or covered check.

The wait gives up after **5 seconds**, and the error says why:
- `YANTRA_ERR_NO_ELEMENT` — nothing matched the selector;
- `YANTRA_ERR_NOT_ACTIONABLE` — something matched but never became actionable.
  `yantra_last_error_str()` names the reason: `hidden`, `disabled`, `readonly`,
  `still moving`, or `covered by another element`.

When you genuinely want no-wait semantics (asserting something is *already*
absent, testing a race, clicking an element a user couldn't), use the explicit
opt-out:

- `yantra_click_now(session, selector)` — click without the actionability wait.
- `yantra_tap_now(session, selector)` — the mobile equivalent.

## Reading element state

Assert on what the page shows without writing JavaScript. These work on browser
and mobile sessions alike:

```cyrius
assert_streq(yantra_text(s, "#flash"), "Saved", "flash message");   # waits for #flash
assert_streq(yantra_attr(s, "#save", "aria-busy"), "false", "not busy");
assert(yantra_is_visible(s, "#spinner") == 0, "spinner gone");      # no wait
assert(yantra_is_enabled(s, "#submit") == 1, "submit enabled");     # no wait
```

- `yantra_text` returns the rendered text: `innerText` in a browser, the
  element's text on Appium.
- `yantra_attr` returns 0, with no error, when the attribute is absent.
- `yantra_is_visible` / `yantra_is_enabled` answer at once, without waiting.
  - `is_visible` of a selector that matches nothing is a plain 0.
  - `is_enabled` of one sets `YANTRA_ERR_NO_ELEMENT`.

Tune the open/connect retry (driver still starting, connection reset) with
`yantra_set_open_retry(attempts, backoff_ms)` (default 4 × 150ms linear backoff).

## Selectors

Selectors are plain strings. A small, kind-aware prefix scheme maps to the right
underlying strategy — the same string works across web and mobile where it makes
sense:

| Prefix | Strategy | Web | Mobile |
|--------|----------|-----|--------|
| `@id/<v>` | id | element id | Android resource-id |
| `~<v>` | accessibility id | — | iOS a11y label / Android content-desc |
| `/<xpath>` | xpath | xpath | xpath |
| `text:<v>` | text match | xpath `contains(text(), …)` | `-android uiautomator` |
| *(anything else)* | default | CSS selector | id |

Examples:

```cyrius
yantra_click(s, "#submit");            # CSS (web default)
yantra_click(s, "button[type=submit]"); # CSS
yantra_click(s, "/html/body/button");  # xpath
yantra_tap(m, "~Add");                 # iOS accessibility id / Android content-desc
yantra_tap(m, "@id/com.app:id/ok");    # Android resource-id
yantra_tap(m, "text:Settings");        # visible-text match
```

## Sharing a session across steps

A session handle is just an `i64`. Open once, thread it through every step, close
at the end — exactly like a Playwright `page` or an Appium `driver`:

```cyrius
fn test_checkout_flow() {
    var s = yantra_web_open("chrome");
    yantra_navigate(s, "https://shop.example/cart");
    yantra_click(s, "#checkout");
    yantra_type(s, "#card", "4242424242424242");
    yantra_click(s, "#pay");
    assert_streq(yantra_url(s), "https://shop.example/receipt", "reached receipt");
    yantra_close(s);
    return assert_summary();
}
```

Reading state mid-flow:

- `yantra_url(session)` — current URL.
- `yantra_eval_str(session, js)` / `yantra_eval_bool(session, js)` — evaluate JS
  in the page (web) and return a string / bool. Transport-agnostic.
- `yantra_mobile_source(session)` — the native UI hierarchy (UiAutomator2 XML /
  XCUITest source) for mobile sessions.

## Structured errors

Verbs return `0` on failure rather than aborting. After a `0`, ask what went
wrong:

- `yantra_last_error()` — a numeric code: `YANTRA_ERR_NULL`, `_BROWSER`,
  `_CONNECT`, `_SESSION`, `_NAV`, `_NO_ELEMENT`, `_ACTION`.
- `yantra_last_error_str()` — a human-readable message.

```cyrius
var s = yantra_web_open("firefox");
assert_nonnull(s, "open firefox session");
if (s == 0) {
    # e.g. geckodriver not running on :4444 — inspect the cause:
    #   yantra_last_error()      -> numeric code (YANTRA_ERR_CONNECT, …)
    #   yantra_last_error_str()  -> human-readable message
    return assert_summary();
}
```

Session IDs are opaque and internal state never leaks into these messages.

## Auto-teardown and resilience

The stdlib has no atexit hook, so yantra tracks open sessions in a registry and
gives you an explicit, leak-proof exit:

- `yantra_exit(code)` — close every open session, then exit. **Use this in place
  of `syscall(60, code)`** so a leaked browser/emulator is closed pass *or* fail.
- `yantra_teardown_all()` — close everything without exiting.
- `yantra_open_session_count()` — how many sessions are currently open.

```cyrius
var code = run_my_tests();
yantra_exit(code);
```

## Tracing

Wrap each action in a [sakshi](../development/state.md) span for a visible
timeline while debugging a flaky flow:

```cyrius
yantra_trace_enable(1);   # off by default; yantra_trace_enabled() reports state
```

## Running against the five backends

Your test body is backend-agnostic; only the opener changes. yantra's own e2e
suite ([`tests/e2e/`](../../tests/e2e/)) dogfoods this exact path against live
headless Chromium, chromedriver, geckodriver, WebKitWebDriver, an Android
emulator, and an iOS simulator — all gating in CI. Use those files as worked
references for each backend.

## Remote endpoints + cert pinning

By default yantra talks to a driver/Appium on `127.0.0.1` over plain HTTP. To
drive a **remote** Selenium grid or Appium cloud, set the host before opening:

```cyrius
yantra_web_set_host("grid.example.com");     # WebDriver browsers
yantra_mobile_set_host("appium.example.com"); # Appium
```

For HTTPS endpoints, pin the certificate by a **sigil-signed** SPKI hash — yantra
verifies the signature (so a tampered/substituted pin is rejected), switches the
endpoint to HTTPS, and enforces the pin on *every* request:

```cyrius
# spki_hex signed with your trusted Ed25519 key; ed_sig (64B) + ed_pk (32B).
if (yantra_web_set_tls_pin_ed25519(spki_hex, ed_sig, ed_pk) == 0) {
    # signature did not verify — yantra_last_error() == YANTRA_ERR_VERIFY
}
yantra_web_open("chrome");   # now drives https://grid.example.com:9515, pinned
```

There's a hybrid (Ed25519 + ML-DSA-65, post-quantum) variant
(`yantra_web_set_tls_pin_hybrid`) and the `yantra_mobile_set_tls_pin_*` pair.
Pinning applies to the WebDriver/Appium path only; `chromium`/CDP is localhost.

## See also

- [Migrating from Playwright](migrating-from-playwright.md)
- [Migrating from Appium](migrating-from-appium.md)
- [`docs/examples/`](../examples/) — runnable per-backend examples.
