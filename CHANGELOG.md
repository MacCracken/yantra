# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.3.7] - 2027-01-01

**Pin: cyrius 6.8.8** (was 6.8.6). Nothing in yantra's own code changes, and the public API is the same:
58 verbs. yantra does the same work in 67 to 72 % of the instructions, and in 41 to 46 % when the test is
an optimized build.

### Performance

All of it is cyrius's doing. Instructions of the test's own process for one call (`perf`, user space, x86_64
Linux), against Chromium 159: 1.3.6 by cyrius 6.8.6, this release by 6.8.8, and this release in the optimized
build.

| One call | 1.3.6 | 1.3.7 | optimized |
|---|---:|---:|---:|
| `yantra_navigate` (CDP) | 167,000 | 112,000 | 74,000 |
| `yantra_eval_bool` (CDP) | 75,200 | 51,200 | 34,400 |
| `yantra_click` (CDP) | 516,800 | 351,900 | 240,000 |
| `yantra_type` (CDP) | 421,700 | 288,200 | 195,500 |
| navigate, click and check (CDP) | 730,000 | 496,000 | 336,000 |
| navigate, click and check (chromedriver) | 844,100 | 605,600 | 349,300 |

**A test does not get shorter by it**: the browser's work takes the time. A click lasts 33.3 ms in all three. What gets
smaller is the processor time of the test beside it, and the file: the link-check program has 707,176 bytes
with 1.3.6, 600,720 with 1.3.7 and 432,784 as an optimized build. All rows are in
[state.md](docs/development/state.md#137-what-a-call-costs-the-test).

### Added

- **How a test gets yantra optimized** (README): it is your program's own switch, `CYRIUS_RELEASE=1 cyrius test` or
  `cyrius build --release`.
- CI runs the offline suite, the fuzz harness and the raw include of the bundle in the optimized build too. The step
  fails with a toolchain that does not know the switch.

### Changed

- `lib/` is re-synced to cyrius 6.8.8's snapshot (`cyrius.lock` re-locked: the same 129 files, 43 of them changed). It
  brings sandhi 1.14.16, bayan 1.11.11, sigil 3.16.4 and sakshi 2.7.4. Nothing that cyrius 6.8.7 and 6.8.8 refuse is in
  yantra's source, tests, programs and examples.
- `SECURITY.md` names the supported line, 1.3.x. It still said 0.1.x.

### Tests

- The offline suite, 648 assertions in 13 files, and the 2 of the raw include pass plain and optimized on x86_64 Linux. Plain
  they pass under `qemu-aarch64` and `qemu-riscv64` too, but for 8 rows that need a seccomp filter, which the emulator
  does not have.
- Live on one machine, plain and optimized, the same counts: Chromium 126/126, chromedriver 101/101, Firefox 104/104,
  WebKitGTK 101/101, Android 11/11. iOS and Safari run in CI, on a Mac.
- By hand: twelve opens over HTTPS. The driver had a good certificate, one of another host, one out of date or one that it
  had signed itself, spoke TLS 1.2 only or plain HTTP, or was not there; the pin was the right one, a wrong one or none,
  bare or bound. 1.3.6 and this release, plain and optimized, answer the same twelve: only a good certificate over
  TLS 1.3 opens, with its own pin or without one.

## [1.3.6] - 2026-12-29

**Pin: cyrius 6.8.6** (was 6.8.3). Nothing in yantra's own code changes, and the public API is the same:
58 verbs.

### Changed

- `lib/` is re-synced to cyrius 6.8.6's snapshot (`cyrius.lock` re-locked, 129 files; `sbi.cyr`,
  `thread_chan.cyr` and `utf16.cyr` are new). Since cyrius 6.8.6 a program is built without the code it does not use, so a
  test that uses yantra is a smaller file. `CYRIUS_DCE=0` keeps all of it.

### Added

- **`scripts/e2e-local.sh`** runs the live tests of one Linux machine with one command: Chromium,
  chromedriver, Firefox, WebKit and Android, one of them or all. Its head says what to install.

### Known

- **On WebKitGTK a link can be 0 pixels high**, and yantra then calls it hidden: `yantra_is_visible`
  answers 0 and `yantra_click` fails. It happens where neither the Noto nor the DejaVu fonts are
  installed (seen on Arch with Liberation only, WebKitGTK 2.54.6), on a page that names no installed
  font. The mouse of a person misses such a link too, so yantra goes on refusing it. Installing one of
  the two cures it, and so does a line in `fonts.conf`:
  [architecture note 009](docs/architecture/009-webkitgtk-finds-no-font-without-noto-or-dejavu.md).
  It is not new: 1.3.5 answers the same.

### Tests

- Live on one machine with this version: Chromium 126/126, chromedriver 101/101, Firefox 104/104 and
  WebKitGTK 101/101. The last had failed six rows here for want of a font, which the script now sees to.

## [1.3.5] - 2026-12-25

yantra's waits end where the clock cannot be read, and Safari refuses a bad selector at once.
**Pin: cyrius 6.8.3** (was 6.8.0). The public API is unchanged: 58 verbs.

### Fixed

- **A wait ends on a host that does not let the program read its clock** (Linux, under a seccomp
  filter that refuses `clock_gettime`). The clock answers 0 there since cyrius 6.8.3 (before, it
  answered whatever the stack held), so no time limit was ever reached, and these went on for ever:
  - a verb whose element never comes or never becomes ready;
  - a click that is always covered, and an action that keeps failing because the page changes;
  - `yantra_navigate` over CDP to a page that never finishes loading;
  - a CDP command whose reply does not come.

  They now end with the same errors as elsewhere. yantra adds up the time it has waited, and
  measures its limits by that where the clock answers nothing. Where the clock can be read, nothing
  changes.

- **Safari: a selector that does not parse fails at once**, with `YANTRA_ERR_ACTION` and "invalid
  selector", as [1.2.1] promised for every browser. Safari's driver answers such a find with
  "timeout" in place of W3C's "invalid selector", and yantra took that for an element that has not
  come yet. So `click`, `type`, `text` and `attr` waited their 5 s and said `NO_ELEMENT`;
  `click_now` and `is_enabled` said `NO_ELEMENT` at once; `is_visible` answered 0 with no error.
  - After a "timeout" yantra now asks the page to parse the selector (CSS or XPath). One it refuses
    ends the verb. For any other the wait goes on as before.
  - It costs one call to the driver, and only after a "timeout": nothing changes for a driver that
    answers as W3C says, or for an Appium session.
  - Safari 18.6 answered "timeout" every time it was asked. In CI, on a newer Safari, the same click
    failed at once in earlier runs and once took over 2 s before it said "invalid selector"; what the
    driver answered there was not recorded.
  - Still waited for on Safari: an XPath that parses but gives no elements, such as `//a|1`.

cyrius's report (`2026-12-24-three-folds-wait-for-ever-where-the-clock-cannot-be-read.md`) names
three of the four loops. The fourth is the retry of a click or an action (`_yantra_wait_act`).

What stays different on such a host:
- **A wait lasts longer than its limit.** The time the browser or driver takes to answer is not
  counted. An element wait of 5 s makes about 1,000 tries 5 ms apart, and the answer to each try
  comes on top. A CDP reply that never comes is counted.
- **Threads share the count.** When several wait at once, each wait ends sooner. So does a wait whose
  pauses are cut short by signals.
- **Browser events that keep coming still hold a CDP command** whose reply does not come: its 30 s
  begin again after each event.
- An endpoint-bound TLS pin is refused, since its expiry cannot be checked.

### Changed

- `lib/` is re-synced to cyrius 6.8.3's snapshot (`cyrius.lock` re-locked, 126 files). The new file
  is the riscv64 Linux system layer: yantra builds for riscv64 with this pin, and its offline suite
  passes on a riscv64 board.
- The pin brings sandhi 1.14.12, which lists the gap [1.3.3] names (HTTPS after `alloc_reset()`) as
  fixed. Not tested here.
- `dist/yantra.deps` names the same 15 leaves, with `atomic` one place earlier.

### Tests

- `tests/actionability.tcyr` 176 → 180 and `tests/cdp_reply_wait.tcyr` 21 → 23. Each new row runs one
  wait in a child whose clock is refused (`tests/clock_refuse.cyr`). All six fail on 1.3.4, where the
  child is stopped after 5 s. They need Linux; elsewhere each is listed as not run.
- `tests/cdp_http_short_send.tcyr` hung on riscv64: its filter had no numbers for that machine. It
  has them now, and a child that stops early no longer holds the test.
- `tests/wd_fake_driver.tcyr` 42 → 85: a fake driver that says "timeout" as Safari's does. Every
  verb, a CSS selector, an XPath, one with quotes; and the finds after which the wait must go on. 22
  of the new rows fail on 1.3.4.
- `tests/e2e/safari-smoke.tcyr` 92 → 97: an XPath that does not parse, and one with an undeclared
  prefix.
- Live on Safari 18.6 (Intel Mac), three runs: a click on `div[` fails after 5 to 8 ms; it took 5 s.
  The smoke passes 85 of 97. The other twelve need a click to land. That Mac's screen was
  locked and its display off, and there a click sent to the driver without yantra does not land
  either. The same twelve fail without this repair, and six more.
- Live: Chromium 141 over CDP 126/126 (ecb) and Firefox 161 104/104 (Raspberry Pi). Firefox again
  with the test's clock refused: every row but the one that reads the clock itself. The offline suite
  passes on x86_64, the Pi, the riscv64 board and both Macs. On Windows the tests that need no fork,
  pipe or socket pair pass.
- CI's iOS job gives its test 600 s, not cyrius test's default of 300: yantra itself lets an iOS
  session take 420 s to open, so a slow start on the hosted Mac was killed first, as "exit code 254".

## [1.3.4] - 2026-12-23

The two places 1.3.3 left where yantra kept heap memory that a program's `alloc_reset()` gives back
to the program. **Pin: cyrius 6.8.0** (unchanged). The public API is unchanged: 58 verbs.

### Fixed

- **`yantra_exit` and `yantra_teardown_all` no longer crash after `alloc_reset()` in a program that
  had used a lot of heap.** A reset empties the registry of open sessions (1.3.1), but yantra noticed
  the reset only while the heap was still in its first region: 256 MB, **16 MB on Windows**. A program
  that had outgrown it before its first open, and later left a session open across a reset, had that
  session closed through its own new data, and crashed.
  `yantra_open_session_count` still counted the session. Now every reset is noticed.
- **`wd_last_fail_msg` answers the driver's reason after `alloc_reset()`,** or after the `alloc_push`
  scope the open ran in was reset. It answered the program's own bytes, up to the first zero, and
  wrote past the end of its buffer when there were more than about 200 of them. Only a program
  that calls `wd_connect` itself could meet this: `yantra_web_open`, `yantra_mobile_open` and
  `yantra_last_error_str` read the reason at once.

cyrius's report of this class
(`2026-12-22-four-folds-keep-alloc-memory-across-alloc-reset.md`) names `_wd_check_scripts`, the
table of WebDriver check scripts in 1.3.2. 1.3.3 had already removed it: on 1.3.2 a WebDriver click
after a reset crashes, on 1.3.3 and here it works.

The gap 1.3.3 names, HTTPS after `alloc_reset()`, is sandhi's. sandhi 1.14.11 lists it as fixed; a
program gets that with the cyrius release that carries it, not with this one.

### Tests

- `tests/kept_memory.tcyr` 89 → 108 rows (106 off Linux): the driver's reason after a scope and after
  a reset; the registry in a heap that has outgrown its first region; a hundred steps that each open
  sessions and reset, with as many memory mappings after the last as after the first. On 1.3.3 five
  of them fail and the program then crashes, on x86_64, the Raspberry Pi and both Macs; on Windows
  1.3.3 crashes too. Three more rows hold the new way a reset is seen: arenas the program frees, of
  every size, neither hide a session nor hide a reset. (1.3.3 passes those three.)
- `tests/wd_fake_driver.tcyr` 36 → 42: a driver that refuses the session, and its reason after a
  reset. `tests/protocol.tcyr` 115 → 116: a long reason is cut to 160 bytes.
- Live: Chrome 158 over CDP 126/126 (ecb) and Firefox 161 104/104 (Raspberry Pi). The offline suite
  passes on x86_64 and on the Pi and both Macs. On Windows the tests that need no fork or socket
  pair pass.

## [1.3.3] - 2026-12-22

A test program that reclaims memory between steps (`alloc_reset()`, or an `alloc_push` scope) can
keep using yantra, and seven answers that were wrong are right. **Pin: cyrius 6.8.0** (was 6.7.24).
The public API is unchanged: 58 verbs, nothing added, renamed or removed.

### Fixed

Memory. yantra kept heap blocks in globals, and the program's own reset handed the same memory to
its next allocations:
- **Click and type work after `alloc_reset()` and in every step of an `alloc_push` loop.** The page
  scripts were built on the heap at first use. After a reset the page was sent whatever the program
  had put there, so each click failed with `NO_ELEMENT` after 5 s. WebDriver's table of them
  crashed, or wrote into the program's memory. They are static text now.
- **A session no longer writes over the program's memory.** The arena each session works in took
  its chunks from the scope open at the time, and wrote there after the scope's reset. A session
  opened inside a scope and left open was torn down through an overwritten handle: the tab stayed
  open, or `yantra_exit` crashed. An open, and everything a session keeps, now come from the global
  heap. What a verb hands back is still the scope's.
- **Hosts, iOS options and TLS pins survive a reset.** After one, a host or UDID was whatever the
  program had put there, a bound pin crashed the open, and a **bare pin read as no pin**: the
  endpoint was only checked against the system's CAs, with no error. The message of a failed open
  (`yantra_last_error_str`) survives too.
- **A closed session gives its memory back.** An open and close leaves 34 KB over CDP (was 100 KB)
  and 19 KB over WebDriver (was 365 KB).
- **One gap is left, as in 1.3.2: HTTPS after `alloc_reset()`.** Once a program has had a session
  over TLS, a remote session opened after an `alloc_reset()` crashes, because sandhi
  keeps its idle TLS connection memory on the heap (a sandhi defect). Local drivers, CDP, and
  `alloc_push` scopes around the steps of a TLS session are not affected.

Answers:
- **`yantra_close` and `yantra_exit` end when a WebDriver or Appium driver has stalled.** The
  session's DELETE had no time limit and hung for ever; it has 60 s now.
- **That DELETE goes out under the session's own TLS pin.** It used the pin set last for the
  endpoint, so after a pin change it was refused and the remote browser stayed open. A 17th pinned
  endpoint opens as well; it failed with `VERIFY`.
- **A CDP script or click that makes the page emit many events is not reported as failed.** The
  wait gave up after 1000 events. A script that adds 400 iframes sends 2000.
- **A CDP reply that takes more than 30 s no longer ends the session.** The verb fails as before,
  the late reply is skipped, and the next verb works.
- **A link broken over two lines can be clicked,** on every web backend. It was refused as "covered
  by another element", because the centre of its box is on neither piece. A WebDriver driver clicks
  the first piece, so there the click waits while that one is covered
  ([ADR 0003](docs/adr/0003-auto-wait-means-actionability.md), 1.3.3 amendment).
- **The verb after a JS dialog answers right over WebDriver** (Chrome, Firefox, WebKit), as over
  CDP. The driver failed that one command with "unexpected alert open": `yantra_eval_str` and
  `yantra_is_visible` answered 0 with no error, and `yantra_navigate` did not navigate. Safari
  keeps its driver's default.
- **Text cut in the middle of a character can be read.** Half of a UTF-16 pair reads as U+FFFD.
  `yantra_text` failed on it, and `yantra_eval_str` answered 0 with no error.

### Changed

- The four workarounds the roadmap kept for cyrius gaps are undone. Each `impl Transport` is beside
  its protocol, and `src/protocol/transport.cyr` is gone from the module list
  ([ADR 0004](docs/adr/0004-transport-trait.md), 1.3.3 amendment); a CDP command has a deadline of
  its own ([architecture 008](docs/architecture/008-a-cdp-read-timeout-closes-the-session.md)); the
  DELETE takes options.
- A session's TLS pin is no longer registered in sandhi's per-endpoint table. Only a program that
  called sandhi's own RPC verbs on the same endpoint would notice.
