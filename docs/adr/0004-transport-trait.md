# 0004 — Verbs dispatch through a `Transport` trait

**Status**: Accepted
**Date**: 2026-12-06

## Context

Through 1.1.0 every public verb branched on the session's transport tag (`YANTRA_TP_CDP` /
`YANTRA_TP_WD`) and called the protocol module itself. Ten verbs each had two arms, the mobile
verbs had a third copy of the WebDriver arm, and the WebDriver locator dialect lived in
`web.cyr`.

1.2.0 adds the actionability wait (ADR 0003) and four element-state verbs. Written the old way,
each would need its own CDP and WebDriver arms. A future transport (BiDi, a native mobile agent;
see the roadmap) would add an arm to every verb.

cyrius has had checked trait objects since 6.7.8 (`dyn Tr`: a data word plus a compiler-built
vtable). The roadmap had parked "a Transport trait" until it did.

## Decision

**Verbs dispatch through a `Transport` trait.** Each session holds its protocol handle as a
`dyn Transport`. A verb is written once against the trait, and a new protocol is a new `impl`.

**The trait's methods:** `navigate`, `url`, `eval_str`, `eval_bool`, `locate`, `check`, `click`,
`send_keys`, `text`, `attr`, `close`.

- **`locate`** makes one attempt and returns an element reference: the selector itself for CDP
  (which addresses elements by selector), the W3C element id for WebDriver.
- **`check`** answers one actionability question for a reference under a mode (ADR 0003).
- **The wait loop** lives once, in `web.cyr`, on top of `locate` and `check`.
- **The impls:**
  - `YantraCdp` (cdp.cyr's 40-byte handle);
  - `YantraWd` (webdriver.cyr's handle). Its `mobile` flag picks the Appium locator dialect and
    the `/displayed` + `/enabled` check.

**The session** is `struct YantraSession { kind; backend; flags; tp; t: dyn Transport; }` (48
bytes).
- Offsets +0 to +24 are unchanged, so `yantra_session_kind` / `_backend` / `_flags` read what
  they always did.
- The transport tag stays at +24 for introspection, but nothing dispatches on it.

**Where it lives:** the trait, the session struct and both impls share
`src/protocol/transport.cyr`, placed after `cdp.cyr` and `webdriver.cyr` in `[lib] modules`.
That isn't the layout we'd choose: each impl belongs beside its protocol. It's forced by cyrius
6.7.18's `cyrius lint`, which checks a module alone and refuses an `impl` whose trait another
module declares. Filed as cyrius
`docs/development/issues/2026-12-06-lint-refuses-impl-of-a-sibling-module-trait.md`. The roadmap's
"Repair after cyrius fixes" section moves each impl back beside its protocol once cyrius fixes
it.

## Consequences

- **Positive**
  - Each verb is one body.
  - The actionability wait exists once.
  - Protocol specifics, including the WebDriver locator dialect (now `_wd_sel_*`), stay under
    `src/protocol/`.
  - The wait loop is testable with no browser: `tests/actionability.tcyr` implements the trait
    with a scripted fake.
- **Negative**
  - A session is 48 bytes, not 32.
  - Every call goes through a vtable: a few nanoseconds, far below any protocol round trip.
  - Until cyrius's lint fixes the gap above, adding a protocol means editing `transport.cyr`
    as well as adding the protocol's own file.
  - Every test and program include list carries one more module.
- **Neutral**
  - `_yantra_t` copies the session's dyn field into a local before returning it. cyrius 6.7.18
    refuses `return s.t;` though its guide allows it (cyrius
    `docs/development/issues/2026-12-06-return-of-a-dyn-field-is-refused.md`). This is the
    roadmap's second repair item.

## Alternatives considered

- **Keep the tag dispatch.** Rejected: 1.2.0 would have doubled the arms, and every new transport
  multiplies them.
- **A function-pointer table built by hand.** Rejected: it's what `dyn` already is, without the
  compiler checking that each impl has every method with the right arity.
- **Each impl in its own protocol module** (the natural layout). Chosen as the target, but
  deferred until cyrius's lint accepts it, because yantra's CI lints every module alone.

## Amendment — 1.3.3

**Each impl is beside its protocol**, the layout this decision wanted. cyrius's lint accepts an
`impl` whose trait another module declares since 6.7.20, so:

- the trait, `YantraSession`, `_yantra_session_new` and `_yantra_t` are in `src/main.cyr`;
- `impl Transport for YantraCdp` is in `cdp.cyr`, the `YantraWd` impl in `webdriver.cyr`;
- `src/protocol/transport.cyr` is gone from `[lib] modules` and every include list.

A new protocol is one new file under `src/protocol/`, with its impl. The last two Negative points
above no longer hold.

`_yantra_t` returns the session's dyn field directly, which cyrius has compiled since 6.7.21, so
the Neutral point is gone too.
