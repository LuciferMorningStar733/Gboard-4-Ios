# Dictionary & Asset Attribution

- **Base English Vocabulary (`Shared/lexicon_en_in.tsv`, 76,827 total entries):** Derived from SCOWL / Hunspell `en_US` open-source wordlist (BSD/MIT-compatible SCOWL license), merged with frequency-boosted `en-IN` spellings (`colour`, `organise`, `favourite`, `centre`, `rupees`, `lakhs`, `crores`), everyday Hinglish & Hyderabad/Deccani vocabulary, Indian cities/neighborhoods, tech/mobile-modding short forms (`ipa`, `apk`, `adb`, `sidestore`, `hyperos`, `gguf`, `nvme`, `rclone`), and internet/savage slang (`lmao`, `lmfao`, `bruh`, `ngl`, `tbh`, `fr`, `cooked`, `delulu`, `rizz`, `lowkey`, `deadass`).
- **Optional External Open-Source Frequency Expansions:**
  - **SymSpell (`wolfgarbe/SymSpell`, MIT):** `frequency_dictionary_en_82_765.txt` (82,765 English frequency-ranked words) and `frequency_bigramdictionary_en_243_342.txt` (243,342 bigrams).
  - **WM Keyboard Data (`wasi-master/wmkeyboard-data`):** Open-source English/Hinglish context wordlists.
  - **FUTO Keyboard / OpenBoard (`futo-org/android-keyboard`):** Open-source LatinIME dictionaries.
- **No Google Artwork, Fonts, or Proprietary Gboard Code:** All UI icons use Apple SF Symbols or clean vector geometry; typography uses Apple system San Francisco (`UIFont.systemFont`).