- `dist/yantra.deps` lists 15 leaves, one more: `atomic`, which `alloc` already brings.
- `lib/` is re-synced to cyrius 6.8.0's snapshot (`cyrius.lock` re-locked, 125 files).

### Corrected

- [1.2.1] below, and [ADR 0005](docs/adr/0005-remote-endpoints-need-tls.md), said a pin makes a
  self-signed endpoint reachable. It does not, and never did: the certificate must also chain to a
  CA the machine trusts and carry the host's name.

### Tests

- New, offline: `tests/kept_memory.tcyr` (89 rows), `tests/wd_fake_driver.tcyr` (36, against a
  forked fake driver) and `tests/cdp_reply_wait.tcyr` (21). `actionability` grows to 176,
  `protocol` to 115, `m8` to 84. Each fix has rows that fail on 1.3.2.
- The shared live cases gain the wrapped link, the dialog, the cut character and the many events.
  Live: Chromium 141 over CDP 126/126 (ecb) and Firefox 161 104/104 (Raspberry Pi). The offline
  suite passes on both machines. iOS 17/17 on ecb (iOS 27.0 simulator, Xcode 27.3, Appium 3.5.0).
  chromedriver, WebKit, Safari and Android pass in CI, the first run of the new dialog rows on them.
- CI installs geckodriver 0.37.1 by name. It asked GitHub's API for the latest without a token, and
  the Firefox job failed when the runner's address had used up its anonymous requests.
- CI's actions are at their latest stable majors, all on Node 24. `setup-chrome` v2 installs Chrome
  for Testing: chromium-smoke passes on 159, 126/126.

## [1.3.2] - 2026-12-20

`yantra_exit` ends the process: on agnos, and once a thread has started. **Pin: cyrius 6.7.24** (was 6.7.19). The
public API is unchanged.

### Fixed

- **`yantra_exit(code)` did not always end the program.** It tore the sessions down and then issued a raw
  `syscall(60, code)`: x86 Linux's `exit(2)`, which ends only the calling thread, so a program that had started a
  thread kept running with its main thread gone; and on agnos 60 is another call (`SYS_WINSIZE`), so `yantra_exit`
  returned and the program went on past it. It now exits through `sys_exit_group(code)`, the stdlib's process exit
  on every target. A single-threaded program on Linux, macOS, Windows or cx exits as before. Found by cyrius
  6.8.0's slot-open review (the agnos half read from the generated code, not run on agnos). Rows:
  `tests/exit_ends_process.tcyr` (a forked child starts a thread that never ends and calls `yantra_exit(7)`: it ends
  within 5 s with 7; at 1.3.1 R1 and R2 fail and the child is killed), and cyrius's agnos gate, which checks the exit
  a program built for agnos emits for `yantra_exit`.

### Changed

- The pin moves to cyrius 6.7.24, and `lib/` is re-synced to its snapshot (`cyrius lib sync --full --relock`;
  `cyrius.lock` re-locked, 124 files).

## [1.3.1] - 2026-12-12

An `alloc_reset()` empties the session registry. **Pin: cyrius 6.7.19** (was 6.7.18): the registry uses 6.7.19's
`_alloc_unscoped` and the cx / agnos heap-reset counts. The public API is unchanged.

### Fixed

- **The session registry no longer writes into the program's memory after `alloc_reset()`.** Its slot array was
  `alloc()`'d once and kept, so a reset zeroed it and handed its memory to the program's next allocations while
  `_yantra_register` still wrote there; and its entries named sessions the same reset had freed, which
  `yantra_teardown_all` would then have closed. The decision (the cyrius maintainer, 2026-12-12): **a reset empties
  the registry.** The array is now memory no reset or `alloc_push` scope takes — a private mapping natively, the
  global heap on cx / agnos — and every reader (`_yantra_register`, `_yantra_unregister`,
  `yantra_open_session_count`, `yantra_teardown_all`) asks `_yantra_reg_live()` first: when a reset has happened
  since the array was taken, the registry is forgotten and the next registration starts a new one. A reset is
  seen natively through an 8-byte global-heap sentinel holding a magic tied to its own address (a reset zeroes and
  re-issues that memory), and on cx / agnos through the heap's reset count. A program that resets the heap
  closes its sessions first; a session left open across a reset is no longer torn down by `yantra_exit`. Found by
  cyrius 6.7.19's iotls lane (cyrius
  `docs/development/issues/2026-12-11-niyama-matcher-memos-do-not-survive-alloc-reset.md`, its second half).
  Rows: `tests/m5.tcyr` R1 – R4 (register two stand-in handles, reset, plant 64 KiB: the registry reads empty, a
  registration starts a new one, no planted word changed, unregister empties it); at 1.3.0 three of them fail
  (the stale array read the plant as 64 sessions); 23 / 23.

### Changed

- The pin moves to cyrius 6.7.19, and `lib/` is re-synced to its snapshot (`cyrius lib sync --full`;
  `cyrius.lock` re-locked).

## [1.3.0] - 2026-12-06

Minor release: the four decisions the 1.2.1 audit left for a minor, taken as recommended:
- real mouse input for CDP clicks;
- TLS for remote endpoints;
- pins bound to their endpoint;
- `text:` as one substring rule on every platform.

The pin stays at cyrius **6.7.18**. Decisions: [ADR 0003](docs/adr/0003-auto-wait-means-actionability.md)
(1.3.0 amendment), [ADR 0005](docs/adr/0005-remote-endpoints-need-tls.md) and
[ADR 0006](docs/adr/0006-text-selector-is-a-substring-match.md).

### Breaking

Nothing is renamed or removed. Three behaviour changes can fail an existing test:

- **Plain HTTP to a remote WebDriver or Appium endpoint is refused at open** with
  `YANTRA_ERR_CONNECT`, before any connection is made. It was used silently, with typed text and
  page sources in clear.
  - "This machine" means an IPv4 literal in `127.0.0.0/8`, or `localhost`, which plain HTTP now
    dials as `127.0.0.1`.
  - sandhi resolves every other name over DNS, with no `/etc/hosts`. So a name such as
    `127.attacker.example`, or `::1`, counts as remote.
  **Migrate:** `yantra_web_set_tls(1)` / `yantra_mobile_set_tls(1)` for HTTPS against the
  system's CAs, a pin, or `yantra_web_allow_plaintext(1)` / `yantra_mobile_allow_plaintext(1)`
  to keep plain HTTP on purpose.
- **`text:` on mobile is a substring match, as on the web.** Android uses
  `UiSelector().textContains`, iOS `label` / `name` / `value CONTAINS`; through 1.2.1 they were
  exact. A short `text:` can now match a longer label first (`text:OK` may find "OK Google").
  **Migrate:** a more specific string, or `@id/` / `~`.
- **`yantra_click` over CDP is real mouse input.** It sends `Input.dispatchMouseEvent` move,
  press and release at the checked centre. Through 1.2.1 it was a JS `click()`.
  - The page now sees trusted events, mousedown / pointerdown / mouseup first, and focus moving.
    That is what WebDriver and Playwright have always sent.
  - A page that relied on the untrusted click, for example a handler that ignored `isTrusted`
    events, now reacts.
  - The pointer stays where the click left it, as after a user's click or WebDriver's Element
    Click. A `:hover` menu or tooltip the click opened stays open and can cover the next
    element, which then fails as "covered by another element".
  - **Migrate:** `yantra_click_now` keeps the JS `click()`. For a hover overlay, click something
    neutral first or close the overlay.

### Added

Eight verbs (50 → 58), each with a `yantra_web_…` and a `yantra_mobile_…` form:
- **`…_set_tls(on)`** — HTTPS without a pin, verified against the system's CAs and the host
  name. Suits cloud grids, whose certificates rotate. `set_tls(0)` returns to plain HTTP and
  drops any pin.
- **`…_allow_plaintext(on)`** — the opt-in for plain HTTP to a remote endpoint.
- **`…_set_tls_pin_bound_ed25519(desc, sig, pk)` / `…_set_tls_pin_bound_hybrid(...)`** — a
  sigil-signed descriptor (`yantra-pin-v1`, `host:port`, the SPKI SHA-256, `not_after` in Unix
  seconds), with the signature covering all of it.
  - An open to another host or port, or after `not_after`, fails with `YANTRA_ERR_VERIFY`. A
    machine whose wall clock cannot be read fails closed.
  - The bare-hash pin verbs stay, unchanged.

### Changed

- **CDP click cost is unchanged.** The press and release are sent right behind the move before
  any reply is read. Chromium holds a move for the next animation frame, and awaiting it alone
  cost a frame. A click is 33.3 ms, the same as 1.2.1's JS click and Playwright's.
- A new internal `Transport.click_now` method carries the `_now` verbs' click: CDP's JS
  `click()`, WebDriver's Element Click.
- A click that finds something else at the element's centre sends nothing and waits on, even
  when a re-check would pass: the cover may already be gone. At the deadline it is
  NOT_ACTIONABLE, "covered by another element".

### Review

A one-round adversarial review of this diff raised 11 issues: 10 were confirmed and fixed here,
and 1 was refuted. The serious one: the loopback test accepted any host starting with `127.`. A
DNS name like `127.attacker.example` would have been dialled in plain HTTP. Loopback is now an
IPv4 literal that sandhi dials without DNS, plus `localhost`, rewritten to `127.0.0.1`. The others:
- a bound pin's host could hold URL delimiters that change the port dialled;
- the open-path refusal rows passed with the refusal deleted;
- a briefly covered click failed as ACTION instead of waiting;
- hover persistence went undocumented;
- an iOS row cut a UTF-8 character;
- four doc slips.

### Tests

- **`tests/m8.tcyr`** goes from 26 to 83 rows:
  - bound pins: parsing, host / port / case, a tampered signature, expiry, a bad port, a base64
    hash, another descriptor version, a bare pin replacing a bound one;
  - the remote-endpoint rules: loopback detection (`127.` names refused), localhost dialled as
    127.0.0.1, refusal before any connection on both surfaces (checked by message), `set_tls`,
    `allow_plaintext`, and a descriptor host cut short at `/`.
- **`tests/protocol.tcyr`** goes from 92 to 100 rows: the mouse command JSON and the
  click-point script.
- **`tests/actionability.tcyr`** goes from 165 to 172 rows:
  - the `_now` verbs use the transport's no-check click;
  - a click covered at click time waits on, and fails as covered at the deadline.
- **e2e:**
  - The shared web cases prove the click is real input on every backend: `isTrusted`, a
    mousedown first, and focus moving to a clicked input.
  - Over CDP, `click_now` stays an untrusted JS click.
  - Mutation-checked: with the JS click back in `yantra_click`, the three rows fail.
  - iOS adds a `text:` prefix match.

### Verification

- **Unit tests**, all files: actionability 172, protocol 100, m8 83, cdp_close_once 8, m5 14,
  cdp_nodelay 6, cdp_http_short_send 4, open_retry_backoff 3, yantra 5, and the fuzz harness.
- **Static checks and builds:** `cyrius lint --strict` and `fmt --check` are clean. These also
  pass:
  - the bundle (3,502 lines) and the raw-include test;
  - the undefined-function check (23 files plus 3 examples);
  - the `--win`, `--agnos` and `--aarch64` smoke builds, and the `CYRIUS_DCE=1` build.
- **Live e2e:**
  - Chromium over CDP 100/100 and chromedriver 83/83 (Chromium 158).
  - On ecb: iOS 17/17 (iPhone 17 / iOS 26.5, headless; the `text:` prefix row included) and
    Safari 83/83 (Safari 27.2; the real-input rows included).
  - Every unit test file also passes natively on ecb (arm64 macOS), and actionability, protocol
    and m8 as PE under wine and aarch64 under qemu.
  - Firefox, WebKit and Android are CI's.
- **Benchmark:** CDP click (actionable, real input) 33.3 ms, flow 49.8 ms.

## [1.2.1] - 2026-12-06

Patch release: the P(-1) sweep. Ten independent auditors read 1.2.0 and found 94 distinct
defects. 74 are fixed, 6 are partly fixed and 1 is mitigated, with the real fix filed upstream;
13 are deferred or won't-fix, each with its reason. A one-round adversarial review of this diff
followed. It raised 17 issues: 16 were confirmed and fixed here, and 1 was refuted. Details and
the full table: [docs/audit/2026-12-06-audit.md](docs/audit/2026-12-06-audit.md).
The pin stays at cyrius **6.7.18**. No verb is added, renamed or removed.

### Breaking (bug fixes that change behaviour)

Each of these fixes a defect, and each can fail a test written against the old behaviour.

- **`yantra_type` replaces the field's value on every backend.** Over WebDriver it used to
  append: `"bob"` + `"alice"` became `"bobalice"`, where CDP gave `"alice"`.
  - A browser field is emptied by script before the keys go in; an Appium field by W3C Element
    Clear. **Migrate:** to append, type the whole text.
- **`yantra_navigate` over CDP returns 0 with `YANTRA_ERR_NAV`** in three cases where it used to
  return 1:
  - the navigation failed (an error reply, or `net::ERR_*` such as a refused connection; an
    HTTP error status still loads, as over WebDriver);
  - the page did not reach `readyState` "complete" within 30 s (Playwright's navigation
    timeout). It used to return 1 after the 5 s element wait.
  - A 204 response, a download, or a navigation another one replaced (`net::ERR_ABORTED`) is
    still success, as over WebDriver. A session that dies while the page loads fails at once
    with `YANTRA_ERR_CONNECT`.
- **`yantra_attr` over WebDriver reads `getAttribute`, as CDP always did.** W3C Get Element
  Attribute answered `"https://host/p"` for `href="/p"`, `"true"` for a bare `disabled`, and,
  in chromedriver, a live property for `value`. Appium is unchanged.
- **`yantra_eval_bool` counts truthiness and awaits a promise on every backend.** CDP counted
  only a JSON `true`, so a count of 3 was 0 there and 1 over WebDriver. WebDriver counted a
  promise as true, being an object. Over CDP the script is still evaluated as written, so a
  statement list still works there.
- **A dead session or an invalid selector fails at once**, instead of waiting 5 s and reporting
  `YANTRA_ERR_NO_ELEMENT`:
  - a closed session, a lost connection, a crashed driver, or "invalid session id" gives
    `YANTRA_ERR_CONNECT` ("the browser or driver no longer answers");
  - a selector the browser or driver refuses gives `YANTRA_ERR_ACTION` ("invalid selector").
  - `yantra_is_visible` / `yantra_is_enabled` set these too.
- **A failed WebDriver open reports why.** A driver that refused the session gives
  `YANTRA_ERR_SESSION` (it was `CONNECT`) and is not retried (it relaunched the browser four
  times). An Appium server that cannot be reached gives `YANTRA_ERR_CONNECT` (it was `SESSION`).
  A `POST /session` that timed out is not retried. The message carries the stage, the HTTP
  status and the driver's own reason.
- **Each `yantra_web_open("chromium")` opens a page of its own** (`PUT /json/new`) and closes it
  at `yantra_close`. Every session used to attach to the first page `/json` listed, so two
  sessions drove one tab. An endpoint that cannot create targets falls back to the old
  behaviour.
- **A JS dialog is dismissed over CDP**, as WebDriver's default does; a `beforeunload` prompt is
  accepted. It used to block the call until the read timed out, which killed the session.
- **A TLS pin must be a SHA-256 hex digest**: 64 hex digits, with optional `:` separators.
  Anything else fails at set time with `YANTRA_ERR_VERIFY`. It used to be accepted, and every
  connection then failed.

### Fixed

