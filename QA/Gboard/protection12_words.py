# Method-specific warmed no-learning AVD: wait for local model readiness before fixed positive control.
control=open("QA/Gboard/ensure_correction_on.py").read()
control=control.replace("rows=[]\nfor trial in range(2):", "g=start('',False);m=mFor(g);enter('the keyboard keeps working while the language model prepares for the next word ',m);time.sleep(45);print('MODEL READINESS wait 45s with ordinary host active and no-personalized-learning',flush=True)\nrows=[]\nfor trial in range(2):")
exec(control)
exec(open("QA/Gboard/hard11_words.py").read().split("\n",1)[1].replace("GBENCH HARD11","GBENCH PROTECTION12"))
