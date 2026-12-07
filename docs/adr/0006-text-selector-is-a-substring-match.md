# 0006 — `text:` is a substring match on every platform

**Status**: Accepted
**Date**: 2026-12-06

## Context

`text:<v>` is yantra's visible-text selector (src/main.cyr). Through 1.2.1 it
meant two different things:

- **On the web:** a case-sensitive substring of an element's own text: a
  substring like Playwright's `getByText`, though `getByText` ignores case.
- **On mobile:** an exact match (Android `UiSelector().text`, iOS `label` /
  `name` / `value ==`).

The same string matched different things depending on the backend. The 1.2.1
audit flagged it (A50) as a decision to make in a minor release, not a repair.

## Decision

`text:<v>` is a **case-sensitive substring** match everywhere from 1.3.0:

- **Web:** unchanged. The first element in `<body>` (not a `script`, `style` or
  `noscript`) with a text node of its own containing `v`.
- **Android:** `UiSelector().textContains("v")`.
- **iOS:** `label CONTAINS "v" OR name CONTAINS "v" OR value CONTAINS "v"`.

## Consequences

- **Positive**
  - One rule on every platform, a substring as with Playwright's `getByText`
    (case-sensitive here, where `getByText` ignores case).
  - A label's stable part, such as `text:Wi-Fi` for "Wi-Fi, On", matches without
    spelling the rest.
- **Negative**
  - A short `text:` on mobile can now match a longer label first. `text:OK` may
    find "OK Google" if it comes earlier in the hierarchy. Such tests need a more
    specific string, or an `@id/` / `~` selector (CHANGELOG [1.3.0], Breaking).
- **Neutral**
  - An exact form (`text=`?) can be added later, additively, if a consumer asks.

## Alternatives considered

- **Exact everywhere.** Rejected: unlike Playwright's `getByText`, which
  migrating web users expect, and the web form was already a substring.
- **Keep the difference, documented.** Rejected: the same selector string would
  keep meaning two things.
- **Case-insensitive** (`CONTAINS[c]`, a lowered XPath). Rejected for now: the
  web form has always been case-sensitive, and changing both at once would be two
  breaks.