- **Selectors** (the roadmap's `text:` item, which turned out to be wider):
  - On CDP, `/xpath`, `text:v` and `@id/v` never matched: every selector went to
    `querySelector`, which throws on them.
  - Over WebDriver:
    - `@id/v` used a locator strategy W3C does not have;
    - `text:` broke on an apostrophe;
    - `text:` tested only an element's first text node.
  - On iOS, `text:` sent the Android-only UiSelector strategy.
  - Every web backend now shares one translation to XPath, with literals that survive both
    quote kinds. `text:v` matches an element in `<body>` (not a script, style or noscript) with
    a text node of its own containing `v`. On iOS, `text:v` is an element whose label, name or
    value is `v`.
- **The wait loop:**
  - An op that fails because the page changed between the check and the act now waits again.
    "The page changed" means the element was replaced, detached or covered, and the re-check
    no longer passes. It used to be an ACTION failure, or for `attr` a wrong "absent" (the
    roadmap's detach item, for every backend).
  - The reason from the last pass that matched survives a final pass that did not.
  - Passes start 5 ms apart from their starts, so a click check's two frames are not followed
    by another 5 ms sleep.
  - Retries after a failed op back off from 5 ms to 100 ms, so a page that keeps changing under
    the act is not hammered.
  - `click_now` / `tap_now` report `NO_ELEMENT` for a missing element; over CDP they said
    "click failed".
- **CDP:**
  - **`yantra_web_open("chromium")` took 5 s, in every release.** Chromium's DevTools HTTP
    server keeps the connection open after its reply, so the discovery read waited out its 5 s
    timeout. It now stops at `Content-Length`: open takes ~24 ms (5.3 s in 1.2.0).
  - A reply bayan could not parse, or a ping or pong frame, no longer ends the wait as a lost
    connection.
  - A failed send closes the session instead of waiting out the timeout. A session whose first
    command fails is not handed out.
  - The socket read timeout is 30 s, so a slow page's navigate no longer kills the session.
    That a read timeout is fatal at all is lib/ws.cyr's: filed upstream.
  - A thrown value is no longer returned as the result.
  - Typing sets the value through the prototype's setter, so React's value tracker sees the
    change and `onChange` runs. A contenteditable element is typed into. An element with no
    value fails instead of reporting success.
  - A click on an SVG element dispatches a click event (SVG has no `click()`). `yantra_text` of
    an SVG element reads `textContent`.
  - The hit test accepts a hit anywhere inside a `<label>` for the element (a styled checkbox).
    It measures the viewport without its scrollbars, and correctly in quirks mode, where the
    root's client size is the document's.
  - A form control inside a contenteditable container is typed into as a form control.
  - Discovery:
    - checks for a 200 status;
    - retries an `EINTR` read;
    - no longer dereferences a non-string `type`;
    - starts at 16 KiB, not 256 KiB per attempt.
  - A second `yantra_close` closed the socket's number again, by then possibly another
    session's.
- **WebDriver / Appium:**
  - A failed `text` or `attr` re-checks the element with a real call, so a stale element waits
    again instead of reading as a failed read or an absent attribute.
  - **Every call is bounded and capped:**
    - a 15 s connect;
    - 60 s, or 330 s for calls that can wait on a page load;
    - replies capped at 256 KiB, or 16 MiB for page source, scripts and text.
    - Through 1.2.0 a stalled driver blocked the test for ever, and a page source over
      256 KiB came back 0 with no error. Only the session DELETE is still unbounded: sandhi has
      no DELETE with options.
  - Element and session ids are decoded (they were raw JSON tokens). Older Appium's `ELEMENT`
    key is read.
  - The text-attached check costs no round trip (one execute per `text` / `attr`), and the
    check script is built once per mode. Request bodies are built in the session's arena.
  - `eval_str` / `eval_bool` accept a trailing `;` or `// comment`.
  - An Appium attribute name is percent-encoded. `"data-a?b"` used to read attribute `data-a`.
  - The Appium open budget is always a minute past the iOS WDA launch timeout. It was a fixed
    7 min, which cut off a raised WDA timeout mid-build.
  - `yantra_mobile_source` sets `YANTRA_ERR_ACTION` when it fails.
- **Elsewhere:**
  - The session registry grows past 64 sessions. A 65th was silently never torn down.
  - The host, iOS device, UDID and prebuilt-WDA setters keep a copy of their string. A null
    host restores 127.0.0.1.
  - `yantra_navigate(s, 0)`, `yantra_eval_*(s, 0)` and `yantra_mobile_open(0, …)` set
    `YANTRA_ERR_NULL`. The first two and the third with a null platform used to crash, and a
    null app id was sent as `""`.
  - `yantra_url` sets `YANTRA_ERR_ACTION` when it fails, and `url` and `eval_*` clear the last
    error.
  - Every verb opens a trace span.
  - An out-of-range WebDriver port no longer writes past the base-URL buffer.

### Security

- **The mobile `POST /session` carries the endpoint's TLS pin.** It went out with default
  trust, so a CA-issued MITM certificate passed, and a self-signed pinned endpoint could not be
  opened at all.
- **A pin that cannot be registered fails the open** with `YANTRA_ERR_VERIFY`; sandhi's
  registry holds 16 endpoints. The 17th pinned endpoint used to connect unpinned.
- **Pins are validated** as SHA-256 hex digests (see Breaking).
- Every WebDriver call now carries the pin on its own options; the registry is used only for
  the session's DELETE.

### Performance

Memory left on the global heap per operation, from `programs/benchmarks.cyr` (which now prints
it and takes the browser as its argument). Each session's commands now run in an arena that is
reset per command:

| | 1.2.0 | 1.2.1 |
|---|---|---|
| CDP click (actionable) | 9,652 B | 164 B |
| CDP type | 10,248 B | 151 B |
| CDP navigate + click + assert | 21,880 B | 1,524 B |
| WebDriver navigate | 532,112 B | 464 B |
| WebDriver click (actionable) | 808,388 B | 1,504 B |
| WebDriver navigate + click + assert | 1,607,144 B | 2,400 B |

`yantra_web_open("chromium")` is ~24 ms (5.3 s in every earlier release), and `yantra_close` of
it ~1 ms.

What WebDriver still leaves (0.5–5 KB) is sandhi's per-connection state, which uses the global
heap even on its `_a` paths (filed). Round-trip times are unchanged: CDP click 33.2 ms, flow
49.6 ms. WebDriver `type` costs one more round trip (~22 ms vs 18.4 ms) for emptying the field.

### Tests

- **New `tests/protocol.tcyr`** (92 rows, offline):
  - CDP escaping sizes, raw reply ids, dialog events and discovery parsing;
  - JS wrapping;
  - WebDriver reply decoding and failure classification, built on sandhi's own response
    struct;
  - the open-failure mapping, URL bounds, percent-encoding and the setters' copies.
- **`tests/actionability.tcyr`** goes from 60 to 165 rows:
  - the re-wait, and the fatal answers;
  - the kept reason, and `click_now`'s error;
  - the registry past 64 sessions, and the new null guards;
  - the page check's numbers, and the selector translation for all three dialects;
  - escaping of typed text and attribute names.
- **`tests/m8.tcyr`** adds the pin-format rows. **`tests/cdp_close_once.tcyr`** adds a second
  close, which must close nothing.
- **`tests/yantra.tcyr`** checks `yantra_version()` against `VERSION`.
- **`tests/yantra.fcyr`** fuzzes the JSON escaper (it ignored its input).
- **e2e:**
  - The shared web cases add `click_now` on every backend, replace-on-type (a pre-filled field, a React-style tracked field,
    a contenteditable), attr `href` / `disabled`, eval truthiness, promises and trailing `;`,
    an invalid selector failing at once, a CDP dialog, and a closed session failing at once.
  - Their timers are 600 ms, so a slow driver's first check cannot miss the change.
  - Chromium adds a closed-port URL and two sessions on two pages. iOS adds `text:`, `~` and
    a closed session.
  - Also: a button below the fold in quirks mode, an input inside a contenteditable, and a
    CDP statement-list `eval_bool`.
- Mutation-checked:
  - the re-wait, the re-check and the XPath literal;
  - the escape sizing, the failure classification and the retry rule;
  - close-once.

### CI and docs

- **CI:**
  - `cyrius lint --strict` (plain lint exits 0 on warnings).
  - The unit tests run as a glob, so a new test cannot be left off a list.
  - A fuzz step.
  - The `examples/` consumer files are built against `dist/yantra.cyr`.
  - The release job checks that `VERSION`, `yantra_version()` and the CHANGELOG header agree.
- **Docs:**
  - The guides' selector tables match the code.
  - The examples' invalid XPath is fixed.
  - The README's canonical test returns `assert_summary()`; it exited 0 on a failed assertion.
  - Getting-started no longer says `eval_str` waits.
  - Stale status counts are replaced.
  - [ADR 0003](docs/adr/0003-auto-wait-means-actionability.md) records the 1.2.1 wait rules.
  - Architecture [007](docs/architecture/007-sandhi-webdriver-verbs-take-no-options.md) explains
    why the W3C requests are yantra's own; [008](docs/architecture/008-a-cdp-read-timeout-closes-the-session.md)
    explains why the CDP read backstop is 30 s.

### Filed upstream

In `cyrius/docs/development/issues/`:
- lib/ws.cyr: a read timeout between frames marks the connection closed.
- sandhi: its RPC calls take no options (timeouts, caps, a pool, DELETE).
- The stdlib vendors yantra 1.0.11 as `lib/yantra.cyr`.

### Verification

- **Unit tests**, all files: actionability 165, protocol 92, m8 26, cdp_close_once 8, m5 14,
  cdp_nodelay 6, cdp_http_short_send 4, open_retry_backoff 3, yantra 5, and the fuzz harness.
  - actionability, protocol and m8 also pass as PE under wine and as aarch64 under qemu.
- **Static checks:** `cyrius lint --strict` and `fmt --check` are clean on every `src/` and
  `programs/` file.
- **Smoke builds:** `--win`, `--agnos` and `--aarch64` link.
- **Bundle:** `distlib` builds, the raw-include test passes, and the undefined-function check
  covers 23 files plus 3 examples.
- **Live e2e:**
  - Chromium over CDP 93/93 and chromedriver 78/78 (Chromium 158);
  - on ecb: iOS 16/16 (iPhone 17 / iOS 26.5, headless) and Safari 78/78 (Safari 27.2);
  - every unit test file also passes natively on ecb (arm64 macOS);
  - Firefox, WebKit and Android are CI's.

## [1.2.0] - 2026-12-06

Minor release: the roadmap release. It ships the three 1.x roadmap items (actionability
auto-wait, the Safari e2e, the element-state verbs) and the cyrius 6.7.x adoption list (enum /
`const`, `loop` / `break`, if-expressions, the `Transport` trait). The pin stays at cyrius
**6.7.18**. Decisions: [ADR 0003](docs/adr/0003-auto-wait-means-actionability.md) and
[ADR 0004](docs/adr/0004-transport-trait.md).

### Breaking

Nothing is renamed or removed, and every verb keeps its signature. Three behaviour changes can
still fail an existing test:

- **Auto-wait now waits for the element to be actionable, not just to exist.** A click or tap on
  a hidden, disabled, still-animating or covered element, or a type into a disabled or
  read-only one, now waits up to 5 s. It then fails with `YANTRA_ERR_NOT_ACTIONABLE` where it
  used to act.
  - Over CDP it used to dispatch a JS `click()` / set `.value` regardless.
  - Over WebDriver the driver refused the call ("not interactable" / "click intercepted") and
    yantra reported `YANTRA_ERR_ACTION`.
  - **Migrate:** wait for the state your test meant, or use `yantra_click_now` /
    `yantra_tap_now` to act without the checks.
- **`YANTRA_ERR_*` / `YANTRA_OK` are `enum YantraError` members, and the other public tags are
  `const`.** The tags are `YANTRA_KIND_WEB`, `YANTRA_KIND_MOBILE`, `YANTRA_FLAG_AUTOWAIT`,
  `YANTRA_TP_CDP` and `YANTRA_TP_WD`. Reading them is unchanged.
  - Assigning to one, or taking its address (`&YANTRA_ERR_NULL`), no longer compiles.
  - A consumer's own top-level `var` of the same name now clashes.
  - **Migrate:** use a variable of your own.
- **Consumers who include the `src/` modules directly** (not `dist/yantra.cyr`) must add
  `include "src/protocol/transport.cyr"` after `src/protocol/webdriver.cyr`. The bundle already
  carries it.

### Added

- **`yantra_text(s, sel)`** — the element's rendered text: `innerText` in every browser (CDP
  evaluates it, WebDriver runs it through execute), W3C Get Element Text on Appium. It waits for
  the selector to match. WebDriver's own Get Element Text isn't used for browsers because the
  drivers disagree: safaridriver drops a `<br>`'s newline and chromedriver keeps it
  ([architecture 006](docs/architecture/006-safaridriver-must-launch-safari.md)).
- **`yantra_attr(s, sel, name)`** — an attribute's value. It waits for the selector to match,
  and returns 0 with `YANTRA_OK` when the attribute is absent.
- **`yantra_is_visible(s, sel)` / `yantra_is_enabled(s, sel)`** — 1/0 at once, with no wait.
  Nothing matching is a plain 0 for `is_visible`, and 0 with `YANTRA_ERR_NO_ELEMENT` for
  `is_enabled`. The verb count goes 46 → 50.
- **`YANTRA_ERR_NOT_ACTIONABLE` (9).** `yantra_last_error_str()` names the reason: `hidden`,
  `disabled`, `readonly`, `still moving`, or `covered by another element`.
- **The Safari e2e:** `tests/e2e/safari-smoke.tcyr` (the WebDriver flow plus the shared cases,
  through safaridriver on 4445) and a gating `e2e-safari` CI job on macos-latest. **44/44 live
  on ecb** (Safari 27.2). Quit Safari before a local run: safaridriver must launch Safari itself
  ([architecture 006](docs/architecture/006-safaridriver-must-launch-safari.md)).
- **`tests/actionability.tcyr`** (60 rows, offline, in CI) drives the real wait loop and every
  verb through a scripted fake `Transport`:
  - ready on the third check;
  - NO_ELEMENT vs NOT_ACTIONABLE, with the reason;
  - a 60 ms check against a 300 ms budget stops near 300 ms;
  - `_now` and `is_*` never wait;
  - each verb's check mode;
  - the builders' escaping.

  Three mutations were run, and each fails the rows it names in the file's header.
- **`tests/e2e/web-cases.cyr`**, run by every web smoke (Chromium, Chrome, Firefox, WebKit,
  Safari). Each case schedules a change 200 ms out and checks that the verb waited for it:
  - a button shown later;
  - an input enabled later;
  - a button that animates for 400 ms;
  - a button under an overlay that is then removed.

  Each case records what was true when its event landed, because over CDP a JS click lands on
  a hidden button and a value lands in a disabled input. Also covered:
  - a never-visible button fails with NOT_ACTIONABLE "hidden" at ~5 s;
  - over CDP, `click_now` still clicks it;
  - the four new verbs;
  - decoded `eval_str`.

  With every check forced to READY (1.1.0's wait), the CDP smoke fails 16 rows and the
  chromedriver smoke 14.
- **Android / iOS smokes:** the tapped row is displayed and enabled; `attr` and `text` read back;
  `is_visible` of nothing is 0; the page source is decoded XML.

### Changed

- **How the wait checks, per mode:**
  - **click / tap:** visible, stable (the same box on two consecutive animation frames), enabled
    (not `:disabled`), and receives events (`elementFromPoint` at the centre is the element, a
    descendant of it, or a label for it, after scrolling it into view);
  - **type:** visible, enabled, and not `readOnly`.

  On the web it is one page-JS function for both transports: CDP runs it on
  `document.querySelector`, WebDriver through `execute/sync` with the element as
  `arguments[0]`. Appium reads `/displayed` and `/enabled` (two round trips, with no stability
  or hit test).
- **The wait is a 5 s deadline on the monotonic clock.** Through 1.1.0 it was 1000 passes 5 ms
  apart, which is 5 s only when a pass costs nothing. With a round trip per pass, a wait could
  run far longer. `_web_wait_ready` uses the same deadline.
- **Verbs dispatch through a `Transport` trait** (ADR 0004). Each session holds its protocol
  handle as a `dyn Transport`, and each verb has one body.
  - A session is 48 bytes, not 32. Offsets +0 to +24 are unchanged, so `yantra_session_kind` /
    `_backend` / `_flags` read what they always did.
  - The trait, `YantraSession` and both impls are in the new `src/protocol/transport.cyr`
    (`[lib] modules`: … webdriver → **transport** → web …). One module only because cyrius
    6.7.18's per-module lint refuses a cross-module `impl`.
  - The WebDriver locator dialect moved to `webdriver.cyr` (`_wd_sel_*`), and the CDP page-JS
    builders to `cdp.cyr` (`_cdp_js_*`).
- **The `_now` verbs and `yantra_tap_now` set the last error.**
  - `NO_ELEMENT` when nothing matched (over WebDriver / Appium);
  - `ACTION` when the act failed;
  - `NULL` for a null session or selector.

  Through 1.1.0, `yantra_tap_now` set none of these.
- **Null arguments set `YANTRA_ERR_NULL` where they used to reach the protocol:** a null
  selector to any element verb, a null text to `yantra_type`, a null browser to
  `yantra_web_open`.
- **6.7.x syntax:**
  - `loop` / `break` replace the emulated breaks (`tries = LIMIT; continue;`, `go` / `done` /
    `found` flags);
  - classic `for` loops in the registry;
  - if-expressions in the locator choice and the wait.
- **`cdp_eval_str` returns 0 for a value that isn't a string** (null, undefined, a number), as
  WebDriver's path now does.
- **Benchmarks** (re-measured, Chromium 158, Playwright 1.65.2 on the same box):
  - click ~33.3 ms vs ~33.5 ms, now at parity, since both run the actionability checks;
  - the navigate+click+assert flow ~49.8 ms vs ~67.3 ms (~1.35×);
  - eval ~2.7×, type ~5×.

  Through 1.1.0 the flow read ~3×, because yantra's click skipped those checks. state.md, the
  README and a dated correction note in `docs/articles/draw-the-line-after.md` say so. iOS on
  ecb: source ~458 ms and one tap ~1.10 s, both the same as June.
- **`scripts/ci/no-undefined-fns.sh`:** the floor goes 19 → 22 files.
- **CLAUDE.md:** the "`break` with `var` is unreliable" convention is retired (verified on 6.7.18
  for x86_64, aarch64 and PE). The module list gains `transport.cyr` and loses the never-written
  `appium.cyr`.
- **Roadmap:** the three 1.x items and the 6.7.x list are struck. There is a new § 1.2.1 (the
  P(-1) sweep, seeded with what 1.2.0 noticed) and a new § "Repair after cyrius fixes".
- `yantra_version()` returns `"1.2.0"`.

### Fixed

- **WebDriver and Appium string values came back as raw JSON tokens.** `yantra_eval_str`,
  `yantra_url` and `yantra_mobile_source` read the response's `value` with
  `sandhi_json_get_string`, which returns the token's bytes:
  - escapes stay undecoded (`a\nb`, `\"`);
  - a JSON `null` comes back as the text `"null"`.

  So an iOS page source came back with 3,556 `\"` sequences in it. Every value is now read with
  bayan's tree parser, as CDP's are: strings are decoded, and anything that isn't a string is
  0.
- **`yantra_mobile_source` on a browser session** read the CDP handle as a WebDriver one. It
  now sets `YANTRA_ERR_BROWSER` ("not a mobile session") and returns 0.

### Filed upstream (cyrius `docs/development/issues/`)

- `2026-12-06-lint-refuses-impl-of-a-sibling-module-trait.md` — why `transport.cyr` holds
  every impl.
- `2026-12-06-return-of-a-dyn-field-is-refused.md` — why `_yantra_t` copies the field into a
  local.
- `2026-12-06-sandhi-json-get-string-returns-the-raw-token.md` — the contract behind the
  WebDriver decoding fix.

The roadmap's "Repair after cyrius fixes" undoes the first two workarounds once cyrius fixes
them.

### Verification

- **Unit tests:** all green — `yantra` 2, `m5` 14, `m8` 21, `cdp_http_short_send` 4,
  `cdp_nodelay` 6, `open_retry_backoff` 3, `cdp_close_once` 5, `actionability` 60, and
  `yantra_raw_include` 2 against the bundle.
- **Other targets:** `actionability`, `cdp_nodelay` and `m5` also pass as PE builds under wine,
  as aarch64 builds under qemu, and natively on arm64 macOS (ecb).
- **Static checks and builds:**
  - lint and fmt are clean over `src/` (including `src/protocol/`) and `programs/`;
  - bench runs, and the `CYRIUS_DCE=1` smoke build links;
  - `scripts/ci/no-undefined-fns.sh` reports 22 files clean;
  - the `--win`, `--agnos` and `--aarch64` smoke builds link, with no warnings in yantra's own
    files.
- **Bundle:** `dist/yantra.cyr` is 1,898 lines and carries the trait, both impls and the enum.
  `dist/yantra.deps` is 12 leaves.
- **Live e2e:**
  - Chromium (CDP) 48/48 and chromedriver 44/44, against a local headless Chromium 158;
  - iOS 11/11 on ecb (iPhone 17 / iOS 26.5 simulator, headless, Xcode 27.2, Appium 3.5.0);
  - **Safari 44/44 on ecb** (Safari 27.2): Safari's first green run. The first attempts timed
    out because Safari was already open; architecture 006.
- **Not verified live:** Firefox, WebKit and Android, which aren't run locally (no
  geckodriver, WebKitWebDriver or emulator here). CI runs them.

## [1.1.0] - 2026-12-06

Minor release. It moves the toolchain pin from cyrius **6.7.9** to **6.7.18** and re-vendors
the stdlib and the folds at that pin. The library sources do not change, apart from
`yantra_version()`. The public surface is unchanged.

### Changed

- **Toolchain pin 6.7.9 → 6.7.18.** `cyrius.lock` was re-locked with
  `cyrius lib sync --full --relock`: 113 rows, 66 lib rows moved, plus the toolchain row.
  `cyrius deps --verify` (113 verified) and `cyrius deps --locked` are clean.
- **Folds at the new pin:**
  - bayan 1.5.13 → 1.11.1
  - sandhi 1.10.9 → 1.13.7
  - sigil 3.13.11 → 3.13.15
  - sakshi 2.5.8 → 2.5.10
- **`cyrius distlib` needs no workaround.** On cyrius 6.7.11 it refused yantra's bundle, because
  `lib/ws.cyr` and `lib/ws_server.cyr` both declared the `WS_*` constants. cyrius 6.7.12 fixed
  that in `lib/`. On 6.7.18 the bundle builds with no change here.
  - `dist/yantra.deps` is still the same 12 leaves.
  - `dist/yantra.cyr` differs from the 1.0.11 bundle only in its two version strings.
- **Roadmap:** the 6.7.x language-adoption heading names the 6.7.18 pin.
- `yantra_version()` returns `"1.1.0"`.

### Fixed

- **The WebKit E2E job failed at its install step on Ubuntu 26.04.** `ubuntu-latest` moved to
  26.04 ("resolute"), which renamed `webkit2gtk-driver` to `webkitgtk-webdriver`. The new
  package is the same WebKitGTK 2.52.6 build and installs the same `/usr/bin/WebKitWebDriver`.
  `apt-get install webkit2gtk-driver` failed with "has no installation candidate" (exit 100).
  - The step now installs `webkitgtk-webdriver` when the image carries it, and
    `webkit2gtk-driver` otherwise. The same workflow therefore runs on a 24.04 or a 26.04
    image.
  - The step also fails early if `WebKitWebDriver` is not on `PATH`.

Tests (`yantra` 2, `m5` 14, `m8` 21, `cdp_http_short_send` 4, `cdp_nodelay` 6,
`open_retry_backoff` 3, `cdp_close_once` 5, `yantra_raw_include` 2) are green.
`scripts/ci/no-undefined-fns.sh` reports 19 files clean. Lint and fmt are clean over `src/` and
`programs/`, bench runs, and the `CYRIUS_DCE=1` smoke build links. The Chromium (CDP) E2E is
11/11 and the WebDriver E2E 9/9, against a local headless Chromium 158. The `--win`, `--agnos`
and `--aarch64` smoke builds link. The PE build of `tests/cdp_nodelay.tcyr` passes 6/6 under
wine. The PE builds warn on nothing in yantra's own files. They print six warnings, all from
`lib/dynlib.cyr` and `lib/fdlopen.cyr` (cyrius
`docs/development/issues/2026-11-11-fdlopen-dynlib-raw-syscalls-warn-on-every-pe-build.md`).
The Firefox, WebKit, Android and iOS E2E were not run locally; CI runs them.

## [1.0.11] - 2026-10-11

Patch release. It moves the toolchain pin to cyrius **6.7.9** and adopts that release's
`sock_set_nodelay`, so the CDP transport sets TCP_NODELAY on Windows for the first time. This
closes the "TCP_NODELAY on Windows" roadmap item (cyrius
`docs/development/issues/archived/2026-10-08-sock-set-nodelay-windows-route.md`).

### Fixed

- **The CDP socket never had TCP_NODELAY on Windows.** `_cdp_set_nodelay` called the stdlib's
  raw `sys_setsockopt(fd, 6, 1, &one, 4)`. On Windows that wrapper is a stub that returns -38,
  so Nagle stayed on and each CDP round trip could pay the ~40 ms Nagle / delayed-ACK stall.
  `cdp_connect` ignores the result, so nothing reported it.
  - **The fix:** `_cdp_set_nodelay(fd)` is now `sock_set_nodelay(fd, 1)` (`lib/net.cyr`,
    cyrius 6.7.9). That helper uses ws2_32 `setsockopt` on Windows and `setsockopt`
    elsewhere. It returns 0 or -errno. On agnos it still returns -38 and makes no syscall.
  - **The result is still advisory.** `cdp_connect` ignores it, as before: a socket without
    NODELAY is only slower. Windows can now see 0 where it always saw -38. No caller
    branched on the -38.
  - **`tests/cdp_nodelay.tcyr`: 4 → 6 assertions.** A fresh socket reads TCP_NODELAY clear,
    and after the call getsockopt reads it set. So a call that returns 0 without setting the
    option fails.
    - With the 1.0.10 body, the PE build under wine fails two rows: "succeeds" (all 16 calls
      return -38) and "reads back set". The fixed PE build passes 6/6 under wine.
    - A body that returns 0 without a syscall fails "reads back set" and the bad-fd row on
      Linux.

### Changed

- **Toolchain pin 6.7.5 → 6.7.9.** `cyrius.lock` was re-locked with
  `cyrius lib sync --full --relock` (113 rows, 68 moved). `cyrius lib sync --full` and
  `cyrius deps --verify` (113 verified) are clean.
- **`dist/yantra.deps`: 13 → 12 leaves.** `syscalls` drops out. yantra's only direct use of it
  was `sys_setsockopt`. The bundle still reaches `lib/syscalls.cyr` through `net`, `alloc`,
  `chrono`, `ws` and `sigil`. Now: `sigil ws chrono sakshi string alloc sandhi str fmt bayan
  net result`. `dist/` is not tracked; CI builds it.
- **Roadmap:** the "TCP_NODELAY on Windows" item is struck as adopted.
- `yantra_version()` returns `"1.0.11"`.

Tests (`yantra` 2, `m5` 14, `m8` 21, `cdp_http_short_send` 4, `cdp_nodelay` 6,
`open_retry_backoff` 3, `cdp_close_once` 5, `yantra_raw_include` 2) are green.
`scripts/ci/no-undefined-fns.sh` reports 19 files clean. Lint and fmt are clean, and bench
runs. The Chromium (CDP) E2E is 11/11 and the WebDriver E2E 9/9, against a local headless
Chromium 153. The `--win`, `--agnos` and `--aarch64` smoke builds link, and the PE builds warn
on nothing in yantra's own files.

## [1.0.10] - 2026-10-11

Patch release. It fixes a defect that cyrius filed against this repo at its 6.7.6 fold
(cyrius `docs/development/issues/2026-10-08-yantra-tests-miss-security-include.md`). Only
tests, one program and CI change. The library modules do not, and the pin stays at cyrius
**6.7.5**.

### Fixed

- **Ten files built with two `undefined function` warnings.** Each named a cert-pin verifier:
  `yantra_tls_pin_verify_ed25519` and `yantra_tls_pin_verify_hybrid`.
  - `src/web.cyr` and `src/mobile.cyr` call those verifiers, which `src/security.cyr` defines.
  - Ten files included web / mobile but not security:
    - the six `tests/e2e/*-smoke.tcyr` files;
    - `tests/m5.tcyr`, `tests/cdp_close_once.tcyr` and `tests/open_retry_backoff.tcyr`;
    - `programs/benchmarks.cyr`.
  - No test reaches the verifiers, so every build was rc 0 and the results were right. But a
    standing warning that looks like a real one trains readers to skip it.
  - **The fix:** each of the ten files now includes `src/security.cyr` after
    `src/runtime.cyr`. That is the `[lib] modules` order, so the bundle (`dist/yantra.cyr`)
    has always had it.
- **New CI step, `scripts/ci/no-undefined-fns.sh`.**
  - It builds every `.tcyr`, `.bcyr` and `.fcyr` file under `tests/` and every program with
    `cyrius build`. It fails if a build prints `undefined function`, and names the file.
  - It runs after `cyrius distlib`, so it can also build `tests/yantra_raw_include.tcyr`.
  - It has a floor of 19 files, so a `find` that matches nothing fails.
  - Against 1.0.9 the step fails and names all ten files. With one include removed, it names
    that file.

### Changed

- `yantra_version()` returns `"1.0.10"`.

Tests (`yantra` 2, `m5` 14, `m8` 21, `cdp_http_short_send` 4, `cdp_nodelay` 4,
`open_retry_backoff` 3, `cdp_close_once` 5, `yantra_raw_include` 2) are green. The new step
reports 19 files clean. Lint and fmt are clean, and bench runs. The Chromium (CDP) and
WebDriver E2E pass against a local headless Chromium 153. The Firefox, WebKit, Android and
iOS E2E files change by one include line, and the new step builds each of them clean.

## [1.0.9] - 2026-10-08

Patch release in the W2 stdlib wave. It moves the toolchain pin to cyrius **6.7.5** and fixes
two defects that cyrius recorded on this repo's roadmap at its 6.6.20 closeout. A negative
backoff that becomes no backoff is a fix, not an API change.

### Fixed

- **`_yantra_sleep_ms` could hang the open retry, and did not sleep on Windows.** It was a
  raw `syscall(7, 0, 0, ms)`, i.e. `poll(NULL, 0, ms)`.
  - poll reads a negative timeout as "no limit". So `yantra_set_open_retry(n, -5)` made the
    first failed connect's backoff block for ever, on Linux and macOS.
  - syscall 7 is not routed on Windows: the PE build warned, and the call returned -38 without
    sleeping. So the open backoff and the 1000-try auto-wait loops spun there.
  - **The fix:** it now calls the stdlib's `sleep_ms` (`lib/chrono.cyr`), which clamps `ms`
    to 0..INT_MAX on every target and is `Sleep` on Windows. A negative backoff means no
    backoff.
  - **New `tests/open_retry_backoff.tcyr`**, wired into CI:
    - Linux: a forked child opens `chromium` against a refused port with
      `open_retry(2, -5)`, and the parent allows it 5 s. With the raw poll restored, the child
      hangs, is killed, and the row fails.
    - Every target: `_yantra_sleep_ms(200)` must block for at least 150 ms. On real Windows
      (cass), the pre-fix PE build fails this row and the fixed build passes it.
- **`cdp_close` closed the CDP socket twice.** It called `ws_close`, which closes the
  WebSocket's socket (since cyrius 6.6.20 through `sock_close` on every target), and then
  called `sock_close(cdp_fd(cdp))` on the same fd.
  - A single-threaded process saw only EBADF. In a threaded consumer, another thread could be
    handed that fd number between the two closes, and the second close then closed that
    thread's fd.
  - **The fix:** `ws_close`'s close is now the only one. `cdp_fd` stays as an accessor.
  - **New `tests/cdp_close_once.tcyr`**, wired into CI, plays that other thread: the session's
    WebSocket holds a socket, and the fd the second close would reach is a pipe the test owns.
    With the second close restored, the pipe's write fails with EBADF and the row fails.

### Changed

- **Toolchain pin 6.6.18 → 6.7.5.** `cyrius.lock` was re-locked with
  `cyrius lib sync --full --relock` (113 rows, 55 moved). `cyrius lib sync --full` and
  `cyrius deps --verify` are clean.
- **The six deprecated `json_v_obj_get` calls in `src/protocol/cdp.cyr` are now
  `bayan_json_v_obj_get_by_cstr`.** That is the function they always reached, so behaviour is
  unchanged. Deprecation warnings in the smoke build go from 6 to 0.
- **`_cdp_set_nodelay` drops its agnos arm.** Since cyrius 6.6.16 the agnos stdlib's
  `sys_setsockopt` is a stub that returns -ENOSYS (as Windows' does), so the portable call
  gives the same -38 there. The `--agnos`, `--win` and `--aarch64` smoke builds link.
- **cyrius security ids renumbered** per cyrius's 2026-10-08 ledger: CVE-53 →
  CYRIUS-2026-0011 and CVE-74 → CYRIUS-2026-0025, in this file, the roadmap, `state.md` and a
  test comment.
- **`dist/yantra.deps`: 23 → 14 compile-verified leaves.** `dist/` is not tracked; CI builds
  it.
  - Under 6.7.5 the bundle no longer needs `tls`, `thread`, `ct`, `freelist`, `random`,
    `thread_local`, `keccak`, `hashmap` or `async`, because the 6.6.19 refolds of sandhi and
    bayan carry their own requires.
  - `chrono` stays, and is now a direct need of `_yantra_sleep_ms`. At the pin-only commit
    the sidecar is 13 leaves.
  - Now: `sigil ws_server chrono sakshi string alloc sandhi str fmt ws bayan syscalls net
    result`.
- **Roadmap:** the cyrius pin-move notes (6.6.6, 6.6.16, 6.6.17, and the two 6.6.20 ones) are
  struck: adopted here or stale. A "cyrius 6.7.x language adoption" section places the later
  items:
  - Windows TCP_NODELAY, once cyrius ships `sock_set_nodelay`;
  - a `loop` / `break` sweep;
  - four optional if-expressions;
  - public consts or an enum (a minor release);
  - a Transport trait after `dyn`.
- `yantra_version()` returns `"1.0.9"`.

Tests (`yantra` 2, `m5` 14, `m8` 21, `cdp_http_short_send` 4, `cdp_nodelay` 4,
`open_retry_backoff` 3, `cdp_close_once` 5, `yantra_raw_include` 2) are green. Lint and fmt
are clean, and bench is 1/1. The Chromium (CDP) E2E is 11/11 against a local headless
Chromium 153.

## [1.0.8] - 2026-10-06

Patch release for the cyrius 6.6.18 sibling regeneration wave. Moves the toolchain pin to
cyrius **6.6.18**. No library code changed.

### Changed

- Toolchain pin **6.6.11 → 6.6.18**; `cyrius.lock` re-locked against the 6.6.18 snapshot
  (`cyrius lib sync --full --relock`, then `cyrius deps`). The vendored
  `lib/net.cyr` now sends on a socket with `sendto(MSG_NOSIGNAL)` (cyrius 6.6.16, CYRIUS-2026-0025), so
  the CDP transport's `sock_send_all` to a peer that has reset the connection returns -EPIPE
  instead of killing the process with SIGPIPE.
- **`dist/` is regenerated by the 6.6.18 `cyrius distlib`** (`dist/` is not tracked; CI builds
  it). The base sidecar `dist/yantra.deps` now lists exactly the stdlib leaves the
  compile-verify fixpoint proves the bundle needs: **28 → 23 leaves**.
  - Before (1.0.7): the 27 `[deps] stdlib` leaves plus `async` — syscalls alloc fmt io fs str
    string vec args hashmap process thread thread_local fnptr chrono tagged assert net ws bayan
    sandhi tls dynlib fdlopen mmap sakshi sigil async.
  - After: sigil ws_server sakshi string alloc sandhi str fmt ws bayan syscalls net result tls
    thread chrono ct freelist random thread_local keccak hashmap async.
  - Dropped (11): `args`, `assert`, `dynlib`, `fdlopen`, `fnptr`, `fs`, `io`, `mmap`,
    `process`, `tagged`, `vec`. Added (6, previously reached only transitively): `ct`,
    `freelist`, `keccak`, `random`, `result`, `ws_server`.
- **Every bundle now opens with a compile-verified `# Requires` block** (one
  `include "lib/<leaf>.cyr"` per sidecar leaf), so `include "dist/yantra.cyr"` alone compiles.
  New test `tests/yantra_raw_include.tcyr` includes only `lib/assert.cyr` and the bundle; CI
  builds it with `--no-deps` (no `[deps] stdlib` auto-prepend) right after `cyrius distlib`.
  Against the 1.0.7 bundle it does not compile (`WS_OPEN`, `is_err_result` undefined).
- `yantra_version()` returns `"1.0.8"`.

### Fixed

- **`tests/cdp_http_short_send.tcyr` went red on the new pin, against a correct
  `_cdp_http_get`.** Its seccomp filter forced the failed request write by answering `write()`
  with -EPIPE; since cyrius 6.6.16 the socket send is `sendto()`, so the request went out and
  the row read exit 20. The filter now answers `write()` and `sendto()`, and the child's
  precondition asserts both fail on a pipe. Mutation: dropping `sock_send_all`'s result in
  `_cdp_http_get` still fails the row.

Tests (`yantra` 2, `m5` 14, `m8` 21, `cdp_http_short_send` 4, `cdp_nodelay` 4,
`yantra_raw_include` 2) are green; lint and fmt clean; bench 1/1.

## [1.0.7] - 2026-09-30

Patch release, from cyrius 6.6.12 bite 15 (SB2, SB3). Moves the toolchain pin to cyrius
**6.6.11**, which brings in the CYRIUS-2026-0011-fixed WebSocket reader.

### Security

- **yantra's own build and tests used the WebSocket client reader that CYRIUS-2026-0011 fixed.**
  The CDP backend reads every DevTools reply through the stdlib's `ws_recv` (`lib/ws.cyr`).
  At pin 6.6.9 that was the pre-6.6.10 reader, which trusted a peer-chosen frame length for its
  allocation and read frames it had not fully received. yantra is the only repo whose own code
  calls that reader, and the fold in cyrius has used the fixed copy since 6.6.10. This pin move
  re-vendors the fixed `lib/ws.cyr` (and `lib/ws_server.cyr`) for the standalone build and CI,
  and `cyrius.lock` is regenerated to match (`rm -rf lib cyrius.lock && cyrius lib sync --full &&
  cyrius deps`; its `ws.cyr` and `ws_server.cyr` rows had carried the 6.6.9 hashes).

### Fixed

- **`_cdp_set_nodelay` issued a raw `syscall(54, ...)`**, the x86-Linux setsockopt number, and
  took its option cell from `alloc(4)`, which the bump allocator never frees: one leaked cell per
  CDP connect. It now calls the stdlib's `sys_setsockopt(fd, 6, 1, &one, 4)` with a stack cell.
  Each target's peer maps the wrapper to its own setsockopt, so the PE build no longer warns
  "syscall 54 ... returns -38". Behaviour was already right on Linux (x86_64 and aarch64) and
  on both macOS targets. On Windows the call declines either way, because the stdlib's PE
  `sys_setsockopt` returns -38, so TCP_NODELAY is still not set there. **On AGNOS the raw call
  was wrong:** 54 is agnos's `SYS_UDP_UNBIND`, so every CDP connect issued a UDP unbind on
  the TCP fd. The stdlib's agnos peer has no setsockopt, so `_cdp_set_nodelay` now declines
  there with -38 and issues no syscall; its result was always ignored. New offline test
  `tests/cdp_nodelay.tcyr` (4 assertions, added to CI's Test step): the call succeeds on a live
  socket, a bad descriptor is refused, and 16 calls allocate nothing. The 1.0.6 body fails the
  last row (128 bytes).

### Changed

- Toolchain pin **6.6.9 → 6.6.11**. Tests (`yantra` 2, `m5` 14, `m8` 21,
  `cdp_http_short_send` 4, `cdp_nodelay` 4) are green. The Chromium/CDP e2e smoke
  (`tests/e2e/chromium-smoke.tcyr`) is 11/11 against a live headless Chromium 153.
  `yantra_version()` returns `"1.0.7"`. Re-folded into cyrius 6.6.12 as `lib/yantra.cyr`.

## [1.0.6] - 2026-09-28

Patch release, from cyrius 6.6.10 bite 14. Moves the toolchain pin to cyrius **6.6.9**.

### Fixed

- **`_cdp_http_get` dropped `sock_send`'s count.** The CDP discovery request (`GET /json/version`
  and friends) went out through `sock_send(fd, req, o)` with the result ignored, so a failed or
  short write — a peer reset, SO_SNDTIMEO, a signal — went on to read and parse a "response" to a
  request that was never (fully) sent. It now goes through `sock_send_all` and returns 0, closing
  the socket, when the request did not go out whole. The same class cyrius fixed in its own
  `lib/http.cyr` / `lib/ws.cyr` senders at 6.6.8. **Proof:** new offline test
  `tests/cdp_http_short_send.tcyr` — a forked child denies `write()` with its own seccomp filter
  (asserted), a local listener answers without reading; the old code returned the canned body
  (exit 20), the fix returns 0. qemu-user SKIPs by name. Added to CI's Test step.
- **Unchecked `alloc` in the CDP transport:** `_cdp_set_nodelay`'s option cell and
  `_cdp_http_get`'s request, receive and result buffers now return the failure sentinel instead of
  writing through a refused allocation.

### Changed

- Toolchain pin **6.6.2 → 6.6.9**, verified before the source change (build, unit tests, bench,
  fuzz, distlib; the Chromium/CDP and chromedriver/WebDriver e2e smokes 11/11 and 9/9 against live
  browsers). `yantra_version()` returns `"1.0.6"`.
- **The WebSocket frame reader yantra's CDP backend uses is the stdlib's `ws_recv`** (`lib/ws.cyr`);
  cyrius 6.6.10 fixes it (CYRIUS-2026-0011: unchecked short reads, a peer-chosen allocation length). yantra
  has no reader of its own to patch — it picks the fix up at its next pin bump to 6.6.10. The
  Chromium e2e smoke was run against the 6.6.10 `lib/ws.cyr` ahead of that: 11/11.

## [1.0.5] - 2026-09-12

### Changed

- **Toolchain `6.6.0` → `6.6.2`.** No source change: this repo was already on the
  value form, so the flip cost it nothing. Re-verified on every surface it ships —
  build, tests, and any bench/fuzz/distlib target, including every
  `[lib.<profile>]` bundle.


### Fixed
- **CI lint / format-check skipped `src/protocol/`.** Both steps looped over
  `src/*.cyr programs/*.cyr`, and that glob does not descend into
  subdirectories — so `src/protocol/cdp.cyr` and `src/protocol/webdriver.cyr`,
  the two largest modules in the library, were never linted or format-checked on
  any push, PR, or release gate. Both steps now loop over
  `find src programs -name '*.cyr'`, which also picks up any future
  subdirectory the day it lands. Pre-existing gap, not a regression, and closing
  it changed nothing: all ten files report **0 warnings** and no format drift on
  the 6.5.29 pin. `CLAUDE.md`'s closeout pass carried the same
  `cyrius lint src/*.cyr` blind spot and was reworded to match.

## [1.0.4] — 2026-09-06

### Changed
- **Toolchain pin 6.5.29 → 6.6.0, and `src/` migrated to the Result/Option/Either
  value form.** Cyrius 6.6.0 makes `enum Result<T, E>`, `enum Option` and
  `enum Either` `: stack` enums: a payload variant now returns a **register pair**
  (tag in `rax`, payload in `rdx`) and allocates zero bytes. There is no heap box,
  so the old `tag at +0 / payload at +8` layout is gone, `payload()` and
  `tagged_new()` are deleted, and `result_unwrap` / `err_code_of` /
  `result_unwrap_or` / `unwrap` / `unwrap_or` each take the tag *and* the payload.

  All eight affected call sites live in `src/protocol/cdp.cyr` — the three
  `tcp_socket()` / `sock_connect()` / `sock_recv()` receivers in `_cdp_http_get`
  and `cdp_connect`. Each single-variable bind became a pair bind that keeps the
  original name on the **payload**, so every downstream use of the value is
  untouched and the diff stays confined to the declaration and the tag test:

  ```
  var fd_r = tcp_socket();              var fd_r_tag, fd_r = tcp_socket();
  if (is_err_result(fd_r) == 1) {...}   if (is_err_result(fd_r_tag) == 1) {...}
  var fd = payload(fd_r);               var fd = fd_r;
  ```

  Audited every `load64` in `src/` for the dangerous hand-rolled box read
  (`load64(r)` as a tag, `load64(r + 8)` as a payload) — the shape that does not
  fail loudly, because a register pair dereferenced as a pointer is a
  plausible-looking address. All fourteen sites are plain struct field reads
  against `alloc()`'d records (the 32-byte session, the 16-byte WebDriver handle,
  the 40-byte CDP handle, the 16-byte `{body_ptr, body_len}` pair returned by
  `_cdp_http_get`); none read a Result. No `?`, `ok_via`, `err_via` or
  `tagged_new` use existed in `src/` to migrate.

- **`yantra_version()` → `"1.0.4"`**, matching `VERSION`. Kept in lockstep per the
  1.0.3 fix; `bench_version()` in `tests/yantra.bcyr` reads through it.

### Known issues
- **`cyrius build` and `cyrius test` are red on this release, blocked upstream —
  not by yantra.** The vendored transport folds have not completed their own
  6.6.0 migration, and yantra includes all three. A full `cyrius test` run
  reports 738 compile errors: **378 in `lib/sigil.cyr`, 306 in `lib/sandhi.cyr`,
  54 in `lib/bayan.cyr`, and zero in `src/`, `tests/`, `programs/` or
  `examples/`**. These are vendored copies refreshed by `cyrius deps`, so they
  must not be patched here — a fix in `lib/` evaporates at the next re-vendor.
  Upstream state at the time of this release: `bayan` 1.5.4 has migrated `src/`
  but a stale `dist/`, so it needs only a bundle regeneration; `sigil` 3.12.15
  and `sandhi` 1.9.15 still carry the pre-6.6.0 API in `src/` and are genuinely
  mid-migration.

  yantra's own source was verified independently of them: compiled against the
  6.6.0 stdlib with the three folds replaced by signature-only stubs, `src/`
  builds clean (exit 0, no errors, no warnings) and the linked binary runs.

## [Unreleased]

## [1.0.3] — 2026-08-19

### Fixed
- **Comments inside the `cyrius.cyml` arrays truncated the dependency list.** A
  bracketed token written inside a comment in the middle of `stdlib = [...]` ends
  the array as far as the manifest parser is concerned, so only 17 of the 27
  declared stdlib leaves were parsed — dropping the whole transport chain (`net`,
  `ws`, `bayan`, `sandhi`, `tls`, `dynlib`, `fdlopen`, `mmap`, `sakshi`,
  `sigil`). That is why `cyrius lib sync` appeared to need `--full` (recorded in
  `state.md` since 1.0.1 as a wrapper quirk — it was not one) and why
  `cyrius distlib` failed on the new pin once its bundle self-check began
  prepending the declared list. The bundle itself was fine.

  Fixed by trimming `cyrius.cyml` back to a manifest: both arrays are now
  comment-free, and the version ledger and milestone narrative that had
  accumulated in its header moved to the docs that own that material
  (111 → 61 lines). Plain `cyrius lib sync` vendors 54 files and covers all ten
  transports again.

- **`yantra_version()` returned `"1.0.1"` on the 1.0.2 release.** The constant in
  `src/main.cyr` was not bumped with `VERSION`, so every consumer of
  `dist/yantra.cyr` v1.0.2 — and `bench_version()` in `tests/yantra.bcyr` — read
  back the wrong version. Now `"1.0.3"`, matching `VERSION`.

### Changed
- **Toolchain pin 6.5.1 → 6.5.29.** Bundled libs advance with the snapshot:
  **sandhi 1.9.7 → 1.9.10**, **sigil 3.12.1 → 3.12.9**, **sakshi 2.4.7 → 2.4.10**,
  **bayan 1.3.0 → 1.4.2**; the snapshot adds `async_macos.cyr` and
  `thread_macos.cyr`. No yantra source changes beyond the version constant; the
  public API and all five backends are unchanged (frozen surface,
  [ADR 0002](docs/adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md)).
- **Smoke-build static data dropped 13,407,072 → 796,384 bytes** (~16.8×) on the
  new snapshot — a stdlib-side improvement, no yantra change.
- CI lint and format checks now cover every `.cyr` under `src/` and `programs/`
  via `find` rather than a `src/*.cyr` glob, which had skipped `src/protocol/` —
  so the CDP and WebDriver backends were never checked.
- CI and the quick start still pass `cyrius lib sync --full`. Plain sync is
  correct again, but `--full` stays as the belt-and-braces path.

### Verified
- Offline on the 6.5.29 pin against a freshly `--full`-synced `lib/`: smoke build
  + `CYRIUS_DCE=1` release-parity build, unit **2/2**, M5 **14/14**, M8 **21/21**
  (**37 total, 0 failed**), lint **0 warnings** and fmt clean across all ten
  sources, `cyrius bench` 1/1, fuzz harness builds, all six `tests/e2e/*.tcyr`
  compile/link clean, and `cyrius distlib` → `dist/yantra.cyr` v1.0.3 (1565
  lines, 27 leaf requirements). Live e2e across the five backends validates in CI.


## [1.0.2] — 2026-07-29

### Fixed
- **CDP JSON parsing called a bayan entry point that no longer exists.**
  `src/protocol/cdp.cyr` used `json_v_parse_str(buf, len)` at two sites (the
  `Target.getTargets` response walk and the WebDriver body array walk). bayan
  **1.3.0** removed that name: in cyrius, `X_str` is a reserved
  overload-dispatch suffix meaning "the `Str`-taking variant of `X`", and a
  cstr+len form may never occupy it — the compiler was rewriting
  `json_v_parse(someStr)` into a 1-argument call to the 2-argument
  `json_v_parse_str` and binding `len` to garbage. The cstr+len forms are now
  named `_buf`. Renamed both call sites to `json_v_parse_buf`, which has the
  identical `(buf, len)` signature.

  Without this, any consumer pulling yantra **and** bayan 1.3.0 fails to build
  with `undefined function 'json_v_parse_str'` — loudly, not silently, since
  cyrius refuses to emit a binary with a reachable undefined function.

### Changed
- **Toolchain pin 6.4.64 → 6.5.1.** This is a hard ordering constraint, not a
  routine catch-up: `cyrius lib sync` resolves `lib/` from the **pinned** cyrius
  version's snapshot, and bayan 1.3.0 (which provides `json_v_parse_buf`) first
  ships in cyrius **6.5.1**. Under the old 6.4.64 pin, CI synced bayan 1.1.0 and
  the build failed with `undefined function 'json_v_parse_buf'`.
  **yantra 1.0.2 must therefore be released AFTER cyrius 6.5.1**, and CI cannot
  go green before that tag exists. Verified locally against bayan 1.3.0:
  `programs/smoke.cyr` builds, and yantra/m5/m8 are 2 + 14 + 21 = 37 passed,
  0 failed.

- **E2E (Chromium / CDP) CI — pin Chrome instead of trusting the runner image.**
  The `e2e-chromium` job launched whatever `google-chrome` the `ubuntu-latest`
  image happened to preinstall; when that browser drifted it never opened its
  DevTools port and the step died with `Chromium did not come up` (exit 1),
  failing the release gate too (`release.yml` runs `ci.yml` wholesale). The job
  now installs a known-good Chrome via `browser-actions/setup-chrome@v1` —
  mirroring the `setup-firefox` step in `e2e-firefox` — and the launch adds
  `--disable-dev-shm-usage` (runners give `/dev/shm` ~64 MB; without it the
  browser can crash before the port opens), fails fast if the process exits
  early, and dumps `chromium.log` on timeout. CDP still binds `127.0.0.1:9222`
  (unchanged; yantra's WS handshake sends no `Origin`, so no
  `--remote-allow-origins` is needed).

## [1.0.1] - 2026-07-17

> **Toolchain refresh — Cyrius 6.4.64.** Pin moves off the 6.2.x line; the bundled
> stdlib libs yantra rides on advanced with the snapshot. No yantra source changes
> beyond the version constant — the public API and all five backends are unchanged
> (frozen surface, [ADR 0002](docs/adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md)).

### Changed
- **Toolchain pin → 6.4.64** (from 6.2.15). `cyrius lib sync --full`'d against the
  6.4.64 snapshot; offline suites, lint, fmt, and `distlib` all green on the new
  toolchain (unit 2/2, M5 14/14, M8 21/21).
- **Bundled stdlib libs advanced** (resolved from the snapshot via `[deps]
  stdlib`, not git-pinned):
  - **sandhi 1.6.3 → 1.9.0** — the HTTP/1.1+2 + WebDriver/Appium RPC layer M2
    (WebDriver) and M3/M4 (Appium) ride on.
  - **sigil 3.8.0 → 3.12.0** — hybrid (Ed25519 + ML-DSA-65) signature
    verification; the M8 sigil-verified cert-pin gate (`src/security.cyr`) rides
    it. `tests/m8.tcyr` still **21/21** (sign → verify → tamper-reject).
  - **sakshi 2.3.0 → 2.4.6** — tracing spans (`yantra_trace_enable`).
  - **bayan 1.0.1 → 1.1.0** — data-codec bundle (base64 + json + csv/u128/bigint/
    toml/cyml) the CDP WebSocket handshake and WebDriver/Appium value tree ride on.
- **CI/release lib-sync now uses `cyrius lib sync --full`.** On the 6.4.x wrapper
  the plain (non-`--full`) sync narrowed to a core-stdlib subset (35 files) and no
  longer copies the transport/composite libs yantra's include chain needs — `net`,
  `ws`, `tls`, `sandhi`, `sigil`, `sakshi`, `bayan`, `dynlib`, `fdlopen`, `mmap`
  (all declared in `[deps] stdlib`). Since vendored `lib/` is gitignored, a fresh
  CI clone would otherwise fail the smoke build with `cannot open include file:
  lib/sandhi.cyr` — the same class of fresh-sync break as the 0.6.3
  `base64.cyr`/`json.cyr` fold. All nine `cyrius lib sync` steps in
  `.github/workflows/{ci,release}.yml`, plus the Quick Start / README /
  CONTRIBUTING setup snippets, now pass `--full`.
- **iOS e2e CI — generation-match the runner's Xcode/iOS** instead of pinning
  Xcode 16.4 / iOS 18.x. GitHub's `macos-latest` image moved to **Xcode 26.x with
  iOS 26.x runtimes only**; the removed iOS 18.x runtime made the `E2E (iOS /
  XCUITest)` job fail at simulator selection (`No iOS 18.x runtime on this
  runner`, exit 1). The boot step now derives the **active Xcode's major version**
  and targets the newest iOS runtime of that same generation (now 26.x — the combo
  yantra is verified on live at `ecb`: iPhone 17 / iOS 26.5 / xcuitest 11.9),
  self-adjusting for a future Xcode 27 / iOS 27 image. See
  [architecture 005](docs/architecture/005-ios-ci-is-non-blocking.md).

### Fixed
- **`yantra_version()` reported `1.0.0`** — bumped to `1.0.1` with the pin.

### Verified
- Offline on the 6.4.64 pin (freshly `--full`-synced `lib/`): smoke build + the
  `CYRIUS_DCE=1` release-parity build, unit **2/2**, M5 **14/14**, M8 **21/21**,
  `cyrius lint` **0 warnings** across all `src/*.cyr`, `cyrius fmt --check` clean,
  `cyrius distlib` → `dist/yantra.cyr` **v1.0.1**. The five live e2e backends
  validate in CI against live targets (unchanged flow); the `--full` sync fix is
  what keeps those jobs building on the new pin.

## [1.0.0] - 2026-06-16

> **1.0.0 — stable.** All five backends live and gating in CI (Chromium/CDP,
> Chrome/Firefox/WebKit/Safari WebDriver, Android/iOS Appium), Playwright-style
> auto-waiting, auto-teardown + structured errors + retry (M5), CI device matrix
> (M6), docs + examples + migration guides (M7), security audit + sigil-verified
> cert pinning (M8), published benchmarks (web ~3× vs Playwright; mobile parity
> vs Appium). The 46-verb public API is frozen
> ([ADR 0002](docs/adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md)): from here,
> the surface only grows — additively, never breaking, until a 2.0 conversation.

### Added
- **Knife article** — `docs/articles/draw-the-line-after.md`: *"Every other
  language draws the line before what you can see. Cyrius draws it after."* The
  receipts piece for [ADR 0001](docs/adr/0001-yantra-is-a-library-not-a-framework.md)
  (web ~3× vs Playwright, mobile parity vs Appium, 0 consumer deps). Mirrored to
  `agnosticos/docs/articles/` and linked from the README.

### Notes
- No code changes from 0.9.0 — 1.0.0 is the stability tag on the frozen 0.9.0
  surface plus the article. See the roadmap for the forward-facing 1.x plan.

## [0.9.0] - 2026-06-16

> **API freeze for a clean 1.0.0.** The 46 public `yantra_*` verbs are frozen as
> the 1.0.0 surface — no new verbs, signature changes, renames, or removals
> until 1.0.0 (bug fixes / internal refactors / docs / pin bumps only). See
> [ADR 0002](docs/adr/0002-public-api-frozen-at-0.9.0-for-1.0.0.md). No code
> changes; freeze + docs pass.

### Changed
- **Public API frozen** (ADR 0002). The surface that shipped through 0.8.3 is the
  1.0.0 surface; it is enumerated in the ADR. Between 0.9.0 and 1.0.0 the verb
  list does not move.

### Docs
- ADR 0002 added (the freeze + the enumerated frozen surface).
- README "what a test looks like" example updated to the M5 `yantra_exit(code)`
  teardown idiom (was raw `syscall(60, …)`), matching the guides/examples.

### Remaining for 1.0.0
- The **knife article** (*"Why UI Automation Belongs in Your Language"*); after
  it lands, 1.0.0 is a clean tag. All five backends live; M5–M8 done; web +
  mobile parity published.

## [0.8.3] - 2026-06-16

> **Mobile parity numbers landed (v1.0 benchmark criterion met).** Toolchain →
> 6.2.15, which carries the macOS clock + bench fixes that unblocked timing on
> arm64-macOS. Android + iOS yantra-vs-Appium numbers measured and published.
> No public-API changes.

### Added
- **`programs/benchmarks-mobile.cyr`** — the Cyrius side of the mobile parity
  benchmark (mirrors `programs/benchmarks.cyr` for web). Takes a platform arg
  (`android` | `ios`, default iOS); times session open + page-source round trip +
  a functional tap against the same Appium server `scripts/parity-appium.py`
  uses, so the columns are comparable.
- **Published mobile parity** (`docs/development/state.md` → Benchmarks). On the
  clean read round trip (`source`), yantra is at **parity** with Appium-Python —
  Android ~224 vs ~188 ms, iOS ~455 vs ~459 ms — as expected, since both ride the
  same Appium server. Mobile's win is structural (one `.tcyr` on `cyrius test`,
  no separate framework/runner/CI path); the raw-speed win is web (~3× via CDP).
  This meets the v1.0 "published benchmark comparison" criterion (web + mobile).

