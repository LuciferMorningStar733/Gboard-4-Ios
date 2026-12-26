# Perceived input response: isolated latency pass

Baseline: `843f0142dcad4a8ae9a67d15befd382825159216` (fast-typing fixes).

## Proven source paths and changes

- Ordinary taps still produce haptic/pressed-key feedback on touch-down and commit text on touch-up. This permits cancellation, long-press and swipe classification. We have not moved any literal insertion earlier than release.
- In an uninterrupted acknowledged in-word literal sequence, the previous code reads proxy context for the initial cursor check, for capitalization (when enabled), again to obtain the same acknowledged cursor and again after insertion. The optimized path reuses only the exact initial cursor match (no host edit between reads) and skips capitalization context unless the start of a token can actually capitalize. The post-insert check stays fresh. The mock-proxy regression asserts two reads rather than up to four on this path. Boundaries, unexpected changes, delayed echoes, selections and swipe transitions keep their existing guards/reads.
- An already-overlapping literal touch cannot become a glide. It now stops collecting coalesced swipe points and follows the same ordered tap delivery without constructing an unused release path. Cancellation, space trackpad, delete and long gestures retain their routing.
- The candidate strip receives immediate and asynchronous updates. Identical font, border and colour state is no longer reapplied on each update. Candidate tags, enabled status, displayed text and accessibility semantics remain synchronized with current suggestions. A regression checks identical rendering does not reapply styles.
- Superseded prediction tickets now stop after the primary native rank, before an unnecessary joined lookup, and again before main presentation. A deterministic test queues an obsolete completed result on Main, replaces its ticket, then verifies only the current callback is delivered. Native ranking remains asynchronous and the independent word-boundary read path remains unchanged.
- The cosmetic key-depth animation duration changes from 55/115 ms press/return to 33/66 ms. It cannot delay the input delegate; this only makes the visible depth response shorter and retains the existing Reduce Motion/settings checks.

## Optional timing measurements

A local buffered aggregate stores count, average, peak and counts over one frame/50 ms per stage, plus immediate context-match counts. Collection is opt-in through the existing diagnostics toggle; no typed text, coordinates, individual event timestamps, document identifiers or new network access is added. The existing periodic save flushes the aggregate, avoiding model publication on every measured tap.

Measurements cover UIKit touch duration, touch-down handler work (including feedback requests), release-handler to ordered delegate delivery, before-insertion work, synchronous host proxy insertion and any pending swipe barrier. These do not measure the screen's physical touch sensor latency, actual haptic onset, or the host application's rendered glyph. A context mismatch can also reflect a rolling window, unavailable field or external edit, and is not proof of a delay.

The local test suite includes the original rapid tap/cancellation/swipe/echo protections and new UIKit/XCTest regressions. A Linux host can run native C++ tests and syntax/layout checks but cannot execute UIKit/XCTest or measure physical iPhone performance. Use PHYSICAL_TEST_CARD.md before claiming improved device latency.
