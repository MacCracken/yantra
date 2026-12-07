# yantra — Roadmap

> Forward-facing plan from **1.0.0** onward. Shipped history lives in
> [`CHANGELOG.md`](../../CHANGELOG.md); live state in [`state.md`](state.md).
> This file is **what's next**, not what's done.

## Shipped (≤ 1.0.0)

1.0.0 is out. All five backends live and gating in CI — Chromium (CDP),
Chrome/Firefox/WebKit/Safari (W3C WebDriver), Android/iOS (Appium) — with
Playwright-style auto-waiting, auto-teardown + structured errors + retry, the CI
device matrix, docs + examples + migration guides, a security audit with
sigil-verified cert pinning, and published benchmarks (web ~3× vs Playwright;
mobile parity vs Appium). The 46-verb public API is **frozen**
([ADR 0002](../adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md)). Full milestone
history (M0–M8) is in the CHANGELOG.

## 1.x — next

Additive and non-breaking — the frozen surface only *grows* (new verbs are minor
bumps; nothing renamed or removed without a 2.0 conversation). Roughly in
priority order:

Shipped in 1.2.0 and struck here (git history keeps the text; CHANGELOG [1.2.0]):
- full actionability auto-waiting ([ADR 0003](../adr/0003-auto-wait-means-actionability.md));
- the Safari e2e (`tests/e2e/safari-smoke.tcyr`, the gating `e2e-safari` CI job);
- the element-state verbs `yantra_text` / `yantra_attr` / `yantra_is_visible` /
  `yantra_is_enabled`.

The 1.2.1 P(-1) sweep shipped too ([audit](../audit/2026-12-06-audit.md),
CHANGELOG [1.2.1]). Of the four items queued for it:
- the `text:` escaping and the CDP detach re-wait are fixed;
- the cheaper stability check was investigated and not taken
  ([ADR 0003](../adr/0003-auto-wait-means-actionability.md), 1.2.1 amendment);
- trusted CDP input moved to the decisions below.

### Decisions the 1.2.1 audit left for a minor
Each changes what an existing call does, so none is a patch repair.
- **Trusted input for CDP clicks.** CDP clicks are JS `click()`. The hit test makes them
  land only where a user's could, but they are untrusted events (`isTrusted` false),
  with no mousedown, pointer events or focus change. `Input.dispatchMouseEvent` at the
  checked centre gives real input, as Playwright and WebDriver do.
- **Refuse a plaintext remote endpoint** (audit A34). A non-loopback host with no TLS
  pin is driven over plain HTTP, silently. Refusing it, or allowing HTTPS without a
  pin, changes what `set_host` alone does.
- **Bind the signed pin to its endpoint** (audit A64). The signature covers only the
  SPKI hash. A descriptor carrying host, port and expiry changes the pin verbs.
- **Mobile `text:` is an exact match; web's is a substring** (audit A50). Pick one.

### Consumer-driven polish
The first downstream adopter (an AGNOS project leaving Playwright/Appium — owl /
agnoshi / tanur when its GUI lands) shapes the rest of 1.x: missing verbs, rough
edges, guide gaps. Hold this slot open rather than guessing.

## Post-1.0 / v2 candidates (unscheduled)

A real v2 scoping is a later conversation. Parked directions, biggest first:

- **Native mobile transport — own the layer below Appium.** The mobile analog of
  the web CDP win, and the *only* path to a real mobile speed advantage. Today's
  mobile parity is structural: yantra and Appium-Python both ride the same Appium
  server, so the device round trip dominates and neither wins on the clock
  (source: Android 224 vs 188 ms, iOS 455 vs 459 ms). Owning the transport end to
  end is where the numbers diverge:
  - **Direct on-device agent** — drive UiAutomator2-server / WDA directly over an
    adb/socket-forwarded channel, no Appium broker. Modest alone, the stepping stone.
  - **AgnosOS on jailbroken Android** — a yantra-native on-device agent (targeted
    hierarchy queries, input-layer injection, an owned wire format). The mobile CDP.
  - **Owned Android emulator image** — fork AOSP/QEMU with a baked-in agent over
    qemu-pipe/vsock; great for reproducible CI control.
  - **iOS note:** an owned *iOS emulator* is out of scope (Apple's stack is closed;
    Simulator is a macOS shim, not a VM). iOS stays owned-device + jailbreak + agent.

  These are device/OS programs, not library changes — they give yantra a transport
  to *own*. Principle: **benchmark only where you own the transport.**
