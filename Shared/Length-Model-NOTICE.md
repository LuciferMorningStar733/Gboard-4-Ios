# Spatial one-character length rescue: aggregate language/channel model

The numeric model contains only aggregate character n-gram counts, small mechanical edit counts and numeric weights. No source sentences, full-word lists, personal typing data, API keys or online requests. The text-only lane is disabled.

Sources used for aggregate training and internal validation:
- Existing Synapse lexicon and prior licensed source attribution in ATTRIBUTION.md / NOTICE.md.
- AI4Bharat Aksharantar, manually collected Hindi AK-Freq and Urdu AK-Uni training data, CC BY 4.0; Madhani et al., arXiv:2205.03018; https://huggingface.co/datasets/ai4bharat/Aksharantar (revision e418c1fc928d9f5393af33268472cf20c1891be8).
- Rajvee Sheth, Himanshu Beniwal, Mayank Singh. COMI-LINGUA: Expert Annotated Large-Scale Dataset for Multitask NLP in Hindi-English Code-Mixing. Findings of EMNLP 2025, CC BY 4.0. https://aclanthology.org/2025.findings-emnlp.422/ ; https://huggingface.co/datasets/LingoIITGN/COMI-LINGUA (revision 0214cb358e59e36da60e01d3d59ddd24df897749). Only recurring tokens unchanged in all three annotator normalizations, aggregated into character n-grams.
- Palin et al., How do People Type on Mobile Devices? Observations from a Study with 37,000 Volunteers, MobileHCI 2019, dataset https://userinterfaces.aalto.fi/typing37k/ ; aggregate mechanical edit events, no raw sentences or participants. See existing source notices.
- Google Tap Typing with Touch Sensing Images, CC BY 4.0, Lertvittayakumjorn et al., UIST 2024, DOI 10.1145/3654777.3676420, https://github.com/google-research-datasets/tap-typing-with-touch-sensing-images . Synthetic contact composites used for evaluating physical-context candidate models.
- ESDB / SCOWL copyright 2000-2026 Kevin Atkinson, permissive license retained in existing attribution and source notices. No novel dictionary entries added.

CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ . Derived aggregate training only; providers do not endorse Synapse.

Additional internal training/validation negative controls used Open English WordNet (CC BY 4.0), Wiktionary page-title/category metadata (CC BY-SA 4.0, contributors), and the prior pinned OpenSubtitles word-frequency data as observed-token-only controls; no full source text or exact new token lists are included. Existing seed provenance and rights caveat in ATTRIBUTION.md remains unchanged. See Shared/NOTICE.md for the complete existing SCOWL/WordNet and other upstream notices.
