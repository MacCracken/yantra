# 008 — A CDP read timeout closes the session, so the backstop is long

yantra's CDP socket has a receive timeout (`sock_set_recv_timeout`) so that a reply that never
comes cannot hold `ws_recv_frame` for ever. But lib/ws.cyr treats an expired timeout as a broken
stream: `_ws_recv_exact` returns -1 for `-EAGAIN`, and `ws_recv_frame` marks the connection
`WS_CLOSED`. That happens even when the timeout fires between frames, with no byte of a frame
read. Every later send is then refused, so every later verb in the test fails.

So the timeout cannot be a per-command budget. It is a backstop, set well past any normal wait:
**30 s** since 1.2.1 (`_CDP_RECV_TIMEOUT_S`; 10 s through 1.2.0). Things that can still reach it:

- **A navigation whose server is slow to answer.** `Page.navigate` replies only when the
  navigation commits. A cold dev-server compile can take longer than 10 s, which is why it is no
  longer 10.
- **An eval whose promise takes longer than 30 s to settle.**
- **A JS dialog that nothing answers.** `alert` / `confirm` / `prompt` blocks `Runtime.evaluate`.
  yantra dismisses them on `Page.javascriptDialogOpening` (1.2.1), and that is why the Page
  domain stays enabled.

The fix belongs in lib/ws.cyr: a timeout before the first byte of a frame should leave the
connection open, or there should be a portable "wait until readable". It is filed as cyrius
`docs/development/issues/2026-12-06-ws-read-timeout-between-frames-closes-the-connection.md`.
When it lands, `_cdp_await` gets a per-command deadline (roadmap, "Repair after cyrius fixes").
