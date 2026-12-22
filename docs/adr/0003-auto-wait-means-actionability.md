# 0003 — Auto-wait means actionability, and the element-state verbs

**Status**: Accepted
**Date**: 2026-12-06

## Context

CLAUDE.md has said from the start that every action waits for its element to be *actionable*
(Playwright's decision). Through 1.1.0 the wait was weaker: it waited for the selector to match
an element, and nothing more. A click on a hidden, disabled, still-animating or covered element
went ahead:
- over CDP it dispatched a JS `click()` that a user could never have made;
- over WebDriver the driver refused it ("element not interactable" / "click intercepted"), and
  yantra reported a plain ACTION failure.

This was also the one place the web benchmark wasn't comparing like with like: Playwright's click
includes the actionability checks.

The wait also had no time limit, only a pass limit: 1000 passes 5 ms apart. That is 5 s only when
a pass costs nothing. With a round trip per pass, a wait could run much longer.

Tests also had no verbs for reading element state. They dropped to `yantra_eval_str` with
hand-written JS, which reads as JS rather than intent and doesn't work on mobile at all.

ADR 0002 froze 46 verbs for 1.0.0 and allows additive minor releases from then on. 1.2.0 is the
first to add verbs.

## Decision

**Auto-wait waits for the element to be actionable, as Playwright defines it, within a 5 s
monotonic deadline.** Four element-state verbs are added: 46 → 50.

What each verb waits for (all within the 5 s deadline):

| verb | waits until the element is |
|---|---|
| `yantra_click`, `yantra_tap` | visible, stable, enabled, and receives events |
| `yantra_type` | visible, enabled, and editable |
| `yantra_text`, `yantra_attr` | attached (matched) |
| `yantra_is_visible`, `yantra_is_enabled` | — (one immediate check, no wait) |
| `yantra_click_now`, `yantra_tap_now` | — (no check: the opt-out) |

- **Visible:** a non-empty bounding box and computed `visibility: visible`. `opacity: 0` counts
  as visible, as in Playwright.
- **Enabled:** not `:disabled`. That covers a disabled control and one inside a disabled
  fieldset.
- **Editable:** also not `readOnly`.
- **Stable:** the same box on two consecutive animation frames. Each frame is raced against a
  50 ms timer, so a hidden document still answers.
- **Receives events:** `elementFromPoint` at the element's centre is the element, a descendant
  of it, or a label for it. The element is scrolled into view first if its centre is off-screen.

**Web runs one page-JS check for both transports.** CDP evaluates it on
`document.querySelector(sel)`. WebDriver runs it through W3C `execute/sync` with the element as
`arguments[0]`, under the web element key `element-6066-11e4-a52e-4f735466cecf`. Only a click
returns a Promise (it waits on the frames), and both transports await it.

**Mobile (Appium) has no page JS.** Tap and type read W3C `/displayed` and `/enabled`: two round
trips per check, with no stability or hit test. `yantra_is_visible` / `yantra_is_enabled` map to
the same two endpoints.

**A wait that runs out says why:**
- `YANTRA_ERR_NO_ELEMENT` when nothing matched at the end;
- otherwise the new `YANTRA_ERR_NOT_ACTIONABLE` (9), with the last reason in
  `yantra_last_error_str()`: hidden, disabled, readonly, still moving, or covered by another
  element.

**The verbs' contracts:**
- `yantra_text` returns the rendered text: `innerText` in every browser (CDP evaluates it, and
  WebDriver runs it through execute), and the element's text on Appium. WebDriver's own Get
  Element Text was the first choice, but the drivers disagree: safaridriver drops a `<br>`'s
  newline and chromedriver keeps it
  ([architecture 006](../architecture/006-safaridriver-must-launch-safari.md)).
- `yantra_attr` returns 0 with `YANTRA_OK` when the attribute is absent.
- `yantra_is_visible` of nothing is a plain 0: the element isn't visible.
- `yantra_is_enabled` of nothing is 0 with `YANTRA_ERR_NO_ELEMENT`: there is no element to answer
  for.

## Consequences

- **Positive**
  - A test acts the way a user can: it no longer clicks through overlays or into disabled
    inputs over CDP. Over WebDriver, the driver's "not interactable" refusals become waits
    instead of failures.
  - The web click benchmark now compares like with like.
  - A wait ends within about 5 s, whatever a round trip costs.
  - Tests read element state as intent, on web and mobile.
- **Negative**
  - **A behaviour change for existing verbs.** A test that relied on clicking a hidden or
    covered element over CDP now fails with `NOT_ACTIONABLE` after 5 s. The migration is the
    `_now` verb, which still dispatches.
  - A click now costs about two animation frames over CDP. A mobile tap costs two more Appium
    round trips.
  - The page check is JS that yantra owns: it has to keep working across five browser engines.
- **Neutral**
  - No public timeout knob. The 5 s budget is private (`_yantra_wait_timeout_ms`), and a public
    setter waits for a consumer to ask for one.
  - CDP's click is still a JS `click()`, not real input events (`Input.dispatchMouseEvent`).
    The hit test makes it behave like one; switching is a separate decision.

## Alternatives considered

- **Keep the existence wait and add an opt-in actionable wait.** Rejected: the cheaper wait is
  the wrong default. CLAUDE.md has always promised actionability, and a test written against
  the weaker wait is a flaky test waiting to happen.
- **Use the drivers' own checks for web too** (`/displayed`, `/enabled`, and relying on the
  driver's click-intercepted error). Rejected:
  - CDP has no such endpoints, so the transports would behave differently;
  - `/displayed` is the Selenium atom, which the spec leaves outside the standard;
  - a refused click is a failure, not a wait.
- **Stability by comparing two polls' boxes.** Rejected: polls 5 ms apart can land inside one
  16 ms frame and read the same box while an animation is running. Animation frames are what
  Playwright compares, for this reason.
- **A larger verb set** (`yantra_wait_visible` / `_hidden`, `yantra_value`, …). Deferred until a
  consumer asks; every public verb is frozen once shipped.

## Amendment — 1.2.1

The P(-1) audit ([docs/audit/2026-12-06-audit.md](../audit/2026-12-06-audit.md)) changed four
rules of the wait. The decision above stands.

- **An op that fails on a changed page waits again.** The checks and the act are separate round
  trips, so the page can change between them: the element can be replaced, detached or covered.
  When the act fails, the element is checked once more. If it no longer passes, the wait goes
  on to the same deadline. If it still passes, the failure is `YANTRA_ERR_ACTION` at once.
  Through 1.2.0 every such failure was an ACTION error, and for `yantra_attr` it was a wrong
  "absent".
- **Some answers end the wait at once.** A transport answers `_YANTRA_CK_DEAD` when the browser,
  driver or session is gone, and `_YANTRA_CK_BADSEL` when the selector does not parse or names
  no element. Waiting cannot change either. The wait stops with `YANTRA_ERR_CONNECT` or
  `YANTRA_ERR_ACTION` ("invalid selector"). Through 1.2.0 both waited out the deadline and
  reported `NO_ELEMENT`.
- **The reason survives a late miss.** When some pass matched and failed a check, a final pass
  that matched nothing still reports `NOT_ACTIONABLE` with the last reason, not `NO_ELEMENT`.
- **Passes are 5 ms apart from start to start.** A pass that took longer (a click check waits two
  frames) is followed at once.

Two candidates were weighed and not taken:

- **Skipping the stability frames when nothing is animating.** `getAnimations()` cannot see
  JS-timer movement. A single sample cannot tell a still element from one whose timer has not
  fired yet, and one frame halves the window in which a 16 ms timer is seen. Two frames stays:
  it is Playwright's cost, and the click benchmark is at parity.
- **Trusted input for CDP clicks** (`Input.dispatchMouseEvent`). This is still a separate
  decision. It changes what a click is, so it belongs in a minor. (Taken in 1.3.0, below.)

## Amendment — 1.3.0

**`yantra_click` over CDP is real input.** Once the element passes its checks, the page
re-checks the hit target and answers the click point. The browser then gets
`Input.dispatchMouseEvent` move, press and release there. The page sees what a user's
click produces:
- trusted events (`isTrusted`);
- mousedown, pointerdown and mouseup before the click;
- focus moving to the element.

WebDriver's Element Click has always given that, and so does Playwright. Through 1.2.1 CDP
dispatched a JS `click()`: one untrusted click event, with nothing before it and focus left
where it was. A page that listens for `mousedown`, or checks `isTrusted`, did not react.

- **The point comes back as two integers** (hundredths of a CSS pixel), and yantra formats
  them itself. Nothing the page returns is spliced into the CDP command, so a page that
  overrides `getBoundingClientRect` cannot inject one.
- **All three events go out before any reply is read.** Chromium holds a mouse move for the
  next animation frame, and a press behind it releases it at once. Awaiting the move alone
  cost a frame per click. With the pipelined form the click stays at 33.3 ms, Playwright's
  parity.
- **`yantra_click_now` keeps the JS `click()`.** It is the opt-out for clicking what a user
  could not (hidden, covered), and real input there would hit whatever is on top. Over
  WebDriver both verbs use Element Click, as before.
- **A click covered at click time waits on.** The check and the click point are two
  evaluations. When the point finds something else at the centre, nothing is sent and the wait
  goes on, even if a re-check would pass, since the cover may be gone by then. At the deadline
  the click fails as "covered by another element".
- **The pointer stays where the click left it,** as after a user's click and over WebDriver.
  Hover state persists, and a `:hover` menu the click opened can cover the next click's target.
  Moving the pointer away after every click was weighed and not taken: it costs a round trip
  per click, any parking spot can hover something else, and a page may rely on the hover.

## Amendment — 1.3.3

**Receives events is judged piece by piece when the centre is not hit.** An inline element that
is broken over two lines, such as a link at a line end, has a bounding box whose centre can lie
on neither piece. It was refused as "covered by another element" on every web backend, though a
user clicks it without trouble. Now:

- the centre of the bounding box is still tried first, so an element that passed before is
  clicked where it was;
- when that is not hit, the centre of each client rect (`getClientRects()`) is tried, and over
  CDP the click goes to the first one that is hit;
- an element covered on every piece is still "covered by another element".

Over WebDriver the driver picks the point, the centre of the first piece (W3C Element Click), so
there the first piece is the only one tried after the centre. While that piece is covered the wait
goes on, even when another piece is in the clear.