### Changed
- **Toolchain pin → 6.2.15** (from 6.2.12). Bundled **sigil 3.7.14 → 3.8.0**
  (sandhi 1.6.3 / sakshi 2.3.0 / bayan 1.0.1 unchanged). 6.2.13 + 6.2.15 fixed
  two arm64-macOS stdlib bugs found here — the monotonic clock (`syscall(228)`
  not Darwin-routed) and the `lib/bench.cyr` measurement zeroing — so
  `cyrius bench` and wall-clock timing now work on macOS. Build, unit, M5, M8,
  lint, fmt, distlib all green on the new pin.

## [0.8.2] - 2026-06-16

> **M8 complete — F-2 endpoint cert auth wired end-to-end.** Remote-host support
> + sigil-verified HTTPS cert pinning, enforced on every per-action call via
> sandhi 1.6.3's endpoint-keyed policy registry. Localhost sessions are
> byte-identical to before. Additive public API only.

### Added
- **Remote WebDriver/Appium endpoints.** `yantra_web_set_host(host)` /
  `yantra_web_host()` and `yantra_mobile_set_host(host)` / `yantra_mobile_host()`
  — default `127.0.0.1` (unchanged). Lets a session target a remote Selenium grid
  / Appium cloud. WebDriver browsers (chrome/firefox/webkit/safari) + mobile
  (android/ios) only; chromium/CDP stays localhost.
