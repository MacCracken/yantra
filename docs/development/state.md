# yantra — Current State

> Refreshed every release. CLAUDE.md is preferences/process/procedures
> (durable); this file is **state** (volatile). Add release-hook wiring
> when the repo's release workflow lands.

## Version

**1.3.7** — 2027-01-01. Pin cyrius 6.8.8; the source is 1.3.5's. A test does the same work in 67 to 72 % of the
instructions, and in 41 to 46 % as an optimized build (`CYRIUS_RELEASE=1`), which CI tests too
([the table](#137-what-a-call-costs-the-test)). E2E on Arch Linux, plain and optimized: Chromium 159 (CDP) 126/126,
chromedriver 101/101, Firefox 162 104/104, WebKitGTK 2.54.6 101/101, Android 11/11 (android-36 emulator); iOS and Safari
in CI. Before it:

**1.3.6** — 2026-12-29. Pin cyrius 6.8.6; the source is 1.3.5's. `scripts/e2e-local.sh` runs the live tests of one Linux
machine. On WebKitGTK without the Noto or DejaVu fonts a link is 0 pixels high and yantra calls it hidden, rightly
([architecture 009](../architecture/009-webkitgtk-finds-no-font-without-noto-or-dejavu.md)); the script gives WebKit a font list.
E2E on Arch Linux: Chromium 159 (CDP) 126/126, chromedriver 101/101, Firefox 162 104/104, WebKitGTK 2.54.6 101/101; the other
backends in CI. Before it:

**1.3.5** — 2026-12-25. Pin cyrius 6.8.3. Where the clock cannot be read (a seccomp filter that refuses
`clock_gettime`) yantra's four waits end: the element wait, the retry of a failed action, the load wait of a CDP
navigation, and the wait for a CDP reply. They measure their limits by the time yantra has waited, one count for the
process, so there a wait lasts longer than its limit (CHANGELOG lists what stays different). On Safari a selector that
does not parse fails at once: its driver says "timeout" for one, so the page is asked (architecture 006). The pin adds
riscv64 Linux: the offline suite passes on the riscv64 board (rv). E2E: Chromium 141 (CDP) 126/126 on ecb, Firefox 161
104/104 on pi, Safari 18.6 85/97 on ach behind a locked screen (no click lands there); the other backends in CI. Before it:

**1.3.4** — 2026-12-23. Pin cyrius 6.8.0. The rest of what 1.3.3 began: an `alloc_reset()` empties the session
registry however much heap the program had used (past the heap's first region, 256 MB or 16 MB on Windows, the reset
went unseen and `yantra_exit` crashed), and a refused open's reason (`wd_last_fail_msg`) is static text. No global of
yantra holds heap memory now, except the registry's slot array on cx and agnos, which is taken anew after each reset.
E2E: Chrome 158 (CDP) 126/126 on ecb, Firefox 161 104/104 on pi; the other backends in CI. Before it:

**1.3.3** — 2026-12-22. Pin cyrius 6.8.0. What yantra keeps survives the program's own `alloc_reset()` and
`alloc_push` scopes (page scripts, session arenas, hosts, TLS pins); a WebDriver close is bounded and goes out under
the session's own pin; a CDP command waits by time alone and a late reply leaves the session open; wrapped links,
the verb after a dialog and half-character text are right. The four "Repair after cyrius fixes" workarounds are
undone (`src/protocol/transport.cyr` is gone). E2E: Chromium 141 (CDP) 126/126 on ecb, Firefox 161 104/104 on pi;
the other backends in CI. Open upstream: after `alloc_reset()` a later TLS session crashes in sandhi. See CHANGELOG.
Before it:

**1.3.2** — 2026-12-20. `yantra_exit` ends the process (`sys_exit_group`): on agnos it returned, and with a thread started
it ended only the caller. Pin cyrius 6.7.24. Before it:

**1.3.1** — 2026-12-12. An `alloc_reset()` empties the session registry (its array off the reset heap; a reset
forgets it). Pin cyrius 6.7.19. Before it:

**1.3.0** — 2026-12-06. Pin unchanged (cyrius 6.7.18). The four decisions the 1.2.1 audit left
for a minor.
- **CDP clicks are real input** (ADR 0003, 1.3.0 amendment): `yantra_click` sends
  `Input.dispatchMouseEvent` at the checked centre (trusted events, mousedown first, focus
  moves); `click_now` keeps the JS `click()`. The click stays 33.3 ms.
- **Remote endpoints need TLS** (ADR 0005): plain HTTP to a host other than a 127.x.x.x literal
  or `localhost` (dialled as 127.0.0.1) fails at open unless `allow_plaintext(1)`; `set_tls(1)` gives HTTPS against the system's CAs; bound pins
  name host, port and expiry. Verbs 50 → 58.
- **`text:` is a substring match everywhere** (ADR 0006): mobile moves from exact to
  `textContains` / `CONTAINS`.
- **E2E:** Chromium (CDP) 100/100 and chromedriver 83/83 locally (Chromium 158); iOS 17/17 and
  Safari 83/83 on ecb. Firefox, WebKit and Android in CI. See CHANGELOG.

**1.2.1** — 2026-12-06. Pin unchanged (cyrius 6.7.18). The P(-1) sweep
([audit](../audit/2026-12-06-audit.md)): 94 findings; 74 fixed, 6 partly, 1 mitigated, 13
deferred or won't-fix, each with its reason.
- **Selectors work on every web backend:** CDP understood only CSS (`/xpath`, `text:`, `@id/`
  never matched there). WebDriver's `text:` broke on quotes, and its `@id/` used a strategy
  W3C lacks. iOS `text:` is a predicate.
- **Fail fast, re-wait, report why:**
  - a dead session or an invalid selector ends a wait at once (CONNECT / ACTION);
  - an op that fails because the page changed waits again;
  - open failures say CONNECT vs SESSION, with the driver's reason.
- **CDP:**
  - JS dialogs are dismissed;
  - each session opens its own page;
  - a failed navigation returns 0;
  - typing works with React's value tracker and with contenteditable.
- **WebDriver:**
  - every call is bounded (timeouts), capped (16 MiB for source, scripts, text) and pinned;
  - type replaces the value, attr is getAttribute and eval_bool counts truthiness, as on CDP.
- **Memory:** each session's commands run in an arena reset per command. Heap left per CDP
  click is 9.6 KB → 164 B; per WebDriver click 808 KB → 1.5 KB.
- **CDP open:** `yantra_web_open("chromium")` takes ~24 ms. Through 1.2.0 it took 5.3 s,
  because Chromium's DevTools HTTP server keeps the connection open after its reply.
- **Review:** a one-round adversarial review of the diff raised 17 issues; 16 were confirmed and
  fixed, 1 was refuted.
- **E2E:** Chromium (CDP) 93/93 and chromedriver 78/78 locally (Chromium 158). On ecb: iOS
  16/16 (iPhone 17 / iOS 26.5, headless) and Safari 78/78 (Safari 27.2). Firefox, WebKit and
  Android in CI. See CHANGELOG.

**1.2.0** — 2026-12-06. Pin unchanged (cyrius 6.7.18). The roadmap release.
- **Auto-wait is actionability** (ADR 0003): click / tap wait for visible, stable, enabled and
  receives-events; type for visible, enabled, editable; a 5 s monotonic deadline. A wait that
  runs out reports NO_ELEMENT or the new `YANTRA_ERR_NOT_ACTIONABLE` (9), with the reason.
- **Verbs 46 → 50:** `yantra_text`, `yantra_attr`, `yantra_is_visible`, `yantra_is_enabled`.
- **Transport trait** (ADR 0004): every verb dispatches through the session's `dyn Transport`.
  The trait and both impls live in the new `src/protocol/transport.cyr`, a workaround for a
  cyrius lint gap.
- **WebDriver / Appium string values are decoded** (bayan): `eval_str`, `url`, `mobile_source`
  returned the raw JSON token through 1.1.0.
- **6.7.x syntax:** `YANTRA_ERR_*` is `enum YantraError`; the kind / flag / transport tags are
  `const`; `loop` / `break` throughout.
- **E2E:** Chromium (CDP) 48/48 and chromedriver 44/44 locally (Chromium 158). iOS 11/11 and
  **Safari 44/44** live on ecb (iPhone 17 / iOS 26.5, Xcode 27.2, Appium 3.5.0; Safari 27.2,
  Safari's first green run). Firefox, WebKit and Android in CI. See CHANGELOG.

**1.1.0** — 2026-12-06. **Toolchain → Cyrius 6.7.18** (from 6.7.9). No library source change
beyond `yantra_version()`.
- **Folds:** bayan 1.11.1, sandhi 1.13.7, sigil 3.13.15, sakshi 2.5.10 (`cyrius.lock` 113 rows).
- **Bundle:** `dist/yantra.deps` is still 12 leaves. Apart from the version, `dist/yantra.cyr`
  is byte-identical to 1.0.11's.
- **E2E:** Chromium 11/11, WebDriver 9/9 (local headless Chromium 158). See CHANGELOG.

**1.0.11** — 2026-10-11. **Toolchain → Cyrius 6.7.9** (from 6.7.5).
- **Windows TCP_NODELAY:** `_cdp_set_nodelay` is the stdlib `sock_set_nodelay(fd, 1)`, which
  takes ws2_32 `setsockopt` on Windows. The raw `sys_setsockopt` it used is a -38 stub there, so
  the CDP socket never had NODELAY on Windows (`tests/cdp_nodelay.tcyr` now reads it back).
- **Bundle:** `dist/yantra.deps` is 12 leaves (`syscalls` drops out).
- **E2E:** Chromium 11/11, WebDriver 9/9. See CHANGELOG.

**1.0.10** — 2026-10-11. Pin unchanged (cyrius 6.7.5); no library code changed.
- **Include lists:** the nine tests and `programs/benchmarks.cyr` that included
  `src/web.cyr` / `src/mobile.cyr` without `src/security.cyr` now include it, so their builds
  no longer warn `undefined function 'yantra_tls_pin_verify_*'` (filed by cyrius).
- **CI:** `scripts/ci/no-undefined-fns.sh` builds all 19 test and program files and fails on
  an `undefined function` warning. See CHANGELOG.

**1.0.9** — 2026-10-08. **Toolchain → Cyrius 6.7.5** (from 6.6.18), the W2 stdlib wave.
- **Open retry and Windows sleep:** `_yantra_sleep_ms` is the stdlib `sleep_ms`, so a
  negative open-retry backoff no longer hangs in `poll` and the auto-wait sleeps really sleep
  on Windows (`tests/open_retry_backoff.tcyr`).
- **CDP close:** `cdp_close` closes the CDP socket once (`tests/cdp_close_once.tcyr`).
- **Cleanups:** the six deprecated `json_v_obj_get` calls are gone, and so is
  `_cdp_set_nodelay`'s agnos arm.
- **Bundle:** `dist/yantra.deps` is 14 leaves.
- **E2E:** Chromium 11/11. See CHANGELOG.

**1.0.8** — 2026-10-06. **Toolchain → Cyrius 6.6.18** (from 6.6.11), the sibling
regeneration wave: `dist/yantra.deps` is 23 compile-verified leaves (was 28) and
`dist/yantra.cyr` opens with a `# Requires` block, so `include "dist/yantra.cyr"` alone compiles
(`tests/yantra_raw_include.tcyr`, built `--no-deps` in CI). `tests/cdp_http_short_send.tcyr`'s
seccomp filter also answers `sendto()`, which cyrius 6.6.16 uses for socket sends. See CHANGELOG.

**1.0.7** — 2026-09-30. **Toolchain → Cyrius 6.6.11** (from 6.6.9), which re-vendors the
CYRIUS-2026-0011-fixed WebSocket reader the CDP backend uses (`cyrius.lock` regenerated). Also
`_cdp_set_nodelay` uses the stdlib `sys_setsockopt` with a stack cell: no raw syscall 54 and
no leaked `alloc(4)` per connect (`tests/cdp_nodelay.tcyr`), and no agnos `SYS_UDP_UNBIND` (54) on every CDP connect. Chromium e2e 11/11. See CHANGELOG.

**1.0.6** — 2026-09-28. **Toolchain → Cyrius 6.6.9** (from 6.6.2), plus the CDP discovery request
is sent whole or not at all (`sock_send_all`; `tests/cdp_http_short_send.tcyr`) and the CDP transport's
allocations are checked. See CHANGELOG.

**1.0.3** — 2026-08-19. **Toolchain refresh — Cyrius 6.5.29** (from 6.5.1), plus
a `cyrius.cyml` cleanup. Comments had accumulated inside the manifest's arrays,
and a bracketed token in one of them truncated `stdlib = [...]` — cyrius parsed
17 of the 27 declared leaves, dropping the whole transport chain
(`net`/`ws`/`bayan`/`sandhi`/`tls`/`dynlib`/`fdlopen`/`mmap`/`sakshi`/`sigil`).
That is why plain `cyrius lib sync` skipped the transports (recorded below since
1.0.1 as a wrapper quirk — it was not one) and why `cyrius distlib` failed on the
new pin once its bundle self-check began prepending the declared list; the bundle
itself was always correct. `cyrius.cyml` is now a manifest again — both arrays
comment-free, and the version ledger and milestone narrative that had accumulated
in its header moved to the docs that own that material (111 → 61 lines). Plain
`cyrius lib sync` covers all ten transports again (54 files); CI keeps `--full`
as belt-and-braces. Also fixed: **`yantra_version()` still returned `"1.0.1"`**
through the 1.0.2 release — the constant was never bumped with `VERSION`. Bundled
libs advanced with the snapshot: **sandhi 1.9.7 → 1.9.10**, **sigil 3.12.1 →
3.12.9**, **sakshi 2.4.7 → 2.4.10**, **bayan 1.3.0 → 1.4.2**; smoke-build static
data dropped 13,407,072 → 796,384 bytes (~16.8×). CI lint/fmt now cover every
`.cyr` under `src/` and `programs/` (the old `src/*.cyr` glob skipped
`src/protocol/`). No public-API changes; all five backends unchanged (frozen
surface, [ADR 0002](../adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md)). All
green offline on the new pin: smoke + `CYRIUS_DCE=1` release-parity build, unit
2/2, M5 14/14, M8 21/21 (37 total), lint 0 warnings, fmt clean, bench 1/1, fuzz
builds, six/six e2e link-clean, distlib → v1.0.3 (1565 lines, 27 leaves). Live
e2e (all five backends) validates in CI.

**1.0.2** — 2026-07-29. **CDP JSON parse repair + pin 6.4.64 → 6.5.1.** bayan
1.3.0 renamed the cstr+len JSON entry point (`json_v_parse_str` → `json_v_parse_buf`;
`_str` is a reserved overload-dispatch suffix), and `src/protocol/cdp.cyr` called
the old name at two sites. Pin moved to 6.5.1 because `lib sync` resolves from the
*pinned* snapshot and bayan 1.3.0 first ships there.

**1.0.1** — 2026-07-17. **Toolchain refresh — Cyrius 6.4.64** (from 6.2.15). No
yantra source changes beyond the `yantra_version()` constant; public API and all
five backends unchanged (frozen surface, [ADR 0002](../adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md)).
Bundled libs advanced with the snapshot: **sandhi 1.6.3 → 1.9.0**, **sigil
3.8.0 → 3.12.0**, **sakshi 2.3.0 → 2.4.6**, **bayan 1.0.1 → 1.1.0**.
**CI/release lib-sync switched to `cyrius lib sync --full`**: on the 6.4.x wrapper
the plain (non-`--full`) sync narrowed to a core-stdlib subset (35 files) and
stopped copying the transport/composite libs yantra's include chain needs
(`net`/`ws`/`tls`/`sandhi`/`sigil`/`sakshi`/`bayan`/`dynlib`/`fdlopen`/`mmap`,
all declared in `[deps] stdlib`) — a fresh clone (vendored `lib/` is gitignored)
would otherwise fail the smoke build with `cannot open include file:
lib/sandhi.cyr` (same class of fresh-sync break as the 0.6.3 base64/json fold).
All green offline on the new pin: smoke + `CYRIUS_DCE=1` release-parity build,
unit 2/2, M5 14/14, M8 21/21, lint 0 warnings, fmt clean, distlib → v1.0.1. Live
e2e (all five backends) validates in CI.

**1.0.0** — 2026-06-16. **Stable.** All five backends live + gating, auto-waiting,
resilience (M5), CI matrix (M6), docs/examples (M7), security audit + sigil cert
pinning (M8), published benchmarks (web ~3× / mobile parity), 46-verb public API
frozen ([ADR 0002](../adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md)), knife
article shipped (`docs/articles/draw-the-line-after.md`). No code change from
0.9.0 — the stability tag on the frozen surface + the article. Forward plan
(1.x): [roadmap.md](roadmap.md).

**0.9.0** — 2026-06-16. **Public API freeze for a clean 1.0.0.** The 46 public
`yantra_*` verbs are frozen as the 1.0.0 surface — no new verbs / signature
changes / renames / removals until 1.0.0 (bug fixes, internal refactors, docs,
pin bumps only). [ADR 0002](../adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md)
enumerates the frozen surface. No code changes (freeze + docs pass; README
example moved to the `yantra_exit` idiom). **Remaining for 1.0.0: the knife
article.** All five backends live; M5–M8 done; web + mobile parity published.

**0.8.3** — 2026-06-16. **Mobile parity numbers landed; toolchain → 6.2.15.** The
v1.0 "published benchmark comparison" criterion is met: Android + iOS
yantra-vs-Appium numbers measured and published (Benchmarks section). New
`programs/benchmarks-mobile.cyr` (`android`|`ios`). On the clean read round trip
(`source`), yantra is at **parity** with Appium-Python (Android 224 vs 188 ms,
iOS 455 vs 459 ms) — both ride the same Appium server, so mobile's win is
structural, not raw speed (web is ~3× via CDP). Pin 6.2.12 → **6.2.15** carries
the two arm64-macOS stdlib fixes found here (monotonic clock + `lib/bench.cyr`
measurement); `cyrius bench` works on macOS now. Bundled **sigil 3.7.14 → 3.8.0**.
No public-API changes. All green (smoke/unit/m5/m8/lint/fmt/distlib).

**0.8.2** — 2026-06-16. **M8 complete — F-2 endpoint cert auth wired end-to-end.**
Remote-host support (`yantra_web_set_host` / `yantra_mobile_set_host`, default
127.0.0.1) + sigil-verified HTTPS cert pinning
(`yantra_web_set_tls_pin_ed25519`/`_hybrid` + mobile equivalents): verify a
sigil-signed SPKI pin → switch endpoint to HTTPS → register via sandhi 1.6.3's
`sandhi_rpc_set_default_tls_policy` so every per-action call enforces it. Only
the WebDriver/Appium path; chromium/CDP stays localhost. Localhost sessions
byte-identical (default `http://127.0.0.1:<port>`). `tests/m8.tcyr` **21/21**
(base-URL construction + sandhi registry roundtrip). All green (smoke/unit/m5/m8/
lint/fmt/distlib). M8 audit `docs/audit/2026-06-15-audit.md` fully closed.

**0.8.1** — 2026-06-15. **Toolchain → Cyrius 6.2.12** (from 6.2.11); bundled
**sandhi 1.6.2 → 1.6.3**, **sigil 3.7.13 → 3.7.14**. sandhi 1.6.3 adds an
endpoint-keyed default TLS-policy registry (`sandhi_rpc_set_default_tls_policy`),
**resolving the M8 F-2 sandhi blocker** (per-action `sandhi_wd_*`/`sandhi_ap_*`
calls now carry a registered pin/mTLS/trust-store policy); the filed sandhi issue
is archived. M8 F-2's remaining work is now purely yantra-side: remote-host
support + registering the sigil-verified pin on the connect path. No yantra
source/API changes. All green on the new pin (smoke/unit/m5/m8/lint/fmt/distlib).

**0.8.0** — 2026-06-15. **M8 — security hardening (first pass).** Audit filed
(`docs/audit/2026-06-15-audit.md`): no-shell-out + error-surface verified clean.
**F-1 fixed** — the CDP JSON escaper now escapes the full C0 control range
(`\u00XX`), closing an invalid-JSON / ANSI-injection gap (and a latent
all-control-byte buffer overflow, buffers now 6×). **F-2 (verification half)** —
new `src/security.cyr` `yantra_tls_pin_verify_ed25519`/`_hybrid` verify a
sigil-signed SPKI cert-pin → a `sandhi_tls_policy_new_pinned`; sigil now in
`[deps]`/`[lib]`. End-to-end pinning is gated on a sandhi RPC TLS-policy hook
(sandhi issue `2026-06-15-yantra-sandhi-wd-rpc-no-tls-policy`) + remote-host support.
New `tests/m8.tcyr` (14/14); CI now also gates `m5.tcyr` + `m8.tcyr`. Pin stays
**6.2.11**.

**0.7.0** — 2026-06-15. **M7 — docs + examples**, plus the post-6.2.11 transport
cleanup. No public-API changes; all five backends unchanged. New
`docs/guides/` (getting-started, writing-e2e-tests, migrating-from-playwright,
migrating-from-appium, + index) and a runnable example per backend
(`examples/web-consumer/login.tcyr`, `examples/mobile-consumer/android.tcyr` /
`ios.tcyr`); `docs/examples/README.md` refreshed to "all five live". Dropped the
0.6.2 macOS blocking-connect workaround in `wd_connect_timeout` now that bundled
**sandhi 1.6.2** Darwin-ported the connect/timeout paths (cyrius issue
`2026-06-06-sandhi-nonblocking-connect-not-darwin-ported` resolved) — proper
`connect_ms`/`read_ms`/`total_ms` restored on macOS. Pin stays **6.2.11**.

**0.6.3** — 2026-06-15. **Toolchain refresh — Cyrius 6.2.11** (from 6.0.66). No
yantra source changes; the public API and all five backends are unchanged. The
bundled stdlib libs yantra rides on advanced with the snapshot: **sandhi
1.4.1 → 1.6.2** (WebDriver/Appium RPC), **sigil 3.6.4 → 3.7.13** (cert
verification, still M8-forward-looking), **sakshi 2.2.6 → 2.3.0** (tracing).
**`base64.cyr` + `json.cyr` were folded into the new `bayan.cyr` bundle (v1.0.1;
also csv/u128/bigint/toml/cyml)** — every include + the `[deps] stdlib` list now
go through `bayan` (it re-exports the unprefixed `base64_encode`/`json_v_*`, so
no call sites changed). That removal is what broke CI (`cannot open include
file: lib/base64.cyr`): a fresh `cyrius lib sync` no longer ships those files,
and `lib sync` doesn't prune stale local copies that had masked it. Verified on
the new pin against a **freshly re-synced `lib/`**: smoke + benchmark builds,
unit 2/2, M5 14/14, all six e2e compile/link clean (live-connect only in CI),
lint 0, fmt clean, `distlib` → `dist/yantra.cyr` v0.6.3.

**0.6.2** — 2026-06-04. **M6 — CI device matrix + parity harnesses.** yantra's
e2e suite **gates green against all five backends on every push/PR**: Chromium
(CDP) + chromedriver, **Firefox** (geckodriver), **WebKit** (WebKitWebDriver under
Xvfb), **Android** (`android-emulator-runner`, api-34/google_apis/x86_64 + Appium),
and **iOS** (`macos-latest` + Appium/XCUITest, **4/4** on the hosted runner). New
`scripts/parity-appium.py` (mobile parity, mirrors the web `parity-playwright.mjs`);
bench-history CSV uploaded as a CI artifact. New e2e: `tests/e2e/firefox-smoke.tcyr`,
`webkit-smoke.tcyr`. **Pin → 6.0.66** (cross-platform floor); `setup-cyrius`
installs via the canonical OS-aware `scripts/install.sh`.

The macOS/iOS path was a deep chain of toolchain + Appium fixes (all now resolved):
**6.0.63** fixed the arm64-macOS `GETDENTS64` dir-walk bug (broke `cyrius lib
sync`); **6.0.66** fixed two `cbt` bugs behind the iOS-runner `exit 127` (`cyrius
test` routed the arm64 binary through an absent `/usr/bin/qemu-aarch64`, and never
ad-hoc codesigned it). yantra-side: `_yantra_sleep_ms` now uses `poll` not raw
`syscall(35)` (which is `unlinkat`, not nanosleep, on aarch64-macho); and
`wd_connect_timeout` forces sandhi's **blocking** connect (`connect_ms=0`, no
`total_ms`) to dodge sandhi's Linux-only non-blocking-connect constants on Darwin
(cyrius issue `2026-06-06-sandhi-nonblocking-connect-not-darwin-ported`). The iOS
CI job pins **Xcode 16.4 + iOS 18.x** (matched generation), boots headless,
prebuilds WebDriverAgent (`download-wda`), and uses `appium:noReset` +
`usePreinstalledWDA` (new yantra verbs `set_ios_udid`/`set_ios_headless`/
`set_ios_wda_launch_timeout`/`set_no_reset`/`set_ios_prebuilt_wda`). It was briefly
soft-gated, now gating (architecture 005). WebKit is gating too (architecture 004).

**0.6.1** — 2026-06-04. **M3 — Android Appium backend now LIVE.**
`tests/e2e/android-appium-smoke.tcyr` passes **4/4** against a live android-34 /
google_apis x86_64 emulator (Appium 3.x + uiautomator2, KVM): open
`com.android.settings` → page source → tap first clickable → close. Fix: Android
caps set `appium:skipDeviceInitialization` to bypass the `io.appium.settings`
helper, which fails to register on stock emulator images (architecture
[003](../architecture/003-android-skip-device-initialization.md)). **All five
backends are now live** (web 4 + mobile 2). No code change beyond the two added
Android caps; the e2e was already correct.

**0.6.0** — 2026-06-04. **M5 — auto-teardown + resilience.** Session registry +
`yantra_teardown_all()` / `yantra_exit(code)` (leaked browsers/emulators closed
on exit); structured errors (`yantra_last_error()` / `_str()` + codes);
retry-on-transient open (`yantra_set_open_retry`); sakshi tracing spans
(`yantra_trace_enable`). New `src/runtime.cyr`. Verified: M5 offline 14/14, web
11/11 + 9/9, iOS 4/4. Pin held at **6.0.59** (6.0.60 is Linux-only; 6.0.59 is the
cross-platform floor).

**0.5.0** — 2026-06-04. **M4 — iOS Appium/XCUITest backend is LIVE.**
`yantra_mobile_open("ios", …)` drives a real iOS 26.5 simulator over Appium;
`tests/e2e/ios-appium-smoke.tcyr` passes **4/4** (open → source → tap native cell
→ close). Toolchain pin → **6.0.59**, which ports `lib/net.cyr` to Darwin —
**resolving** the 0.4.1 macOS-networking blocker (all yantra networking now works
on macOS arm64). All five planned backends implemented; web + iOS verified live.

**0.4.1** — 2026-06-04. Adds a **Safari** web target (`yantra_web_open("safari")`,
Apple safaridriver), **iOS simulator targeting** (`yantra_mobile_set_ios_device`),
and the **M4 iOS scaffold**. First cross-platform build validation on macOS arm64.
(M4-live was blocked on a cyrius `net.cyr` Darwin-socket bug — resolved in 0.5.0.)

**0.4.0** — 2026-06-03. Migrates **M2 WebDriver onto the stdlib `sandhi` RPC
layer** (`sandhi_wd_*`; sandhi 1.4.1's close-path fix landed) and adds the **M3
Android Appium backend** (`src/mobile.cyr`, on `sandhi_wd_*`/`sandhi_ap_*`).
Toolchain pin → 6.0.57.

**0.3.0** — 2026-06-03. Adds the **M2 WebDriver backend** (Firefox / WebKit /
Chrome via W3C WebDriver) on top of M1 (Chromium/CDP). Toolchain pin → 6.0.55.

**0.2.1** — 2026-06-03. First release on the Cyrius 6.0.x toolchain: modernized
build/CI/release pipeline, benchmark system, and the **M1 Chromium/CDP backend**
(yantra's first live browser-automation backend).

**0.1.0** — scaffolded 2026-04-23 via `cyrius init yantra` (released). Module
skeletons + session / selector / action primitives. Browser and mobile
backends stubbed pending transport-layer depth.

## Toolchain

- **Cyrius pin**: `6.8.8` (in `cyrius.cyml [package].cyrius`) — 1.3.7, from 6.8.6 (1.3.6), 6.8.3 (1.3.5), 6.8.0 (1.3.3), 6.7.24 (1.3.2), 6.7.19 (1.3.1), 6.7.18 (1.1.0), 6.7.9 (1.0.11), 6.7.5 (1.0.9), 6.6.18 (1.0.8), 6.6.11 (1.0.7),
  6.6.9 (1.0.6), 6.5.29 (1.0.3) and 6.5.1 (1.0.2), which came off the 6.2.x line in 1.0.1 (from 6.2.15). Earlier: refreshed off the 6.0.x line in
  0.6.3 (6.2.11), then 6.2.12 (0.8.1) → 6.2.15 (0.8.3, which added the arm64-macOS
  monotonic-clock + `lib/bench.cyr` fixes found by yantra).
  Carries forward
  the 6.0.59 Darwin `net.cyr` port and
  the 6.0.66 `cbt` macOS fixes; ships all platforms (x86_64/aarch64 ×
  linux/macos + windows), so it stays the cross-platform floor. Build/test/lint/
  fmt/distlib verified green on it. Vendored `lib/` is gitignored and
  materialized with **`cyrius lib sync --full`**. *Corrected in 1.0.3:* plain
  (non-`--full`) sync skipped the transport/composite libs
  (`net`/`ws`/`tls`/`sandhi`/`sigil`/`sakshi`/`bayan`/`dynlib`/`fdlopen`/`mmap`)
  because the manifest's `stdlib` array was truncated by a comment inside it, so
  only 17 of 27 declared leaves reached the wrapper — not a wrapper quirk. With
  the arrays cleaned up, plain sync vendors 54 files and covers all ten
  transports. CI/release sync steps still pass `--full` (whole snapshot) as
  belt-and-braces; dropping it is a separate, separately-verified change. *Toolchain history (6.0.x):* **6.0.63**
  fixed the
  arm64-macOS `GETDENTS64` bug (`61` untranslated → `EBADF`) that made `cyrius lib
  sync` report `snapshot lib not found` on a populated dir (the earlier `cp`/cache
  theories were red herrings — cyrius simply couldn't enumerate the directory on
  arm64 macOS). **6.0.65** makes `chrono.sleep_ms` portable via `poll` (+ thread
  fixes). The iOS-runner `exit 127` was a separate cyrius `cbt` bug (`cyrius test`
  ran the compiled arm64 binary via `/usr/bin/qemu-aarch64`, absent on a native
  Apple-Silicon host, and never ad-hoc codesigned it), **fixed in 6.0.66** (cyrius
  issue `2026-06-05-macos-cyrius-test-run-binary-qemu-aarch64-unsigned`) —
  confirmed: iOS CI is now 4/4 green. `setup-cyrius` installs solely via the
  canonical `scripts/install.sh`; the temporary "Ensure toolchain complete"
  repair/diagnostic step was removed once macOS CI went green (lib-snapshot cyrius
  issue archived). The last known macOS gap — sandhi's non-blocking connect +
  `SO_RCVTIMEO` using Linux-only socket constants (cyrius issue
  `2026-06-06-sandhi-nonblocking-connect-not-darwin-ported`) — is **resolved** by
  the 6.2.11 bump: bundled **sandhi 1.6.2** Darwin-ported both paths (via cyrius
  6.2.10's `net_connect_nb`). yantra's blocking-connect workaround in
  `wd_connect_timeout` was dropped post-0.6.3 (proper connect/recv timeouts
  restored — see Unreleased). No known toolchain gaps remain.
- **Bundled sandhi**: 1.14.16 (carries the `Connection: close` Content-Length
  framing fix the M2 WebDriver backend depends on, and request options on GET,
  POST and DELETE, which carry each session's time limits and TLS pin).
- **sigil requires** `thread.cyr` + `thread_local.cyr` included before
  it. Both are listed in `cyrius.cyml [deps] stdlib`; sigil 3.16.4's own `# Requires`
  block also includes both. yantra **now includes
  sigil** (M8) via `src/security.cyr` for the sigil-verified cert-pin gate — so
  this ordering is a current constraint (the `[lib]` bundle and `programs/smoke.cyr`
  include `thread`/`thread_local` before `sigil`).

## Supported backends

| Platform | Protocol | Status |
|----------|----------|--------|
| Chromium (headless + headed) | Chrome DevTools Protocol (WebSocket) | **LIVE (M1)** — every verb, actionability auto-wait (1.2.0), real-input clicks (1.3.0); e2e 126/126 against headless Chromium 159 (1.3.7) |
| Firefox | W3C WebDriver (HTTP + JSON) | **LIVE (M2)** — `yantra_web_open("firefox")` via geckodriver; e2e 104/104 against Firefox 162 (1.3.7) |
| WebKit (WebKitGTK) | W3C WebDriver | **LIVE (M2)** — `yantra_web_open("webkit")`, same WebDriver wire as Firefox; e2e 101/101 against WebKitGTK 2.54.6 (1.3.7). It needs the Noto or DejaVu fonts, or links are 0 pixels high ([architecture 009](../architecture/009-webkitgtk-finds-no-font-without-noto-or-dejavu.md)) |
| Safari (macOS) | W3C WebDriver (safaridriver) | **LIVE (1.2.0)** — e2e 83/83 on ecb (Safari 27.2, 2026-12-06, 1.3.0); gating `e2e-safari` CI job. Quit Safari and unlock the screen before a local run: safaridriver must launch it, and behind a locked screen no click lands ([architecture 006](../architecture/006-safaridriver-must-launch-safari.md)) |
| Chrome | W3C WebDriver (chromedriver) | **LIVE (M2)** — e2e 101/101 against chromedriver 159 (1.3.7) |
| Android (native apps) | Appium → UiAutomator2 (W3C requests on sandhi's HTTP client) | **LIVE (M3)** — `yantra_mobile_open("android",…)`/`tap`/`type`/`close` + the element-state verbs; e2e in CI against an android-34 x86_64 emulator (1.2.0 grew it to 11 rows; 4/4 through 1.1.0), and 11/11 on a local android-36 one (1.3.7) |
| iOS (native apps) | Appium → XCUITest (W3C requests on sandhi's HTTP client) | **LIVE (M4)** — `yantra_mobile_open("ios",…)`/`tap`/`type`/`close` + the element-state verbs; e2e 17/17 against the iOS 27.0 simulator (ecb, 2026-12-22, 1.3.3) and iOS 26.5 (2026-12-06, 1.3.0) |

> **HTTP-transport note (updated 1.2.1)**: the **M2 WebDriver and M3 Appium**
> backends ride the stdlib **`sandhi`** HTTP client. Since 1.2.1 yantra builds the
> W3C requests itself on `sandhi_http_*_opts_a`, for per-call budgets, caps and
> pins (architecture 007). Through 1.2.0 they rode
> sandhi's RPC layer (`sandhi_wd_*` / `sandhi_ap_*`) — sandhi 1.4.1 fixed the close-path drain that had forced a temporary in-tree
> client ([architecture 002](../architecture/002-webdriver-uses-own-http-client.md),
> resolved). The **M1 CDP** backend keeps its own one-shot discovery GET
> ([architecture 001](../architecture/001-chromium-devtools-requires-http11.md));
> CDP commands ride `ws.cyr`.
>
> **macOS networking (resolved 0.5.0)**: the 0.4.1 blocker — cyrius `lib/net.cyr`
> using Linux socket syscall numbers on Darwin — is fixed in **6.0.59** (Darwin
> socket port). yantra networking now works on macOS arm64; the M4 iOS e2e runs
> live (4/4). cyrius issue
> `2026-06-04-macos-net-socket-syscalls-unported.md` resolved.

## Transport layer (corrected 2026-06-03)

An earlier revision of this section wrongly claimed M2–M4 were blocked on
`http.cyr` being GET-only. That was a mistake: it looked only at the *minimal*
`lib/http.cyr` and missed `lib/sandhi.cyr`, the stdlib's full HTTP client.
**Nothing is transport-blocked.**

- **`lib/sandhi.cyr` (v1.14.12)** — the real HTTP client: a complete HTTP/1.1 +
  HTTP/2 stack. `sandhi_http_get/post/put/patch/delete/head(url, headers,
  body, len)`, full header management (`sandhi_headers_*`), **HTTPS/TLS**
  (`sandhi_conn_open(.., use_tls, sni_host)`, ALPN, TLS 1.3 0-RTT, session
  cache), redirects, per-phase timeouts, connection pooling, retry, streaming.
  Response via `sandhi_http_status/body/body_len/headers/err_kind`. This is
  what **M2 (WebDriver)** and **M3/M4 (Appium)** ride on — POST + `Content-Type:
  application/json` + HTTPS are all present today.
- **`lib/bayan.cyr` (v1.11.9)** — bundled data-codec lib; carries the tagged
  JSON value-tree (`json_v_parse`, `json_v_obj_get`, `json_v_arr_*`,
  `json_v_str/int/bool` — full nesting/arrays/typed values, carries
  WebDriver/Appium bodies cleanly) **and** base64 (`base64_encode`, used by the
  CDP WebSocket handshake), plus csv/u128/bigint/toml/cyml. As of the 6.2.x
  snapshot it subsumes the former standalone `json.cyr` and `base64.cyr`.
- **`lib/ws.cyr`** — RFC 6455 client (text/binary/ping/pong/close). The M1
  Chromium/CDP transport. No gap.
- **`lib/http.cyr`** — the *minimal* GET-only client. Not used by yantra; the
  CDP backend rolls its own HTTP/1.1 discovery GET (see architecture note 001),
  everything else uses `sandhi`.
- **`lib/tls.cyr`** — HTTPS via the `libssl.so.3` `fdlopen` bridge (sandhi's
  TLS path; works today). **`lib/tls_native.cyr`** — pure-Cyrius TLS 1.3, still
  a **v6.0.10 scaffold** (returns `TLS_ERR_NOT_IMPLEMENTED`); the bridge remains
  the working transport. The native-TLS transition is a Cyrius-side concern.

Net: all five backends are live — M1 (Chromium/CDP), M2 (Firefox/WebKit/Chrome
WebDriver), M3 (Android Appium), M4 (iOS XCUITest).

## Source

- `src/main.cyr` — Selector convention, the `Transport` trait and the private check
  modes / answers it speaks (ADR 0004), `YantraSession` (48 bytes; `yantra_version`,
  the session field accessors) and the kind / flag / transport `const`s. **Live.**
- `src/runtime.cyr` — **M5 resilience surface**: structured errors
  (`yantra_last_error`/`_str`), session registry + auto-teardown, retry/backoff
  config, tracing-span helpers, shared sleep, and the clock the waits read (1.3.5: the time yantra
  has waited, where the monotonic clock cannot be read). **Live (M5).**
- `src/security.cyr` — **M8 transport security**: sigil-verified cert-pin gate
  (`yantra_tls_pin_verify_ed25519`/`_hybrid` → `sandhi_tls_policy_new_pinned`).
  Since 1.3.0 also the endpoint-bound pins (`_yantra_pin_bound`, a signed
  `yantra-pin-v1` descriptor naming host, port and expiry; ADR 0005).
  Wrapped by the web/mobile `set_tls_pin_*` verbs (0.8.2), which switch the
  endpoint to HTTPS; a session keeps the policy it was opened with and puts it on
  every request, its DELETE included (1.3.3). **Live (M8); tested in `tests/m8.tcyr`.**
- `src/protocol/cdp.cyr` — Chrome DevTools Protocol over `ws.cyr`.
  **Live (M1).** It holds:
  - discovery (HTTP/1.1; a page target per session);
  - command build and escape, in a per-session arena;
  - the reply pump (events skipped unparsed, JS dialogs answered);
  - eval / navigate / check and the element ops;
  - the shared string builders, the web selector → XPath translation and the
    shared page check;
  - `impl Transport for YantraCdp`.
- `src/protocol/webdriver.cyr` — the W3C WebDriver backend, which builds its own
  requests on `sandhi_http_*_opts_a` (1.2.1; it used `sandhi_wd_*`, which take no
  options). Every call carries a budget, a reply cap and the endpoint's TLS pin,
  in a per-session arena. Replies are read with bayan, failures classified
  (no element / dead / bad selector), and the file also holds the selector →
  locator dialect per platform, the web / mobile actionability check and
  `impl Transport for YantraWd`. **Live (M2).**
- `src/web.cyr` — browser public API (`yantra_web_open` / `navigate` / `click` /
  `click_now` / `type` / `url` / `eval_str` / `eval_bool` / `close`, and 1.2.0's
  `text` / `attr` / `is_visible` / `is_enabled`), dispatching through the
  session's `dyn Transport`, with the actionability auto-wait loop (5 s
  deadline). **Live.**
- `src/mobile.cyr` — mobile public API (`yantra_mobile_open` / `tap` /
  `tap_now` / `mobile_source`; `type`/`close`/`eval_*` inherited from web.cyr), the
  Appium endpoint config, and the session-generic teardown (`yantra_teardown_all`
  / `yantra_exit`). Appium through webdriver.cyr. **Live (M3 + M4); e2e in CI on
  Android and iOS.**

The `[lib] modules` bundle order is
`main → runtime → security → cdp → webdriver → web → mobile`; these modules carry
no `include`s (stdlib resolved by the consumer). `programs/smoke.cyr` stitches the
stdlib chain on for a local link-check (including `thread`/`thread_local`/`sigil`
before the src modules, for `security.cyr`).

## Tests & benchmarks

- `tests/yantra.tcyr` — `yantra_version()` against `VERSION` (5/5, 1.2.1).
- `tests/yantra.bcyr` — micro-benchmark harness (`cyrius bench`), real now:
  measures the session-primitive decode paths (~5 ns each).
- `tests/yantra.fcyr` — fuzz harness (`cyrius fuzz`, a CI step since 1.2.1): the JSON
  escaper on 20,000 seeded inputs (size bound, no raw control byte, round-trips).
- `tests/m5.tcyr` — M5 resilience suite (**23/23**): structured errors,
  null-guards, session registry + teardown, tracing toggle. Offline / CI-safe.
- `tests/m8.tcyr` — M8 security suite (**84/84**; 1.2.1 adds the pin-format rows, 1.3.0 bound pins and the remote-endpoint rules): CDP JSON escaper (F-1 —
  named short escapes, `\u00XX` control-byte fallback, UTF-8 passthrough) +
  sigil-verified cert-pin gate (F-2 — Ed25519 sign→verify→tamper-reject,
  null-guards). Offline / CI-safe.
- `tests/yantra_raw_include.tcyr` — `include "dist/yantra.cyr"` alone compiles (the 6.6.18
  `# Requires` block); CI builds it `--no-deps` after `cyrius distlib` (2/2).
- `tests/cdp_http_short_send.tcyr` (4/4) and `tests/cdp_nodelay.tcyr` (**6/6**, 1.0.11) — the
  CDP discovery request is sent whole or refused; TCP_NODELAY through `sock_set_nodelay`, read
  back with getsockopt, no alloc.
- `tests/open_retry_backoff.tcyr` (**3/3**, 1.0.9) — a negative open backoff returns (Linux,
  forked child with a 5 s bound) and `_yantra_sleep_ms(200)` blocks ≥ 150 ms on every target.
- `tests/cdp_close_once.tcyr` (**8/8**, 1.0.9) — `cdp_close` closes the CDP socket once,
  and (1.2.1) a second close closes nothing.
- `tests/actionability.tcyr` (**180/180**; 176 off Linux, 60 in 1.2.0) — the auto-wait loop and
  every element verb against a scripted fake `Transport` (offline):
  - ready on the third check;
  - NO_ELEMENT vs NOT_ACTIONABLE, with the reason;
  - the deadline is time;
  - `_now` and `is_*` never wait;
  - each verb's check mode;
  - (1.2.1) the re-wait after a changed page, fatal answers stopping the wait, the
    kept reason, the registry past 64 sessions, the null guards, the page check's
    numbers;
  - the selector translation for web, Android and iOS, and the builders' escaping;
  - (1.3.5) four waits in a child whose clock is refused (`tests/clock_refuse.cyr`, Linux).

  Its mutations are listed in its header.
- `tests/kept_memory.tcyr` (**108/108**, 106 off Linux; 89 in 1.3.3) — what yantra keeps survives `alloc_reset()` and
  a dropped `alloc_push` scope: page scripts, session arenas, settings, pins, the last error's message; 1.3.4 the
  driver's reason, the registry in a heap past its first region and beside arenas the program freed, and a hundred
  resets with no mapping left behind.
- `tests/wd_fake_driver.tcyr` (**85/85**; 42 in 1.3.4) — a WebDriver session against a forked fake driver: refused, opened
  inside a scope, closed on a stalled driver, 17 pinned endpoints, the heap an open and close leaves; 1.3.5 a selector
  that does not parse and that the driver calls a "timeout", as Safari's does.
- `tests/cdp_reply_wait.tcyr` (**23/23**; 21 off Linux, 21 in 1.3.3) — how a CDP command waits: a reply behind 1500
  events, a late one, one that is not whole; 1.3.5 one that never comes where the clock is refused.
- `tests/protocol.tcyr` (**116/116**, 1.2.1; 1.3.0 adds the mouse command and click point, 1.3.3 the
  capabilities and mended JSON) — the protocol layer, offline:
  - CDP: the escaped-size pass, raw reply ids, dialog events, discovery parsing;
  - JS wrapping for eval;
  - WebDriver: reply decoding and failure classification on sandhi's own
    response struct, the open-failure mapping, URL bounds, percent-encoding, the
    setters' copies.

  Mutation-checked.
- `scripts/ci/no-undefined-fns.sh` (1.0.10) — CI builds every `tests/` and `programs/` file
  (28; a floor of 23) and, since 1.2.1, the 3 `examples/` against `dist/yantra.cyr`, and fails on
  an `undefined function` warning. A test that includes
  `src/web.cyr` / `src/mobile.cyr` includes `src/security.cyr` ahead of them, in the
  `[lib] modules` order.
- `tests/e2e/chromium-smoke.tcyr` — M1 acceptance E2E. **Passing (126/126** in 1.3.3; 48 in 1.2.0;
  1.2.1 adds a refused URL, two sessions on two pages, and a closed session)
  against live headless Chromium (158; 141 in 1.3.3): open → navigate → url → type (value
  round-trips) → click (checkbox toggles) → click_now → close, all over CDP
  with auto-waiting, then the shared 1.2.0 cases. Runs in the CI
  `E2E (Chromium / CDP)` job.
- `tests/e2e/web-cases.cyr` (1.2.0) — the cases every web smoke runs, each recording
  what was true when its event landed:
  - a button shown after 600 ms (200 ms through 1.2.0, which a slow driver's first
    check could miss);
  - an input enabled after 600 ms;
  - a button animating for 400 ms;
  - a button under an overlay removed after 600 ms;
  - a never-visible button (NOT_ACTIONABLE "hidden" at ~5 s);
  - the four element-state verbs and decoded `eval_str`;
  - 1.3.3: a link broken over two lines, bare, covered, and under a cover that goes; a script behind 2000 events (CDP); the
    verb after a dialog (not Safari) and half of a UTF-16 pair (Chromium, Firefox), called by the
    smokes themselves;
  - 1.2.1: the `/xpath`, `text:` and `@id/` selectors with quotes; replace-on-type
    (pre-filled, a React-style tracked field, contenteditable); attr
    `href` / `disabled`; eval truthiness, promises and a trailing `;`; an invalid
    selector failing at once; the CDP dialog; the after-close checks.

  With every check forced to READY (1.1.0's wait) the CDP smoke fails 16 rows and
  chromedriver 14.
- `tests/e2e/webdriver-smoke.tcyr` — M2 acceptance E2E. **Passing (83/83** in 1.3.0, with
  the shared cases; 44 in 1.2.0, 9 through 1.1.0) against live chromedriver via
  `yantra_web_open("chrome")`: open → navigate → url → type → click → eval →
  close over the W3C WebDriver wire, then the shared 1.2.0 cases. CI job
  `E2E (WebDriver / chromedriver)`.
- `tests/e2e/safari-smoke.tcyr` (1.2.0) — the same flow and shared cases through
  `yantra_web_open("safari")` (safaridriver, port 4445). **83/83** on ecb (Safari 27.2;
  1.3.0; 78 in 1.2.1, 44 in 1.2.0). 97 rows in 1.3.5, which adds two XPaths that do not
  parse. CI job
  `E2E (Safari / safaridriver)` on macos-latest.
- `tests/e2e/firefox-smoke.tcyr` / `webkit-smoke.tcyr` — M6 web e2e for the
  remaining WebDriver targets. Same flow as the chromedriver smoke via
  `yantra_web_open("firefox")` (geckodriver, headless cap) / `("webkit")`
  (WebKitWebDriver under Xvfb). CI jobs `E2E (Firefox …)` and `E2E (WebKit …)`
  both gate (the WebKit omit-`browserName` caps fix held green — architecture 004).
- `tests/e2e/android-appium-smoke.tcyr` — M3 acceptance E2E. **Passing in CI**
  against a live android-34 / google_apis x86_64 emulator (Appium 3.x +
  uiautomator2): open `com.android.settings` → page source (UiAutomator2 XML) →
  tap first clickable element → close. CI job `E2E (Android …)` via
  `reactivecircus/android-emulator-runner` (KVM).
- `tests/e2e/ios-appium-smoke.tcyr` — M4 acceptance E2E. **17/17** (1.3.0; 16 in 1.2.1, 11 in 1.2.0). Live locally
  (iOS 26.5 sim on `ecb`) and on the **hosted `macos-latest` runner**: open
  Settings → source → element state → (1.2.1) `text:` and `~` → tap cell → close
  → a closed session fails at once. The CI job (gating) runs a runner-matched
  copy: it generation-matches the runner's active Xcode to a same-generation iOS
  sim (now Xcode 26.x / iOS 26.x — the runner image dropped the 18.x/16.4 pair the
  job used through 1.0.1), prebuilds WDA, and injects
  `set_ios_udid`/`set_ios_headless`/`set_no_reset`/`set_ios_prebuilt_wda` (the
  committed file targets the maintainer's local sim). See architecture 005.
- `programs/benchmarks.cyr` — incumbent-parity benchmark program. CDP by default; a WebDriver
  browser as its argument (`chrome`, `firefox`, `webkit`, `safari`; 1.2.1). Each row also
  prints the heap the operation left behind.
- `scripts/e2e-local.sh` (1.3.6) — the live tests of one Linux machine: Chromium, chromedriver, Firefox, WebKit, Android.
- `scripts/bench-history.sh` → `bench-history.csv` — AGNOS bench-history
  convention: one normalized (ns) row per benchmark per run, keyed by UTC
  timestamp + git short-sha. Run in CI; CSV uploaded as an artifact.
- `scripts/parity-playwright.mjs` (web) / `scripts/parity-appium.py` (mobile) —
  incumbent-parity harnesses. Run manually on a box with Playwright / Appium +
  a device; produce the incumbent column. Not in CI (need the incumbent).
- `examples/web-consumer/login.tcyr` + `docs/examples/` — minimal
  "hello browser" consumer reference (mabda `examples/stdlib-consumer` analog).

## Benchmarks — M1 parity (Chromium/CDP vs Playwright)

Re-measured 2026-12-06 for 1.2.0 on one box, headless Chromium 158, identical
`data:` URL workload, three runs each (representative averages). yantra:
`programs/benchmarks.cyr`. Playwright 1.65.2 (Node, the same system Chromium via
`CHROMIUM_BIN`): `scripts/parity-playwright.mjs`.

| Operation | yantra (CDP) | Playwright | Note |
|-----------|-------------:|-----------:|------|
| `navigate` (data URL) | ~23.9 ms | ~23.6 ms | parity — both bounded by Chromium's load |
| `eval` (querySelector) | ~0.28 ms | ~0.77 ms | yantra ~2.7× |
| `click` | ~33.3 ms | ~33.5 ms | **parity, apples-to-apples since 1.2.0** — both run the actionability checks; the stability check is two animation frames (~33 ms at 60 Hz) |
| `click_now` | ~0.31 ms | — | yantra's no-wait opt-out (Playwright's `force` click was not timed) |
| `type` | ~0.64 ms | ~3.1 ms | yantra ~5× |
| **flow** (navigate+click+assert) | **~49.8 ms** | **~67.3 ms** | yantra ~1.35× |

**1.2.1:** the yantra times are unchanged (click 33.3 ms, flow 49.7 ms, navigate 23.9 ms). The
heap an operation leaves behind fell, because each session's commands now run in an arena
reset per command:

| Heap left per op | 1.2.0 | 1.2.1 |
|---|---:|---:|
| CDP click (actionable) | 9,652 B | 164 B |
| CDP type | 10,248 B | 151 B |
| CDP flow | 21,880 B | 1,524 B |
| WebDriver (chromedriver) navigate | 532,112 B | 464 B |
| WebDriver click (actionable) | 808,388 B | 1,504 B |
| WebDriver flow | 1,607,144 B | 2,400 B |

Over chromedriver (`programs/benchmarks.cyr chrome`, 1.2.1):
- navigate ~25.5 ms, eval ~2.4 ms, click_now ~33.6 ms;
- click ~63.6 ms;
- type ~22.2 ms (18.4 ms in 1.2.0, which appended rather than replacing; emptying the field
  costs one execute);
- flow ~101 ms.

The stability check stays at two frames: a cheaper check cannot see timer-driven movement
(ADR 0003, 1.2.1 amendment).

**Honest read:** through 1.1.0 this table showed the flow at ~21 ms vs ~67 ms
(~3×), but yantra's click then waited only for the element to *exist*. Its
~0.3 ms click skipped exactly the work that makes Playwright's cost ~33 ms. With
the same checks on both sides, the click is at parity. What remains of yantra's
lead is the client: eval ~2.7× and type ~5× (CDP spoken directly, no framework
in the middle), and the flow ~1.35×. The Playwright column is reproduced, never
fabricated.

### 1.3.7: what a call costs the test

Instructions of the test's own process for one call (`perf stat -e instructions:u`; the browser is another process). Three
builds: 1.3.6 by cyrius 6.8.6, 1.3.7 by 6.8.8, and 1.3.7 by 6.8.8 with `CYRIUS_RELEASE=1`. Taken 2027-01-01 on x86_64
Linux, each operation of `programs/benchmarks.cyr` alone: a run with 30 to 100 calls less a run with none, divided by the
number of calls. Five rounds in turns over CDP (the median), two over chromedriver; Chromium 159.

| Call | CDP, 1.3.6 | 1.3.7 | optimized | chromedriver, 1.3.6 | 1.3.7 | optimized |
|---|---:|---:|---:|---:|---:|---:|
| `navigate` | 167,000 | 112,000 | 74,000 | 185,900 | 131,500 | 79,200 |
| `eval` | 75,200 | 51,200 | 34,400 | 161,700 | 115,000 | 67,300 |
| `click_now` | 104,100 | 70,800 | 47,700 | 268,700 | 191,400 | 109,200 |
| `click` | 516,800 | 351,900 | 240,000 | 523,300 | 377,300 | 215,000 |
| `type` | 421,700 | 288,200 | 195,500 | 678,700 | 490,000 | 278,500 |
| navigate, click and check | 730,000 | 496,000 | 336,000 | 844,100 | 605,600 | 349,300 |

The time of a call does not change by more than it differs from run to run, because the browser's work takes it: a click is
33.2 to 33.3 ms in all three over CDP. Other work ran on the machine, so no other time is given here. The heap that a call
leaves behind is the same in all three too: 64 B for `eval` and `click_now`, 144 B for `type`, 224 B for `click`.
`tests/yantra.bcyr` (20,000,000 calls of four getters, its loop included) takes 844, 668 and 397 million instructions.
`programs/smoke.cyr` has 707,176, 600,720 and 432,784 bytes.

## Benchmarks — mobile parity (yantra vs Appium-Python)

Same per-op workload as `scripts/parity-appium.py`, same app, same local Appium 3.5
server. yantra: `programs/benchmarks-mobile.cyr <platform>`. Appium-Python:
`scripts/parity-appium.py`. Both columns reproduced, never fabricated.

**Android** (2026-06-16, Linux/KVM, android-34 x86_64 emulator, UiAutomator2,
`com.android.settings`):

| Operation | yantra | Appium-Python | Note |
|-----------|-------:|--------------:|------|
| `open(session)` | ~2.59 s | ~2.31 s | one-shot; dominated by Appium session setup |
| `source(page xml)` | ~224 ms | ~188 ms | read-only round trip — the clean apples-to-apples metric |
| `find(clickable)` | — | ~88 ms | yantra folds find into `tap`; no standalone find verb |
| `tap` | ~534 ms (1×) | n/a | the Appium harness's `tap×20` hit a UiAutomator2 internal click error |

**iOS, 1.2.0 re-check** (2026-12-06, ecb, iPhone 17 / iOS 26.5 sim headless,
Xcode 27.2, Appium 3.5.0; yantra only): `source` ~458 ms and the single functional
`tap` ~1.10 s — both the same as June's, so tap's new displayed + enabled checks
(two extra round trips) don't show next to the tap itself. Runs 2–3 aren't
comparable: with `noReset` Settings stayed on the subpage run 1 opened, where the
tap took ~5.1 s, about the full auto-wait deadline. Android was not re-measured.

**iOS** (2026-06-16, ecb arm64 macOS, iPhone 17 / iOS 26.5 sim, XCUITest,
`com.apple.Preferences`; cyrius 6.2.15 — the macOS clock+bench fixes):

| Operation | yantra | Appium-Python | Note |
|-----------|-------:|--------------:|------|
| `open(session)` | ~12.1 s | ~3.47 s | **not comparable** — WDA-build-state dependent: yantra paid the cold `xcodebuild` WDA build, Appium then attached to the built WDA |
| `source(page xml)` | ~455 ms | ~459 ms | read-only round trip — the clean apples-to-apples metric → **parity** |
| `find(clickable)` | — | ~86 ms | folded into `tap` |
| `tap` | ~1.10 s (1×) | ~2.41 s (×20) | different methodology (yantra find+actionable+click once vs Appium click-pre-found ×20) |

**Honest read:** mobile is **near parity** on the clean read round trip (source:
Android 224 vs 188 ms, iOS 455 vs 459 ms) — and that's expected, because *both*
yantra and the Python client drive the **same** Appium server, so the device
round trip dominates and client overhead is small. Mobile's win is **structural**
(no separate framework / runner / CI path — one `.tcyr` on `cyrius test`), not
raw speed; the raw-speed advantage shows on **web**, where yantra speaks CDP
directly (~1.35× on the flow since 1.2.0's like-for-like click; eval ~2.7×,
type ~5×) vs Playwright's heavier client. `open`/`tap` are not
clean client comparisons (WDA build state; differing tap methodology).

## Dependencies

Declared in `cyrius.cyml`:

- **Cyrius stdlib** (comprehensive set — see manifest; `thread` +
  `thread_local` added for the sigil 3.6.0 requirement)
- **sakshi** 2.7.4 — structured logging / tracing (bundled in snapshot)
- **sigil** 3.16.4 — hybrid (Ed25519 + ML-DSA-65) signature verification;
  **now included** (M8) by `src/security.cyr` for sigil-verified cert pins
  (requires `thread` + `thread_local` before it, both in `[deps] stdlib`)
- **sandhi** 1.14.16 — the HTTP/1.1+2 client under the WebDriver / Appium backend,
  with a request's options (time limits, reply cap, TLS policy) on GET, POST and
  DELETE (1.14.8 or later) (bundled in snapshot)
- **bayan** 1.11.11 — data-codec bundle (base64 + json + csv/u128/bigint/toml/
  cyml); subsumes the former `base64.cyr` + `json.cyr` (bundled in snapshot)

## Consumers

_None yet. yantra is a library for downstream `.tcyr` tests. Expected first consumers:_

- AGNOS-owned projects that need E2E coverage (owl, agnoshi, tanur when GUI lands)
- Any AGNOS consumer that currently shells out to Playwright or Appium

## Next

The forward plan lives in [roadmap.md](roadmap.md); the M0–M8 milestone history
and every release since are in [CHANGELOG.md](../../CHANGELOG.md). 1.2.0 shipped
the three 1.x roadmap items (actionability, the Safari e2e, the element-state
verbs) and the cyrius 6.7.x adoption list; 1.2.1 the P(-1) sweep; 1.3.0 the four
decisions that sweep left for a minor; 1.3.3 the repairs that waited on cyrius fixes; 1.3.4 the last heap memory kept across a reset; 1.3.5 the waits where the clock cannot be read; 1.3.6 the pin of cyrius 6.8.6; 1.3.7 the pin of cyrius
6.8.8 and the optimized build. Next:

1. **Consumer-driven polish** — shaped by the first downstream adopter. The
   roadmap lists 1.3.0 follow-ups to take only if one asks: an exact `text=` form,
   hit-target interception for real clicks, and deprecating bare-hash pins.

Post-1.0 / v2 candidates (native mobile transport — own the layer below Appium;
Browser-BiDi; recorder/codegen; component-testing; browser auto-download) are
parked in the roadmap; a real v2 scoping is a later conversation.
