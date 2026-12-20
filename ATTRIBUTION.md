# Source and distribution notes

The supplied archive and separate TSV are byte-identical for the dictionary. The file contains 76,827 entries. The previous attribution named SCOWL / Hunspell en_US with custom Indian English, Hinglish, tech and slang additions. There is no exact upstream release, generation manifest, complete license file or provenance for the frequency column in the upload. Treat the seed as supplied for private testing. Redistribution rights have not been independently established. Obtain the matching notices and confirm provenance before publishing or distributing the dictionary.

The engine provides a separate fallback entry for “lets”. No additional external lists were merged. The delete index and gesture scoring are local C++ code derived from the supplied project. Native labels use system typography and SF Symbols. No Google assets are bundled.

### Offline swipe language model

Tests/train.cjs counts one-, two- and three-word sequences from seven public domain English books in GITenberg plain text editions. Only hashed, quantized aggregate scores are compiled in SwipeModel.hpp. No excerpts, external service or personal messages are used. The conversational supplement in GlassBoardEngine.cpp is separately authored. Historical fiction is a biased prior for modern chat and local user choices help personalize ranking.

- https://github.com/GITenberg/Pride-and-Prejudice_1342 — 1342.txt
- https://github.com/GITenberg/Alice-s-Adventures-in-Wonderland_11 — 11.txt
- https://github.com/GITenberg/The-Adventures-of-Sherlock-Holmes_1661 — 1661.txt
- https://github.com/GITenberg/Emma_158 — 158.txt
- https://github.com/GITenberg/Little-Women_514 — 514.txt
- https://github.com/GITenberg/The-Time-Machine_35 — 35.txt
- https://github.com/GITenberg/Treasure-Island_120 — 120.txt

### Synapse 2.0.2 conversational frequencies

Shared/dialogue.tsv is separate from the unmodified seed. Adapted from Hermit Dave’s FrequencyWords, English OpenSubtitles 2018 counts, https://github.com/hermitdave/FrequencyWords/blob/master/content/2018/en/en_50k.txt . The adapted data is licensed under CC BY-SA 4.0, https://creativecommons.org/licenses/by-sa/4.0/ . Filtered by count (at least 1200), spelling, length and contraction handling. Weights are round(1650 × (count/1200)^0.53), capped at 50000. These are subtitle frequencies and may overrepresent names or scripted dialogue.