- **Sigil-verified HTTPS cert pinning (F-2).** `yantra_web_set_tls_pin_ed25519` /
  `yantra_web_set_tls_pin_hybrid` and the `yantra_mobile_set_tls_pin_*` pair —
  verify a sigil-signed SPKI cert-pin (Ed25519, or hybrid Ed25519 + ML-DSA-65)
  and, on a good signature, switch the endpoint to HTTPS and register the policy
  via `sandhi_rpc_set_default_tls_policy` so **every per-action call** to the
  remote endpoint enforces the pin. Bad signature → no change, `YANTRA_ERR_VERIFY`.
  This closes M8 F-2 (audit `docs/audit/2026-06-15-audit.md`). `tests/m8.tcyr`
  now covers base-URL construction (localhost unchanged; remote → `https://host:port`)
  and the sandhi registry roundtrip — **21/21** offline.

### Changed
- `_wd_base_url` (`src/protocol/webdriver.cyr`) is now host/scheme-aware
  (`_wd_set_endpoint` + `_wd_apply_pin`); defaults reproduce
  `http://127.0.0.1:<port>` exactly, so the live localhost e2e paths are
  unaffected.

## [0.8.1] - 2026-06-15

> **Toolchain → 6.2.12; the M8 F-2 sandhi blocker is resolved.** Bundled sandhi
> 1.6.3 adds the endpoint-keyed default TLS-policy registry the per-action cert
> pinning needed. No yantra source/API changes — pin bump + bundled-lib advance.

