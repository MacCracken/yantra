# 008 — A CDP read timeout closes the session, so the backstop is long

> **RESOLVED in 1.3.3.** cyrius 6.7.19's `ws_recv_frame_timeout` waits for a frame without
> reading, so a wait that runs out leaves the connection open. Each command now has a deadline of
> its own (below). The history is kept for the record.

## How a command waits (1.3.3)

`_cdp_await` reads frames until the command's reply, for at most **30 s** (`_cdp_reply_timeout_ms`).

- **At the deadline the command fails and the session stays open.** The late reply is skipped by
  its id when it comes, and the next verb gets its own. An actionability check that got no reply
  reports `YANTRA_ERR_CONNECT`, "the browser or driver no longer answers".
- **The deadline is looked at before every read,** so a page that keeps emitting events cannot
  extend the wait, and there is no limit on how many events may come first. Through 1.3.2 the wait
  gave up after 1000 frames: a script that adds 400 iframes makes Chromium send 2000 events before
  the reply, so it was reported as failed although it ran.
- **`SO_RCVTIMEO` (30 s, `_CDP_RECV_TIMEOUT_S`) stays as a guard for a stall inside a frame.** That
  still ends the session, since the place in the stream is lost.
- **Where the clock cannot be read** (`clock_now_ms` answers 0: a seccomp filter that refuses
  `clock_gettime`) the deadline is never passed, so the end of one timed wait is the command's end
  (1.3.5; it waited for ever). Each event begins the 30 s again there. The time waited is counted
  for the verb's own limit, which `_yantra_now_ms` (`src/runtime.cyr`) measures without a clock.
- **On an agnos kernel before 1.57.18** a socket cannot be waited for. There the read is bounded by
  `SO_RCVTIMEO` alone, and its expiry closes the session as it did before.

What can take that long: a navigation whose server is slow to commit, an eval whose promise takes
its time, a page busy in one long script. JS dialogs do not count: yantra dismisses them
(`Page.javascriptDialogOpening`), which is why the Page domain stays enabled.

---

**Original constraint (1.2.1 - 1.3.2).** yantra's CDP socket has a receive timeout
(`sock_set_recv_timeout`) so that a reply that never comes cannot hold `ws_recv_frame` for ever.
lib/ws.cyr treats an expired timeout as a broken stream and marks the connection `WS_CLOSED`, even
when it fires between frames with no byte of a frame read. Every later send was then refused, so
every later verb in the test failed. So the timeout could not be a per-command budget. It was a
backstop, set well past any normal wait: 30 s since 1.2.1, 10 s through 1.2.0. Filed as cyrius
`docs/development/issues/2026-12-06-ws-read-timeout-between-frames-closes-the-connection.md`.
