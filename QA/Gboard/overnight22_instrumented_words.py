# Fresh ordinary editor, real device-local touchscreen events, fixed cadence.
# Never select the target by suggestion or change language/correction to pass.
# Broader preregistered 15-control exact gate, minimum 12/15, both original failures reported, max two trials.
import base64, statistics
normal=open("QA/Gboard/extreme14_normal_words.py").read().split("# Actual positive auto-correction controls remain mandatory.")[0]
exec(normal)
ctrl=open("QA/Gboard/ensure_correction_on.py").read().split("rows=[]\nfor trial in range(2):")[0]
exec("import base64,statistics"+ctrl.split("import base64,statistics",1)[1])
INTERVAL_MS=150
PRECOMMIT_MS=3700
POSTCOMMIT_MS=900

def driver_word(text, m):
    plan=[{"x":m[c][0],"y":m[c][1],"interval":INTERVAL_MS} for c in text]
    payload=base64.b64encode(json.dumps(plan).encode()).decode()
    command="CLASSPATH=/data/local/tmp/gboard-motion-driver.jar app_process /system/bin qa.gboard.MotionDriver "+shlex.quote(payload)
    out=shell(command,False)
    for line in reversed(out.splitlines()):
        try:
            value=json.loads(line)
        except Exception:continue
        if "down_uptime_ms" in value:
            assert value["all_events_injected"],"MotionDriver reported an injection failure"
            assert len(value["down_uptime_ms"])==len(text)==len(value["up_uptime_ms"]),"Incomplete actual event timestamps"
            return value
    raise RuntimeError("Device-local MotionDriver unavailable without permissions changes")

def stable_field():
    samples=[]
    for _ in range(4):
        samples.append(file("field"))
        time.sleep(.20)
        if len(samples)>=3 and samples[-1]==samples[-2]==samples[-3]:
            return samples[-1],samples
    return samples[-1],samples

def capture_controls(seq):
    shot(seq+"-preboundary")
    try:
        root=tree(seq+"-suggestion-strip")
        nodes=[n for n in root.iter("node") if n.get("package")==pkg]
        labels=[{"text":n.get("text"),"description":n.get("content-desc"),"bounds":n.get("bounds")} for n in nodes if n.get("text") or n.get("content-desc")]
    except Exception as e:
        labels=[{"instrumentation_error":repr(e)}]
    save_result(seq+"-labels.json",labels)
    return labels

def fixed_commit(prefix,raw,seq=None):
    g=start(prefix,False);m=mFor(g)
    # Normal editor must remain active on each newly-created field.
    editor=file("editor-options").strip()
    assert (int(editor,16)&0x01000000)==0,"Unexpected incognito EditorInfo"
    assert int(file("editor-type").strip(),16)&0x8000,"Host auto-correction inputType not requested"
    rawtrace=driver_word(raw,m)
    start_wait=time.monotonic()
    # Fixed initial dwell; control candidate screenshot/inspection is
    # observational only. No candidate click, no score-aware changes.
    time.sleep(1.0);before,before_samples=stable_field()
    labels=capture_controls(seq) if seq else None
    remaining=PRECOMMIT_MS/1000-(time.monotonic()-start_wait)
    if remaining>0:time.sleep(remaining)
    actual_before=file("field")
    committrace=driver_word(" ",m)
    observed_gap=committrace["down_uptime_ms"][0]-rawtrace["up_uptime_ms"][-1]
    time.sleep(POSTCOMMIT_MS/1000)
    after,after_samples=stable_field()
    if seq:shot(seq+"-postboundary")
    return {"before":actual_before,"initial_before":before,"after":after,"before_samples":before_samples,"after_samples":after_samples,"raw_trace":rawtrace,"commit_trace":committrace,"actual_gap_ms":observed_gap,"candidate_labels":labels,"editor_options":editor}