- **Browser-BiDi** — the W3C successor to WebDriver (bidirectional, partial
  CDP-shape). Adopt as a new `protocol/` module when it matures; doesn't disturb
  the public surface.
- **Recorder / codegen** — generate `.tcyr` from a recorded session (Playwright
  Codegen analog).
- **Component testing mode** — framework-less component mount + act + assert
  against a Chromium snippet. In scope only as a pure library helper, never if it
  grows a framework.
- **Playwright-parity auto-download** — vendor-managed browser binaries. Probably
  belongs behind an `ark` flag, not inside yantra itself.

---

## cyrius 6.7.x language adoption — done in 1.2.0

All four items landed in 1.2.0 and are struck (git history keeps the text):
- `loop` / `break` replace the emulated breaks;
- if-expressions at the assign-in-both-branches sites;
- `YANTRA_ERR_*` is an enum, and the kind / flag / transport tags are `const`;
- the `Transport` trait ([ADR 0004](../adr/0004-transport-trait.md)).

## Repair after cyrius fixes (filed 2026-12-06, during 1.2.0)

Workarounds that 1.2.0 carries for cyrius 6.7.18 gaps. Undo each one in the release that
moves the pin to the cyrius version that fixes it, and strike the item here.

- **Each `impl Transport` back beside its protocol.** `cyrius lint` checks one module
  alone, and refuses an `impl` whose trait another module declares. So the trait, the
  session struct and both impls (CDP, WebDriver) share `src/protocol/transport.cyr`. Once
  lint accepts the cross-module shape:
  - move `impl Transport for YantraCdp` into `cdp.cyr`, and the `YantraWd` impl into
    `webdriver.cyr`;
  - move the trait and `YantraSession` to `main.cyr`;
  - drop `transport.cyr` from `[lib] modules` and from every include list (tests,
    `tests/e2e/`, `programs/`);
  - update ADR 0004 and the module notes in CLAUDE.md / state.md.

  cyrius `docs/development/issues/2026-12-06-lint-refuses-impl-of-a-sibling-module-trait.md`.
- **`_yantra_t` returns the dyn field directly.** cyrius refuses `return s.t;` for a
  `dyn` field, although its guide lists a field as a return source. So `_yantra_t`
  (`transport.cyr`) copies the field into a local first. Once fixed, write
  `return s.t;`.

  cyrius `docs/development/issues/2026-12-06-return-of-a-dyn-field-is-refused.md`.
- **The CDP read timeout (1.2.1).** lib/ws.cyr marks the connection closed when
  `SO_RCVTIMEO` expires, even between frames with no byte lost. So `_cdp_attach` sets the
  backstop to 30 s (`_CDP_RECV_TIMEOUT_S`) rather than a per-command budget. Once ws can
  time out without breaking the stream:
  - give each command its own deadline in `_cdp_await`;
  - drop the 30 s backstop to a stall guard.

  cyrius `docs/development/issues/2026-12-06-ws-read-timeout-between-frames-closes-the-connection.md`.
- **sandhi RPC options (1.2.1).** sandhi's `sandhi_wd_*` / `sandhi_rpc_call` take no request
  options, so webdriver.cyr builds its W3C requests on `sandhi_http_*_opts_a` itself. The
  session DELETE still has no time limit (sandhi has no DELETE with options) and no
  connection is reused. Once sandhi takes options on its RPC calls (or an endpoint-keyed
  default):
  - route `wd_close` through them, with a budget;
  - consider going back to the `sandhi_wd_*` verbs;
  - register a pool (audit A74).

  cyrius `docs/development/issues/2026-12-06-sandhi-rpc-calls-take-no-options.md`.
