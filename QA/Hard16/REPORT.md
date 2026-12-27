# Fixed historical matched corpus replay (not new Gboard measurement)

Product parent: c08caf64d72f2d56f4c6e38034a2139001a36048 (Beta38 candidate). All four Swift harness files exact from 8143e0c8bce7f37581278943b5127916d753a756; source corpus 83130f264faf37988405a5b868ae63b533fb0f9f, SHA e13b96ac56ce6331b1e2c51f6341feeb3a3c8ece5660a6b0ef4b95c20b0ad81e. Dictionary index byte-identical to earlier historical fixture, independently extracted from verified Beta37 release; Beta38 does not change it. Isolated QA only, no package/publisher workflow on this branch.

Actual historical Android Gboard 18.0.3.954559732-preload-x86_64 run 51968776951, job 160678611056, positive controls 3/3, raw input exact 278/278, exact output 245/278, required 229/260, protected 192/198, required typo 37/62 correct, 15 withheld, 10 wrong. Personalization-off not verified, fresh offline synthetic-only without credentials. Word-level centered Android taps not timing, compares the same fixed corpus to current iOS direct and off-centre controller. Subsequent Gboard controls failed, so no new matched score or blanket Gboard superiority claim. This is a known regression corpus, not unseen test. Pace and swipe results are separate simulator measurements with no paired historical Gboard timings.

Previous fixed Beta34 replay (52067362296): 225/278 direct, 228/278 off-centre, actual paced 86.21 WPM, 2/2 literal and 0/2 exact corrected passages, 12/22 mixed swipes, no geometry misses. Identical corpus and harness hashes. This is fixed regression, not previously unseen and not a fresh Gboard run.

Beta36 fixed replay 52070688836: 231/278 direct, 239/278 off-centre; required valid195/198 and typos27/62, exploratory17/18. Paced86.22WPM 806 chars 2/2 literal, 0/2 corrected passages, 0 geometry misses; 12/22 swipe transitions with all taps preserved. Same historical corpus, not contemporary paired benchmark.

Beta38 exact-contact native replay scored 246/278; actual hosted controller measurement pending. This native result is not new Gboard evidence or an independent holdout.
