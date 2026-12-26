# Synapse Beta 17: punctuation and emoji access

No engine, ranking, gesture, or network changes. A straight apostrophe hold offers ’ and ‘; a straight double quote hold offers “ and ”. A slash hold offers backslash, plus hold offers ±, and the existing period hold cycle adds … after its previous alternatives. The corresponding accessibility actions offer the same characters. The slightly smiling face 🙂 is appended to the existing Smileys drawer without displacing an existing entry. Existing direct and held choices are preserved.

## Verification

- Quote-only candidate: [independent Unicode #3 matrix](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51926037961) (16/16 required supported vs 10/16 on Beta 16).
- Final symbol candidate: [independent Unicode #5 matrix](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51929595899). Fifteen required supported and exact, vs seven on quote-only candidate; eight hosted tests zero failures, twelve host-seeded grapheme deletions exact. Existing straight quotes, slashes, electrical symbols, rupee, percentage and underscore remain available. Actual timer paths for the new holds and existing choices verified. Smiley catalogue support verified, not physical system keyboard drawer action.
- The same released full dictionary index was pinned throughout. Hosted UIKit tests are not physical iPhone touch measurements; actual Settings activation and physical replay remain unverified.
- Beta 16 remains an immutable rollback asset; no stable/master changes.