# Establish boot and actual IME/normal-editor readiness. No typed warmup,
# credentials, data clearing, or language model training. The literal
# alphabet calibration repeats with MotionDriver at the same cadence.
boot={"sys_boot_completed":shell("getprop sys.boot_completed").strip(),"dev_bootcomplete":shell("getprop dev.bootcomplete",False).strip(),"user_unlocked":shell("cmd user is-user-unlocked 0",False).strip(),"bootanim":shell("getprop init.svc.bootanim",False).strip()}
save_result("boot-readiness.json",boot)
assert boot["sys_boot_completed"]=="1","Android has not reported boot complete"
g=start("",True);m=mFor(g);trace=driver_word(alphabet,m);time.sleep(.9)
observed,samples=stable_field()
save_result("direct-geometry-control.json",{"trace":trace,"actual":observed,"samples":samples,"expected":alphabet})
assert observed==alphabet,"Device-local touch calibration not exact"
g=start("",False);m=mFor(g)
served=shell("dumpsys input_method",False)
(D/"served-editor.txt").write_text(served)
info={"editor_options":file("editor-options").strip(),"host_editor_type":file("editor-type").strip(),"selected":shell("settings get secure default_input_method").strip(),"language_settings_xml_available":(D/"normal-settings-home.xml").exists(),"boot":boot}
save_result("served-editor-control.json",info)
assert info["selected"].startswith(pkg+"/")
assert int(info["host_editor_type"],16)&0x8000
assert (int(info["editor_options"],16)&0x01000000)==0
time.sleep(60)
print("15-control gate (12/15 minimum, all raw exact). Original three controls retained; twelve common typos predeclared and excluded from matched corpus. FIXED readiness: boot confirmed, normal editor, 60s idle active IME, no warmup text; precommit 3.7s and fixed device-local 150ms taps",flush=True)
rows=[]
for trial in range(2):
    for ci,(raw,target) in enumerate([("mesage","message"),("setings","settings"),("corection","correction"),("teh","the"),("recieve","receive"),("wierd","weird"),("definately","definitely"),("tommorow","tomorrow"),("becuase","because"),("seperate","separate"),("adress","address"),("beleive","believe"),("occured","occurred"),("acheive","achieve"),("freind","friend")]):
        for attempt in range(2):
            r=fixed_commit("",raw,f"control-{trial+1}-{ci+1}-{attempt+1}")
            if r["before"]==raw:break
        row={"trial":trial+1,"raw":raw,"target":target,"raw_exact":r["before"]==raw,"match":r["after"]==target+" ",**r}
        rows.append(row)
        save_result("correction-positive-control.json",rows)
        print("CORRECTION POSITIVE CONTROL",json.dumps({k:v for k,v in row.items() if k not in ("raw_trace","commit_trace","candidate_labels","before_samples","after_samples")}),flush=True)
    recent=rows[-15:]
    if all(r["raw_exact"] for r in recent) and sum(r["match"] for r in recent)>=12:break
    time.sleep(3)
recent=rows[-15:]
ok=all(r["raw_exact"] for r in recent) and sum(r["match"] for r in recent)>=12
state={"switch_before":before,"switch_after":after,"positive_control_pass":ok,"controls":rows,"note":"Fresh connected synthetic normal EditorInfo, no typed warmup, no login and no suggestion selection; personalization globally OFF not verified.","cadence_ms":INTERVAL_MS,"fixed_minimum_commit_dwell_ms":PRECOMMIT_MS}
save_result("correction-mode-control.json",state)
assert ok,"Gboard independent 15-control gate failed (minimum 12/15 and exact raw); no corpus scored"
corr=[]
for i,(prefix,raw,target,required) in enumerate(corpus["corrections"],1):
    for attempt in range(2):
        r=fixed_commit(prefix,raw)
        if r["before"]==prefix+raw:break
    row={"case":i,"category":corpus["categories"][i-1],"prefix":prefix,"raw":raw,"target":target,"required":required,"raw_exact":r["before"]==prefix+raw,"match":r["after"]==prefix+target+" ","actual":r["after"],**r}
    corr.append(row);save_result("corrections.json",corr)
    print("CORRECTION",json.dumps({k:v for k,v in row.items() if k not in ("raw_trace","commit_trace","candidate_labels","before_samples","after_samples")},ensure_ascii=False),flush=True)
valid=[r for r in corr if r["raw_exact"]]
protected=[r for r in valid if r["raw"]==r["target"]]
typos=[r for r in valid if r["raw"]!=r["target"]]
summary={"total":len(corr),"valid":len(valid),"exact":sum(r["match"] for r in valid),"protected_total":len(protected),"protected_exact":sum(r["match"] for r in protected),"clear_total":len(typos),"clear_exact":sum(r["match"] for r in typos),"clear_withheld":sum(r["actual"]==r["prefix"]+r["raw"]+" " for r in typos),"clear_nonexact_changed":sum(not r["match"] and r["actual"]!=r["prefix"]+r["raw"]+" " for r in typos),"categories":{k:{"valid":sum(r["category"]==k for r in valid),"exact":sum(r["category"]==k and r["match"] for r in valid)} for k in set(corpus["categories"])},"note":"Actual Android center taps with controlled cadence and per-word preboundary dwell; not a passage speed or physical-device latency benchmark; network-enabled fresh official Gboard, synthetic inputs exclusively and no account login."}
# Independent #20/#21/#23 overlap disclosed by parent before Android run.
# Keep immutable 100 original rows; exclude these seven from unseen match.
overlap={"birefringnce","interleavign","kidharich","baitho","pareshani","masroofiyat","shikayat"}
matched=[r for r in valid if r["raw"] not in overlap]
match_prot=[r for r in matched if r["raw"]==r["target"]]
match_clear=[r for r in matched if r["raw"]!=r["target"]]
summary["unseen93"]={"declared_raw_overlap_exclusions":sorted(overlap),"total":93,"valid":len(matched),"exact":sum(r["match"] for r in matched),"protected_total":len(match_prot),"protected_exact":sum(r["match"] for r in match_prot),"clear_total":len(match_clear),"clear_exact":sum(r["match"] for r in match_clear),"clear_withheld":sum(r["actual"]==r["prefix"]+r["raw"]+" " for r in match_clear),"clear_nonexact_changed":sum(not r["match"] and r["actual"]!=r["prefix"]+r["raw"]+" " for r in match_clear),"categories":{k:{"valid":sum(r["category"]==k for r in matched),"exact":sum(r["category"]==k and r["match"] for r in matched)} for k in set(corpus["categories"])}}
save_result("word-summary.json",summary);print("GBENCH OVERNIGHT22 WORD SUMMARY",json.dumps(summary),flush=True)
