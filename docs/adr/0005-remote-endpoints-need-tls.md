# 0005 — Remote endpoints need TLS, and a pin can name its endpoint

**Status**: Accepted
**Date**: 2026-12-06

## Context

yantra drives WebDriver and Appium over HTTP. By default the endpoint is
`127.0.0.1`, where plain HTTP is fine. `yantra_web_set_host` /
`yantra_mobile_set_host` point a session at a remote grid or device farm. Since
0.8.2 the only way to get HTTPS there has been a sigil-signed SPKI pin.

The 1.2.1 audit ([docs/audit/2026-12-06-audit.md](../audit/2026-12-06-audit.md),
A34 and A64) found three gaps:

- **A remote host with no pin was driven over plain HTTP, silently.** That
  connection carries capabilities, typed text (passwords in login tests) and page
  sources. CLAUDE.md's security rule says endpoints authenticate via sigil-verified
  HTTPS certs. Nothing enforced it.
- **There was no HTTPS without a pin.** Cloud grids rotate their certificates, so
  pinning them is brittle. The only alternative was plain HTTP.
- **A pin named no endpoint.** The signature covered only the SPKI hash, which
  then applied to whatever host the session opened, for ever.

## Decision

From 1.3.0:

1. **Plain HTTP to a non-loopback host fails the open** with
   `YANTRA_ERR_CONNECT`, before any connection is made. A consumer who means it
   opts in with `yantra_web_allow_plaintext(1)` / `yantra_mobile_allow_plaintext(1)`.
   Loopback means what sandhi reaches without DNS:
   - an IPv4 literal in `127.0.0.0/8`;
   - `localhost`, which plain HTTP dials as `127.0.0.1`.

   sandhi resolves every other name over DNS, and it reads no `/etc/hosts`. So
   a name that starts with `127.` (`127.attacker.example`) is remote, and so is
   `::1`. A review of the first draft caught that it trusted a `127.` prefix.
2. **`yantra_web_set_tls(on)` / `yantra_mobile_set_tls(on)`** turn on HTTPS
   without a pin. sandhi verifies the chain against the system's CAs and the
   host name. `set_tls(0)` returns to plain HTTP and drops any pin.
3. **Bound pins.** `yantra_*_set_tls_pin_bound_ed25519(desc, sig, pk)` and
   `…_hybrid` take a signed descriptor:

   ```
   yantra-pin-v1
   <host>:<port>
   <SPKI SHA-256, hex>
   <not_after, Unix seconds>
   ```

   The signature covers the whole descriptor. At open, the endpoint's host (ASCII
   case-insensitive) and port must be the descriptor's, and the wall clock must
   be before `not_after`. Otherwise the open fails with `YANTRA_ERR_VERIFY`. A
   machine whose wall clock cannot be read fails closed. The bare-hash pin verbs
   stay, unchanged, for consumers who already sign hashes.

## Consequences

- **Positive**
  - Remote traffic is encrypted and authenticated unless the consumer says
    otherwise in code.
  - Cloud grids get plain HTTPS.
  - A signed pin can no longer be replayed against another endpoint, or after
    its key or certificate has been retired.
- **Negative**
  - A test that drives a grid over HTTP breaks at open until it adds
    `allow_plaintext(1)` (CHANGELOG [1.3.0], Breaking).
  - Eight more public verbs (50 → 58).
  - Expiry depends on the wall clock. A host with a wrong clock refuses a valid
    pin, or keeps an expired one.
- **Neutral**
  - The bare-hash verbs could be deprecated in a 2.0 once consumers move to
    bound pins.

## Alternatives considered

- **A warning instead of a refusal.** Rejected: yantra has no warning channel
  that a test run surfaces, so a warning would be as silent as the old behaviour.
- **Bind the existing pin verbs** (detect a descriptor by its first line).
  Rejected: an explicit verb says what the consumer signed, and the bare-hash
  verbs keep their exact meaning.
- **HTTPS with system trust as the only remote option.** Rejected: pins still
  matter for self-signed internal grids and for consumers who do not trust the
  system's CA set.

## Amendment — 1.3.3

**A pin does not make a self-signed endpoint reachable.** The last alternative above says pins
matter for self-signed internal grids. That was wrong. sandhi checks the pin in addition to the
certificate chain and the host name, so a self-signed grid is refused with the right pin as well
as with none (`SANDHI_ERR_TLS`, `YANTRA_ERR_CONNECT`). It has always failed closed; only this text
was wrong. An internal grid needs a certificate from a CA the machine trusts, and the pin then
narrows that trust to one key.
