# 007 — sandhi's WebDriver verbs take no options, so yantra builds the W3C requests

The WebDriver and Appium backends ride sandhi's HTTP client, but since 1.2.1 they do not use
sandhi's WebDriver verbs (`sandhi_wd_*`, `sandhi_ap_*`) or `sandhi_rpc_call`. Those verbs take no
request options. `src/protocol/webdriver.cyr` builds each W3C request itself on
`sandhi_http_get_opts_a` / `sandhi_http_post_opts_a` and reads the replies with bayan. Going
back to the sandhi verbs would bring all four problems below back.

## What the option-less verbs cost

`sandhi_rpc_call` builds request options only to carry the endpoint's registered TLS policy.
None of the rest is set:

- **No time limit.** `read_ms` 0 means no `SO_RCVTIMEO` and a blocking connect. A driver that
  accepts the connection and never answers blocks the call for ever. That held through a
  `timeout 8` in the test that showed it, and a stuck chromedriver or a partitioned grid can do
  the same. The 5 s auto-wait cannot pre-empt a call already in flight.
- **A 256 KiB reply cap.** A real screen's Appium page source is often bigger. The call then
  fails with `SANDHI_ERR_PROTOCOL`, and the verb returned 0 with no error set.
- **256 KiB of never-freed heap per call.** sandhi allocates the whole cap as the receive
  buffer for every request. With the default allocator that cost ~266 KB per eval and ~808 KB
  per actionable click (1.2.0's benchmark). On Windows the bump heap is 16 MB; past it, every
  allocation is its own committed `VirtualAlloc`.
- **No pin on `POST /session` for mobile.** The open used `sandhi_http_post_opts` without the
  policy, so it went out with default trust.

## What yantra does instead

- Every call gets options: a 15 s connect; 60 s, or 330 s for calls that can wait on a page load
  (past W3C's 300 s page-load timeout); a 256 KiB or 16 MiB reply cap; the session's pin policy.
- Every call runs in the session's arena (`arena_allocator_growable`), reset at the start of the
  next call. Whatever a call hands back (an element id, a string) is copied to the global heap
  first.
- The pin is also registered in sandhi's endpoint-keyed registry, for one call that still goes
  through sandhi's RPC layer: the session DELETE. sandhi has no DELETE with options, so that
  call alone has no time limit.

The upstream ask is filed as cyrius
`docs/development/issues/2026-12-06-sandhi-rpc-calls-take-no-options.md`. The steps for when it
lands are under "Repair after cyrius fixes" in the roadmap.