### Changed
- **Toolchain pin → 6.2.12** (from 6.2.11). Bundled libs advance with the
  snapshot: **sandhi 1.6.2 → 1.6.3**, **sigil 3.7.13 → 3.7.14**. Build, unit, M5,
  M8, lint, fmt, and distlib all green on the new pin.
- **F-2 sandhi blocker resolved.** sandhi 1.6.3 adds an endpoint-keyed default
  TLS-policy registry — `sandhi_rpc_set_default_tls_policy(base_url, policy)`
  (+ get/clear) — so the per-action `sandhi_wd_*` / `sandhi_ap_*` calls now carry
  a registered pin/mTLS/trust-store policy, not just the session-create POST.
  Closes (and archives) sandhi issue
  `2026-06-15-yantra-sandhi-wd-rpc-no-tls-policy`. M8 F-2's remaining work is now
  purely yantra-side: remote-host support + registering the sigil-verified pin on
  the connect path (localhost stays plain HTTP, unaffected).

## [0.8.0] - 2026-06-15

> **M8 — security hardening (first pass).** Audit filed; the CDP wire escaper is
> hardened (F-1) and the sigil-verified cert-pin gate lands (F-2, verification
> half). End-to-end cert pinning waits on a sandhi RPC TLS-policy hook (filed).
> No public-API removals; one new error code and two new (additive) verbs.

### Changed
- **CI now gates the offline suites.** The `Test` job ran only
  `tests/yantra.tcyr`; it now also runs `tests/m5.tcyr` (resilience, was never
  gated) and `tests/m8.tcyr` (security). All three are offline / CI-safe.

### Security
- **M8 audit opened** — `docs/audit/2026-06-15-audit.md` (first-party security
  audit at 0.7.0). Verified-clean: no shell-out anywhere (yantra spawns no
  processes), static error messages with no remote-byte/secret leakage, opaque
  session IDs, and sandhi-builder-escaped WebDriver/Appium request JSON.
