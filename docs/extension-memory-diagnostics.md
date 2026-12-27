# Local, opt-in physical keyboard memory diagnostics (candidate)

The existing advisory os_proc_available_memory() pressure guard is not a
measurement of memory consumed. When the existing Diagnostics toggle is enabled,
the keyboard extension now samples its own process via task_info(TASK_VM_INFO)
using one call at the existing 250 ms monitoring interval and when a drawer is
opened/closed. Failure/partial kernel results are discarded, not recorded as
zero. The same process reader reports resident memory (RSS) and physical
footprint separately. The keyboard's local aggregate report tracks the last
and sampled maximum bytes for typing/drawer closed, Emoji/GIF drawer, and other
drawers, sample count, OS version and whether the data came from a simulator.
No text, host identity, cursor, exact timestamps or logs are stored by this
additional diagnostic; nothing uploaded. No footprint calls when the existing
Diagnostics toggle is off. Samples are buffered with existing periodic saves.
Old imports decode with nil memory values; validation rejects malformed or
impossible readings; resetting memory samples clears only the memory aggregates; resetting all counters also clears them. Samples
from different OS or simulator/device categories do not merge.

A physical iPhone tester can enable Diagnostics inside the keyboard's gear,
reset memory samples, close the drawer, type/swipe and open/close emoji/GIF, then
read the three memory stages in the keyboard report; copy the local summary
only if they choose. A sampled maximum may miss a transient peak; simulator
memory is not physical-device proof. RSS and physical footprint are different
metrics; neither is os_proc_available_memory() headroom. The 28 MiB gate
remains unverified until physical measurement on the user's device. Current
candidate is local, no Swift/device result yet.

Rapid-tab-close keyboard safety: the detached emoji load now receives structured
cancellation from its SwiftUI task. Already-canceled loads avoid reading the
catalogue, and canceled in-progress loads skip or stop subsequent indexing
and never publish a partial snapshot. A synchronous JSONDecoder call can finish
before checking cancellation, so this is a bounded improvement, not a claim
of zero temporary allocations. Added deterministic canceled-factory test.

## Physical iPhone 14 Plus QA protocol (after hosted OTA verification)

1. In the keyboard's gear, turn on **Measure stalls, input timing, routing and
   memory** and reset only memory samples. Close settings.
2. With airplane mode enabled if practical, type an ordinary 30–60 second
   English/Hinglish/Dakhani/CLI passage, then repeat with two thumbs at normal
   fast speed. Try quick swipe-to-tap switches. Inspect for ghost/missing or
   reordered taps.
3. Open emoji, search for "lol", "chai", "bharat", and "pyaar"; use a
   skin-tone and a multi-person/ZWJ sequence in an ordinary private draft.
   Switch to GIF and back, close the drawer; repeat open/search/close several
   times. Offline emoji and local authorized clips do not need an API key.
4. Reopen app/field, plus Spotlight where supported. Open the gear and inspect
   the three memory stages; record OS, device vs simulator, sample count, last
   reading and sampled max RSS and physical footprint. A screenshot of this
   aggregate panel is sufficient; no actual typed text needs to be shared.
5. Inspect after closing the drawer and again after a few seconds. If RSS
   exceeds 28 MiB, report it separately from physical footprint and advisory
   headroom. A simulator sample or a sampled point under the cap is not proof
   of a universal peak. Disable diagnostics after the QA session if desired.
