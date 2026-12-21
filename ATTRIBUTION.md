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

### Synapse 2.0.4 dictionary extension

The second section of Shared/dialogue.tsv also includes 7,297 lower-frequency word forms from Hermit Dave’s English 2018 FrequencyWords list, adapted under the same CC BY-SA 4.0 terms above. Tests/extend_dialogue.py filters for an existing root and an observed spelling. It does not synthesize unobserved suffixes. The seed file is unchanged.

### Synapse Beta 5 contextual completions

CoreEngine/NextWords.hpp contains filtered, quantised continuation counts derived from the user roles in the initial portions of Taskmaster-1 (TM-1-2019/woz-dialogs.json and self-dialogs.json), by Bill Byrne, Karthik Krishnamoorthi, Chinnadhurai Sankar, Arvind Neelakantan, Amit Dubey, Kyu-Young Kim and Andy Cedilnik, Google LLC. Source https://github.com/google-research-datasets/Taskmaster/tree/master/TM-1-2019 under Creative Commons Attribution 4.0, https://creativecommons.org/licenses/by/4.0/ . Tests/build_next.py documents filtering and the validation split. The table contains hashed contexts and frequent successor words. Conversation.hpp adds manually written English and Hinglish examples. No raw dialogue, human evaluation traces or device data are embedded in the build.

### Synapse 2.0.7 gesture model and context scores

Models trained and released by Destin Moss via youcoded.ai, 2026.
The MIT swipe-model.bin from https://huggingface.co/youcoded/swipe-typing is bundled unchanged. SHA-256 941272a7017229a73e07d1c0bd766757e739174db3a42fb622c26256b8c46110.
CoreEngine/SwipeNet.hpp adapts the MIT inference code from https://github.com/itsdestin/swipe-keyboard (engine/src/swipe_net.cpp and engine/include/swipekb/swipe_net.hpp). The layout adapter, C++17 integration and word search use the Synapse keyboard and lexicon. See Shared/NOTICE.md, Shared/Swipe-MIT.txt and Shared/FUTO-SWIPE-DATA-LICENSE.txt, included with the model. No external word lists from that project are included.

CoreEngine/Bigram.hpp is generated from the Taskmaster-1 training fold credited above using Tests/build_kn.py. The counts are discounted and interpolated with continuation probabilities, then filtered, hashed and quantised for use as ranking bonuses.