- **F-1 (fixed) — CDP JSON escaper dropped control bytes.** `_cdp_b_esc`
  (`src/protocol/cdp.cyr`) escaped only `" \ \n \r \t` and passed the rest of the
  C0 range (`0x00`–`0x1F`) through verbatim — both invalid JSON and a
  terminal-escape (ANSI) injection vector (`0x1B`). It now emits `\u00XX` for any
  remaining control byte, masks to 0–255 so UTF-8 continuation bytes pass through
  untouched, and the CDP command builders size buffers at the 6× worst-case
  expansion (an all-control-byte input previously could overflow the 2× buffer).
  New offline suite `tests/m8.tcyr`.
- **F-2 (partial) — sigil-verified cert-pin gate.** New `src/security.cyr` with
  `yantra_tls_pin_verify_ed25519(spki_hex, ed_sig, ed_pk)` and
  `yantra_tls_pin_verify_hybrid(…)`: they verify a sigil-signed SPKI cert-pin
  descriptor (Ed25519, or hybrid Ed25519 + ML-DSA-65) and, only on a good
  signature, return a `sandhi_tls_policy_new_pinned` handle — else 0 +
  `YANTRA_ERR_VERIFY` (new code). **sigil** is now in `[deps] stdlib` and the
  `[lib]` bundle. `tests/m8.tcyr` covers sign→verify→tamper-reject→null-guards
  (14/14 offline). End-to-end application to live driver traffic is **blocked**:
  sandhi's `sandhi_wd_*` / `sandhi_ap_*` RPC takes only a `base_url` with no
  TLS-policy hook, so the policy has no application point yet (filed sandhi issue
  `2026-06-15-yantra-sandhi-wd-rpc-no-tls-policy`; also needs remote-host support — host
  is hardcoded to `127.0.0.1`). Localhost sessions are unchanged (plain HTTP).

## [0.7.0] - 2026-06-15

> **M7 — docs + examples**, plus the post-6.2.11 transport cleanup. No public-API
> changes; all five backends unchanged. Library consumers gain the guides and
> per-backend examples; macOS users get proper connect/recv timeouts back.

### Added
- **M7 docs + examples.** New task-oriented guides under
  `docs/guides/`: `getting-started.md` (zero to a passing Chromium `.tcyr`),
  `writing-e2e-tests.md` (auto-waiting, selector strategies, session sharing,
  structured errors, teardown), `migrating-from-playwright.md` and
  `migrating-from-appium.md` (verb-by-verb translation cookbooks), plus a
  `docs/guides/README.md` index. New runnable examples
  `examples/mobile-consumer/android.tcyr` + `ios.tcyr` (the mobile analog of the
  web `login.tcyr`); `docs/examples/README.md` refreshed (all five backends
  live). The stale `examples/web-consumer/login.tcyr` "not runnable until M1"
  header was corrected and it now demonstrates `yantra_exit` teardown.

### Changed
- **Dropped the macOS blocking-connect workaround in `wd_connect_timeout`**
  (`src/protocol/webdriver.cyr`). The 0.6.2 workaround forced `connect_ms=0` +
  unset `total_ms` to dodge sandhi's Linux-only non-blocking-connect constants on
  Darwin (and gave up macOS recv timeouts). **sandhi 1.6.2** (bundled in the
  0.6.3 cyrius 6.2.11 pin) Darwin-ported both the non-blocking connect path and
  `SO_RCVTIMEO`, closing cyrius issue
  `2026-06-06-sandhi-nonblocking-connect-not-darwin-ported`. The function now
  restores proper timeouts: `connect_ms=15000` (localhost driver) + `read_ms` and
  `total_ms` sized to the caller's session-open budget — correct on both Linux
  and macOS. Offline build/unit/M5/lint/fmt green; the live-connect behavior
  re-confirms on the macOS/iOS CI runner.

## [0.6.3] - 2026-06-15

> **Toolchain refresh — Cyrius 6.2.11.** Pin moves off the 6.0.x line; the
> bundled stdlib transport/observability libs yantra rides on advanced with it.
> The public API and all five backends are unchanged.

### Changed
- **Toolchain pin → 6.2.11** (from 6.0.66). `cyrius lib sync`'d against the
  6.2.11 snapshot. Build, unit suite, M5 resilience suite, lint, fmt, and
  `distlib` all green on the new toolchain.
- **Bundled stdlib libs advanced** (resolved from the snapshot via `[deps]
  stdlib`, not git-pinned):
  - **sandhi 1.4.1 → 1.6.2** — the HTTP/1.1+2 + WebDriver/Appium RPC layer M2
    (WebDriver) and M3/M4 (Appium) ride on.
  - **sigil 3.6.4 → 3.7.13** — HTTPS cert verification (still forward-looking;
    yantra does not include sigil until M8).
  - **sakshi 2.2.6 → 2.3.0** — tracing spans (`yantra_trace_enable`).
- **`base64.cyr` and `json.cyr` folded into `bayan.cyr`** (the new bundled
  data-codec lib, v1.0.1 — also carries csv/u128/bigint/toml/cyml). yantra used
  both (base64 for the CDP WebSocket handshake, json for the CDP/WebDriver value
  tree). Every `include "lib/base64.cyr"` / `include "lib/json.cyr"` (smoke
  program, benchmark program, M5 suite, all six e2e tests) now resolves through
  a single `include "lib/bayan.cyr"`; `[deps] stdlib` swaps `base64` + `json`
  for `bayan`. bayan re-exports the unprefixed `base64_encode` / `json_v_*`
  names, so no call sites changed. **This was the break behind the CI
  `cannot open include file: lib/base64.cyr` failure** — the old snapshot's
  `base64.cyr`/`json.cyr` were stale leftovers locally (`cyrius lib sync` copies
  in but does not prune removed files); a fresh CI sync had neither.

### Fixed
- **`yantra_version()` reported `0.6.0`** — the constant in `src/main.cyr` was
  never bumped through 0.6.1/0.6.2; now returns `0.6.3`.
- **`programs/benchmarks.cyr` no longer linked** — its include chain predated M5
  (0.6.0), so it pulled `src/web.cyr` without `src/runtime.cyr` (error codes) or
  `src/protocol/webdriver.cyr` (the `sandhi_wd_*` path web.cyr became
  transport-aware over), failing on `undefined variable 'YANTRA_ERR_CONNECT'`.
  Latent because this scaffold program isn't built in CI. Its include block now
  mirrors `programs/smoke.cyr`'s full stdlib + src chain; builds clean.

### Verified
- Against a **fresh** `lib/` (wiped + re-synced, matching CI's clean sync —
  not the stale local snapshot): smoke build + benchmark build link the full
  chain; unit **2/2**, M5 offline **14/14**; all **six e2e tests** compile and
  link clean on the new `bayan` include path (they fail only at the live-connect
  step offline, as expected — they gate in CI against live targets);
  `cyrius lint` 0 warnings; `cyrius fmt --check` clean; `cyrius distlib` emits
  `dist/yantra.cyr` v0.6.3.

## [0.6.2] - 2026-06-04

> **M6 — CI device matrix + parity-benchmark harnesses.** yantra's own e2e suite
> now runs against all five backends in CI, and the mobile parity harness lands
> alongside the existing web one.

### Added
- **CI e2e jobs for every backend** (`.github/workflows/ci.yml`), all on
  push/PR:
  - **Firefox** via geckodriver (`tests/e2e/firefox-smoke.tcyr`) — headless
    through yantra's `-headless` cap, no display needed.
  - **WebKit** via WebKitWebDriver / WebKitGTK (`tests/e2e/webkit-smoke.tcyr`),
    run under Xvfb (`webkit2gtk-driver` has no headless cap). **Gating** — was
    briefly `continue-on-error` while the caps fix below was unconfirmed; it held
    green, so the job now blocks like the other web e2e jobs. See
    `docs/architecture/004-webkitgtk-ci-is-non-blocking.md`.
  - **Android** via `reactivecircus/android-emulator-runner` (api-34 /
    google_apis / x86_64, KVM) + Appium/UiAutomator2.
  - **iOS** via `macos-latest` + Appium/XCUITest — **gating, 4/4 on the hosted
    runner** (open Settings → page source → tap a native cell → close). The job
    pins **Xcode 16.4** + the newest **iOS 18.x** runtime (a matched Xcode↔runtime
    generation pair — mixing 16.4 with the image's bleeding-edge iOS 26.x is an
    unsupported mismatch that flaked the boot; cited research, runner-images
    #12777/#13317), boots headless, prebuilds WebDriverAgent
    (`appium driver run xcuitest download-wda`), and uses `appium:noReset` +
    `usePreinstalledWDA`. Briefly soft-gated while that stack was worked out (see
    architecture 005). *Long-term:* support both the 18.x and 26.x matched pairs as
    a matrix and move to iOS 26 / Xcode 26 as primary once the hosted runner images
    stabilize.
- **`yantra_mobile_set_ios_udid(udid)`** — pin an iOS session to an exact
  simulator UDID (`appium:udid`). When the target sim is already booted, this
  makes Appium attach to *that* instance instead of resolving
  deviceName/platformVersion to a (possibly different, un-booted) duplicate and
  re-running its boot monitor. Optional; deviceName/platformVersion still work.
- **`yantra_mobile_set_ios_wda_launch_timeout(ms)`** + a sane default
  (`appium:wdaLaunchTimeout` = 4 min). Appium's 60s default SIGTERMs the first
  WebDriverAgent build (xcodebuild) before it finishes cold, failing the session
  with `connect ECONNREFUSED 127.0.0.1:8100`. yantra now requests a budget that
  matches its own session-open budget, which was also raised to **5 min** so the
  POST `/session` outlasts the WDA build instead of giving up mid-build.
- **`yantra_mobile_set_ios_headless(on)`** (`appium:isHeadless`). On a
  display-less host (CI), a sim pre-booted headless makes Appium log "booted
  while its UI is not visible … restart it with the Simulator window visible",
  launch `Simulator.app`, and then hang in `waitForBoot` ("failed to finish
  booting after 120s"). Headless skips that visible-UI restart. Optional; omitted
  by default (a developer Mac with a display can keep the UI).
- **`yantra_mobile_set_no_reset(on)`** (`appium:noReset`, android + iOS). Skips
  Appium's app-reset on session start, which can silently hang for minutes on
  hosted CI even with nothing to reset, and is pointless for read-only/system-app
  smokes. Optional; omitted by default.
- **`yantra_mobile_set_ios_prebuilt_wda(app_path)`** (`appium:usePreinstalledWDA`
  + `appium:prebuiltWDAPath`). Use a WebDriverAgent prebuilt ahead of time
  (`appium driver run xcuitest download-wda -- --outdir=DIR --kind=sim
  --platform=ios`) instead of `xcodebuild`-building it at session time — the cold
  build is ~4 min and intermittently *stalls* on hosted runners. Requires
  iOS 17+/WDA v13+. Optional; omitted by default.
- **`scripts/parity-appium.py`** — the Appium-Python side of the **mobile**
  parity benchmark (open → page source → find → tap), mirroring
  `scripts/parity-playwright.mjs` for web. Reference harness; not run in CI.
- **Benchmark-history CI job** — runs `scripts/bench-history.sh` and uploads
  `bench-history.csv` (normalized ns, AGNOS one-row-per-bench convention) as a
  build artifact.

### Fixed
- **Appium connect on macOS — force sandhi's blocking connect.** yantra's
  `POST /session` failed on hosted macOS with a spurious `SANDHI_ERR_CONNECT`:
  sandhi's *non-blocking* connect (taken whenever the effective connect timeout
  is > 0) uses Linux-only socket constants (`O_NONBLOCK=2048`/`EINPROGRESS=115`;
  Darwin is `0x4`/`36`), so a connect-in-progress is misread as a failure.
  `wd_connect_timeout` now sets `connect_ms=0` **and** leaves `total_ms` unset
  (otherwise sandhi's clamp re-raises the 0 to the deadline and re-arms the broken
  path), routing through the Darwin-ported `net.cyr sock_connect`. No-op on Linux.
  Underlying fix tracked in cyrius issue
  `2026-06-06-sandhi-nonblocking-connect-not-darwin-ported`; see architecture 005.
- **Auto-wait sleep was a no-op on macOS — now portable.** `_yantra_sleep_ms`
  (`src/runtime.cyr`, fired by every auto-wait poll and retry backoff) was calling
  raw `syscall(35)` — the **x86-Linux** `nanosleep` number. On aarch64-macho `35`
  is `unlinkat`, so the auto-wait *never actually slept* on macOS (it called
  `unlinkat` on the timespec pointer and returned). Replaced with
  `poll(NULL, 0, ms)` (`syscall(7)`, rerouted `7→230` on Darwin, plain `poll` on
  Linux) — the portable path cyrius's stdlib `chrono.sleep_ms` uses. NOTE: this is
  a real correctness fix but is **not** what unblocks the iOS CI runner — that
  `exit 127` was a cyrius `cbt` bug (`cyrius test` ran the compiled arm64 binary
  through `/usr/bin/qemu-aarch64`, absent on a native host, and never ad-hoc
  codesigned it), fixed in the **6.0.66** toolchain. cyrius issue
  `2026-06-05-macos-cyrius-test-run-binary-qemu-aarch64-unsigned`.
- **WebKit session-create.** `_web_caps_webkit` no longer sends
  `browserName: "webkit"` (a Playwright label, not a real WebDriver browser
  name) — it sends an empty `alwaysMatch`, which the W3C matcher accepts against
  WebKitGTK's `WebKitWebDriver` (advertised as `"WebKitGTK"`). Other drivers
  keep their explicit browserName. Confirmed green in CI; the WebKit e2e job is
  now gating (no longer `continue-on-error`).

### Changed
- **Toolchain pin → 6.0.66** (from 6.0.59) — ships all platforms
  (x86_64/aarch64 × linux/macos + windows), so it stays the cross-platform floor.
  - **6.0.63** fixed the arm64-macOS `GETDENTS64` syscall-translation bug
    (aarch64 number `61` left untranslated → `EBADF`): cyrius couldn't *enumerate
    a directory that existed*, so `cyrius lib sync` reported `snapshot lib not
    found` on a populated snapshot. The earlier `cp`-form / cache theories (and
    the 6.0.62 installer change) were red herrings — the stdlib files were on
    disk all along; cyrius just couldn't read the directory on arm64 macOS. Found
    by yantra CI.
  - **6.0.65** makes the stdlib `chrono.sleep_ms` portable (it now does
    `poll(NULL, 0, ms)` instead of a raw nanosleep, since aarch64 `35` is
    `unlinkat`, not nanosleep) plus thread fixes. This is the path yantra's own
    sleep fix above adopts; cyrius does **not** add `35` to the aarch64 `ESYSXLAT`
    table on purpose.
  - **6.0.66** fixes the two `cbt` bugs behind the iOS-runner `exit 127`
    (found by yantra CI): `run_binary` no longer routes through
    `/usr/bin/qemu-aarch64` on a native Apple-Silicon host (the qemu cross-run
    path is now gated to non-macOS), and every compile→run path
    (`test`/`run`/`bench`/`fuzz`) ad-hoc codesigns its tmp binary via a hoisted
    `_macho_codesign` helper (previously only `cyrius build` signed, so AMFI would
    SIGKILL the unsigned test binary). cyrius issue
    `2026-06-05-macos-cyrius-test-run-binary-qemu-aarch64-unsigned`.
- **`setup-cyrius` now installs via the canonical `scripts/install.sh`** so the
  same action serves the Linux (web/Android) and macOS (iOS) jobs. That
  installer is itself OS/arch-aware — it detects the platform, downloads the
  matching `<arch>-<os>` release tarball, codesigns on macOS, and lays out
  `~/.cyrius` (versions/<v>/{bin,lib} + symlinks + current). The cache key is
  keyed on `runner.os`/`runner.arch` to keep the Linux and macOS caches split.
- The Android e2e body moved to **`scripts/ci/android-e2e.sh`**, invoked as a
  single line. `reactivecircus/android-emulator-runner` runs its `script` input
  line-by-line as separate `sh -c`, which killed the backgrounded `appium &` and
  broke the multi-line readiness loop; running one helper in one shell fixes both.

## [0.6.1] - 2026-06-04

> **M3 — Android Appium backend now LIVE.** The Android/UiAutomator2 path,
> implemented in 0.4.0, is verified end-to-end against a real emulator.

### Added
- `appium:skipDeviceInitialization` + `appium:disableWindowAnimation` to the
  Android session caps. The first bypasses Appium's `io.appium.settings` helper
  app, which fails to register on common emulator system images
  (`Package io.appium.settings unavailable`, `START … result code=-92`) and
  aborts session creation. The UiAutomator2 server that drives
  find/click/source is a separate install and is unaffected, so skipping the
  settings helper makes the session reliable without losing the verbs yantra
  uses. See `docs/architecture/003-android-skip-device-initialization.md`.

### Verified
- **Android e2e 4/4** (`tests/e2e/android-appium-smoke.tcyr`) against a live
  Android-34 / google_apis x86_64 emulator (Appium 3.x + uiautomator2, KVM,
  cyrius 6.0.59): open `com.android.settings` → page source (UiAutomator2 XML)
  → tap first clickable element → close. **All five backends are now live.**

## [0.6.0] - 2026-06-04

> **M5 — auto-teardown + resilience.** Sessions auto-tear-down on exit, failures
> carry a structured cause, transient connects retry, and actions can emit
> tracing spans. New `src/runtime.cyr` carries the surface; all backends + verbs
> are instrumented.

### Added
- **Auto-teardown.** yantra tracks open sessions in a registry;
  `yantra_teardown_all()` closes every open browser/emulator, and
  **`yantra_exit(code)`** (use in place of `syscall(60, code)`) tears down then
  exits — so leaked sessions get closed pass *or* fail. `yantra_open_session_count()`
  reports the live count. (No stdlib atexit hook exists, hence the explicit
  `yantra_exit`.)
- **Structured error surface.** `yantra_last_error()` (code) +
  `yantra_last_error_str()` (message). Codes: `YANTRA_ERR_NULL` / `_BROWSER` /
  `_CONNECT` / `_SESSION` / `_NAV` / `_NO_ELEMENT` / `_ACTION`. Every verb sets
  them on failure instead of returning a bare 0.
- **Retry-on-transient.** The open path retries connect failures with linear
  backoff (driver still starting, connection reset); `yantra_set_open_retry(attempts, backoff_ms)`
  (default 4 × 150ms).
- **Tracing spans.** `yantra_trace_enable(1)` wraps each action in a sakshi span
  for a visible timeline (off by default).
- `tests/m5.tcyr` — offline resilience suite (**14/14**, CI-safe).

### Changed
- New `src/runtime.cyr` module (after `main` in the `[lib]` order); the shared
  auto-wait sleep moved there. `sakshi` added to `[deps] stdlib`.
- **Pin stays 6.0.59** (not 6.0.60): 6.0.60 has no aarch64-macOS build, and
  yantra is verified on Linux *and* macOS — 6.0.59 is the cross-platform floor
  (it carries the macOS net port + sandhi 1.4.1).

### Verified
- M5 offline **14/14**; web e2e regression **CDP 11/11 + WebDriver 9/9** (Linux);
  **iOS 4/4** with M5 instrumentation (macOS, live). No happy-path regressions.

## [0.5.0] - 2026-06-04

> **M4 — iOS Appium/XCUITest backend is live.** Toolchain → Cyrius 6.0.59,
> which ports the stdlib socket layer to Darwin — unblocking all yantra
> networking on macOS (the 0.4.1 known-issue). All five planned backends are now
> implemented; web (CDP/WebDriver) and iOS are verified live.

### Added
- **M4 — iOS backend, live-verified.** `yantra_mobile_open("ios", "<bundleId>")`
  drives a real iOS Simulator over Appium/XCUITest. `tests/e2e/ios-appium-smoke.tcyr`
  passes **4/4** against an iOS 26.5 simulator (Appium 3.5 + xcuitest 11.9):
  open Settings → page source → **tap a native cell (xpath → find + click)** →
  close. Meets the roadmap M4 acceptance. Runs via the shared `sandhi_wd_*` /
  `sandhi_ap_*` RPC layer — same path as M2/M3.

### Changed
- **Toolchain pin → 6.0.59** (was 6.0.57). 6.0.59 ports `lib/net.cyr` to Darwin
  (BSD socket syscalls translated by the Mach-O backend; BSD `sockaddr_in` /
  `SO_*` / `O_NONBLOCK` / `EINPROGRESS` constants `#ifdef CYRIUS_TARGET_MACOS`).
  **Resolves** the 0.4.1 known-issue — yantra networking (CDP/WebDriver/Appium)
  now works on macOS arm64. Verified: a raw `tcp_socket()`+`connect` on Darwin
  now succeeds (was a garbage fd + EBADF). Filed/closed:
  `cyrius/docs/development/issues/2026-06-04-macos-net-socket-syscalls-unported.md`.

### Status
- **Backends**: M1 Chromium/CDP (live), M2 Firefox/WebKit/Chrome/Safari WebDriver
  (live), M3 Android Appium (implemented; live run pending an emulator), M4 iOS
  Appium/XCUITest (**live**). yantra builds + runs on Linux x86_64 and macOS arm64.

## [0.4.1] - 2026-06-04

> Adds a Safari (safaridriver) web target and iOS simulator targeting, lands the
> M4 iOS scaffold, and records first cross-platform (macOS arm64) validation.
> M4 iOS-live is deferred on an upstream cyrius stdlib fix (see Known issues).

### Added
- **`yantra_web_open("safari")`** — Apple's built-in `safaridriver`
  (`browserName: "safari"`, default port 4445), distinct from Playwright's
  `"webkit"`. Routes through the same WebDriver path.
- **iOS simulator targeting** — `yantra_mobile_set_ios_device(name, version)`
  sets `appium:deviceName` / `appium:platformVersion` for XCUITest sessions.
- **`tests/e2e/ios-appium-smoke.tcyr`** — M4 iOS acceptance scaffold
  (open Settings → source → close). Compile+link verified.

### Notes
- **First cross-platform validation**: yantra builds and runs on **macOS arm64**
  — smoke build, unit suite (2/2), lint (0 warnings), and `distlib` all green on
  Apple Silicon with the `sandhi 1.4.1` lib. The full iOS toolchain (Xcode 26.5,
  iOS 26.5 sim, Appium 3.5 + xcuitest 11.9) was stood up and the iOS session was
  verified end-to-end via `curl` with yantra's exact capabilities (XCUITest
  session created, WebDriverAgent launched).

