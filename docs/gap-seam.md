# Beta 71: guarded missing-space suggestion

The normal letter, space, period, domain/filename and swipe routes remain
unchanged. A physical letter tap in the visual gap above Space can mark only
that current contact when the actual unadjusted hit still selects the same
bottom-row letter. Exact key rectangles, punctuation, synthetic/accessibility
taps and protected fields do not supply that marker. The marker is ephemeral:
it follows ordered tap delivery and is cleared on context reanchors, deletion,
swipes, field/host changes and editing resets. It is not learned or logged.

After the canonical primary rank is ready, the optional manual-only lookup
can test one or two marked positions. An existing native first-ranked split
of the two intact halves must match exactly, with no ordinary automatic
correction, protected/known/learned raw word, ambiguity, or duplicate. The
primary choice and literal remain visible, and the seam offer is never an
automatic boundary candidate. A separate semantic press tag and exact live
cursor check prevent a stale offer from editing another field or token.
Only an explicit tap commits the split and trailing Space; undo is
acknowledgement-gated and does not teach the phrase or contact offsets.

Research motivation: on previously opened actual source traces from the
Google Tap Typing with Touch Sensing Images dataset (Lertvittayakumjorn et al.,
UIST 2024, DOI 10.1145/3654777.3676420, CC BY 4.0, public
https://github.com/google-research-datasets/tap-typing-with-touch-sensing-images),
a counterfactual projected source-gap diagnostic examined 34 exact missed-space
seams across FIT and participant-disjoint development cohorts. The existing
engine had no matching automatic/visible answer; a frozen manual probe found
24 matching visible split alternatives. One FIT offer was wrong against a
different boundary label and two offers had no exact scored label. Only two
strict automatic opportunities were observed; no automatic change was shipped.
This is source-remapped research, not iPhone touch accuracy, not a final blind
or matched Gboard benchmark. No source utterances, identifiers, traces,
trained weights, or wordlist additions are included.

The existing local native historical comparison retained 187,245 decisions
and the 5,098 required clean cases in the native prototype. Actual device
touch/latency/footprint remains unverified; hosted simulator and native
contract tests must pass before publication. The newly added optional work
is after the canonical boundary cache and limited to two markers.