### Known issues
- **M4 iOS-live blocked on a cyrius stdlib bug** — `lib/net.cyr` hardcodes Linux
  socket syscall numbers (`SYS_SOCKET=41`/`SYS_CONNECT=42`), so on Darwin
  `tcp_socket()` returns a garbage fd and `connect` fails (EBADF). This breaks
  *all* yantra networking on macOS (CDP/WebDriver/Appium). yantra and sandhi are
  correct; the gap is below them. Filed:
  `cyrius/docs/development/issues/2026-06-04-macos-net-socket-syscalls-unported.md`.
  yantra's iOS path is verified correct up to the socket boundary; the live run
  resumes once net.cyr is ported to Darwin.

## [0.4.0] - 2026-06-03

> Migrates the M2 WebDriver backend onto the stdlib `sandhi` RPC layer and
> adds the **M3 Android Appium backend**. Toolchain → Cyrius 6.0.57.

### Changed
- **Toolchain pin → 6.0.57** (was 6.0.55); `cyrius lib sync`'d (sandhi 1.4.1
  now in the snapshot, with the `Connection: close` framing fix).
- **M2 WebDriver migrated onto `sandhi_wd_*`.** `src/protocol/webdriver.cyr` is
  now a thin adapter over sandhi's WebDriver RPC dialect
  (`sandhi_wd_new_session` / `navigate_to` / `find_element` / `element_click` /
  `element_send_keys` / `execute_script` / `delete_session`) instead of yantra's
  hand-rolled Content-Length-framed HTTP client. sandhi 1.4.1 fixed the
  close-path drain that originally forced the in-tree client (architecture 002).
  sandhi now owns the HTTP transport, TLS, retries, and pooling. E2E still
  **9/9** against chromedriver; M1 CDP unaffected (**11/11**).
- `web.cyr` selector translation unified + made kind-aware (`_web_sel_using` /
  `_web_sel_value`): `@id/…` → id, `~…` → accessibility id, `text:…` →
  uiautomator (mobile) / xpath (web), `/…` → xpath, else css (web) / id (mobile).
  So `yantra_type` / `yantra_close` / `yantra_eval_*` work on mobile sessions too.

### Added
- **M3 — Android Appium backend.** `src/mobile.cyr`:
  `yantra_mobile_open("android", "<pkg>")` (UiAutomator2; `"ios"` → XCUITest for
  M4) opens an Appium session via `sandhi_wd_new_session` with proper W3C caps,
  then `yantra_tap` / `yantra_tap_now` / `yantra_type` / `yantra_close` /
  `yantra_mobile_source` drive it over sandhi's WebDriver/Appium RPC. Mobile
  sessions are WebDriver-transport sessions, so the web verbs apply directly.
  - `yantra_mobile_set_port` (default Appium 4723).
  - `tests/e2e/android-appium-smoke.tcyr` — M3 acceptance scaffold
    (open → tap → type → tap → source → close). Compile-checked; live run needs
    an Android emulator + Appium server (M6 device matrix), so it's held out of
    CI like the other live-device work.
- `dist/yantra.cyr` now bundles `main → cdp → webdriver → web → mobile`;
  `sandhi`/`tls`/`dynlib`/`fdlopen`/`mmap` added to `[deps] stdlib`.

## [0.3.0] - 2026-06-03

> Adds the **M2 WebDriver backend** (Firefox / WebKit / Chrome via W3C
> WebDriver), corrects the transport-layer story, and bumps the toolchain to
> Cyrius 6.0.55.

### Added
- **M2 — WebDriver backend.** `src/protocol/webdriver.cyr` implements the W3C
  WebDriver JSON wire protocol (new session → navigate → find element → click /
  clear / send keys → execute script → delete session). `yantra_web_open` now
  routes `"firefox"`/`"webkit"` (geckodriver/webkitwebdriver, port 4444) and
  `"chrome"` (chromedriver, port 9515) to it; `yantra_web_set_wd_port` overrides.
  - `src/web.cyr` refactored to a **transport-aware** session (CDP vs
    WebDriver): CDP drives the page via `Runtime.evaluate`, WebDriver via native
    element finding (css selector / xpath) — shared auto-waiting either way.
    Session struct extended to 32 bytes with a transport tag.
  - `tests/e2e/webdriver-smoke.tcyr` — **9/9 passing** against live chromedriver
    (open → navigate → url → type → click → eval → close). The wire protocol is
    identical for geckodriver/webkitwebdriver.
- New session-level verbs `yantra_eval_str` / `yantra_eval_bool` (page.evaluate
  analog), transport-agnostic.

### Changed
- **Toolchain pin → 6.0.55** (was 6.0.53; the wrapper had drifted ahead).
- **Corrected the transport-layer story.** Earlier docs claimed M2–M4 were
  blocked because `lib/http.cyr` is GET-only. That was wrong — it overlooked
  `lib/sandhi.cyr`, the stdlib's full HTTP/1.1+2 client. M2–M4 are not blocked.
- **WebDriver uses yantra's own minimal Content-Length-framed HTTP client**
  (over `net.cyr`), not `sandhi`. `sandhi`'s `Connection: close` read path drains
  until EOF, which hangs against chromium-family servers (chromedriver, Chromium
  DevTools) that don't promptly close. Filed as a sandhi-side bug
  (`sandhi/docs/issues/2026-06-03-http-close-path-drains-until-eof.md`); yantra
  will adopt `sandhi` for the WebDriver/Appium transport once it frames by
  Content-Length. See `docs/architecture/002`.

## [0.2.1] - 2026-06-03

> First release on the Cyrius 6.0.53 toolchain. Ships the modernized
> build/CI/release pipeline, the benchmark system, and the **M1 Chromium/CDP
> backend** — yantra's first live browser-automation backend.

### Changed
- **Toolchain bumped 5.6.17 → 6.0.53** (`cyrius.cyml [package].cyrius`).
  The stale 5.6.17 vendored snapshot was shadowing the pinned one and
  triggering drift warnings.
- **`lib/` is no longer tracked in git.** The vendored stdlib snapshot is
  gitignored and materialized on demand with `cyrius lib sync` (CI runs it
  right after toolchain setup; fresh clones run it once — see CONTRIBUTING.md).
  This removes a ~90-file vendored blob from version control and guarantees
  `lib/` always matches the pin. Replaced two stale dep symlinks
  (`sakshi` → 2.1.0, `sigil` → 2.9.1) in the process.
- Added `thread_local` to `[deps] stdlib` (sigil 3.6.0 now requires
  `thread` + `thread_local` before it).
- **CI/release modernized**: new `setup-cyrius` composite action (caches the
  toolchain, reads the pin from `cyrius.cyml`) shared by both workflows;
  CI now runs lint → fmt-check → smoke build → test → bench → `distlib` and
  uploads `dist/yantra.cyr`; the broken steps (`cyrius test src/test.cyr`,
  building the library as a binary) are fixed. Release now ships the real
  deliverable `dist/yantra.cyr` plus the smoke binary and `SHA256SUMS`, and
  the reusable-workflow gate (`workflow_call`) is declared.

### Added
- **M1 — Chromium CDP backend (first live backend).**
  - `src/protocol/cdp.cyr` — Chrome DevTools Protocol over `lib/ws.cyr`:
    target discovery, command build + escaping, response matching by id,
    `cdp_eval` / `cdp_navigate` / `cdp_connect` / `cdp_close`. Issues its own
    HTTP/1.1 `GET /json` for discovery because Chromium's DevTools HTTP server
    rejects HTTP/1.0 (what stdlib `http_get` sends); a recv timeout backstops
    the WebSocket read loop.
  - `src/web.cyr` — public API: `yantra_web_open("chromium")`,
    `yantra_navigate`, `yantra_click`, `yantra_click_now`, `yantra_type`,
    `yantra_url`, `yantra_eval_str`, `yantra_eval_bool`, `yantra_close`, with
    Playwright-style auto-waiting (poll for element-actionable / readyState).
  - `tests/e2e/chromium-smoke.tcyr` — full round trip, **11/11 passing**
    against live headless Chromium; gated in the CI `E2E (Chromium / CDP)` job.
  - Bundled into `dist/yantra.cyr` via the `main → cdp → web` `[lib]` order;
    `net`/`ws`/`base64`/`json` added to `[deps] stdlib`.
  - **Performance**: set `TCP_NODELAY` on the CDP socket — each command round
    trip was pinned near ~40ms by Nagle + delayed-ACK; now ~0.3ms. Tightened
    the auto-wait poll to 5ms (navigate ~43ms → ~19ms).
  - **Parity benchmark**: `programs/benchmarks.cyr` times real CDP operations
    against live Chromium; `scripts/parity-playwright.mjs` is the reproducible
    Playwright side. Result (same workload): yantra ~3× faster on the
    navigate+click+assert flow (~21ms vs ~67ms), ~2–5× on eval/type, parity on
    navigate. Numbers + caveats in `docs/development/state.md`.
- **Benchmark system** (AGNOS convention): real `tests/yantra.bcyr`
  micro-benchmark harness; `programs/benchmarks.cyr` incumbent-parity
  program (vs Playwright/Appium) scaffold; `scripts/bench-history.sh` →
  `bench-history.csv` (normalized-ns history); CI bench step.
- **Example + E2E scaffolding** (modeled on mabda 3.0.1): minimal
  `examples/web-consumer/login.tcyr` "hello browser" reference,
  `docs/examples/README.md` index, and `tests/e2e/chromium-smoke.tcyr`
  (the M1 acceptance test — green against live headless Chromium).
- **Governance docs**: `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`
  (first-party-standards root set).

### Fixed
- Documentation accuracy: `state.md`, `roadmap.md`, and the `CLAUDE.md`
  Quick Start updated to the verified 6.0.53 reality (toolchain, bundled lib
  versions, native TLS `tls_native.cyr` being a v6.0.10 scaffold). _(A
  transport-blocked claim made here was corrected in the next cycle — see
  Unreleased; `sandhi` provides the full HTTP stack.)_

## [0.1.0]

### Added
- Initial project scaffold
