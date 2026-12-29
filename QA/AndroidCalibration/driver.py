#!/usr/bin/env python3
"""Calibration-only driver for one explicitly started, isolated Android emulator.

No real devices, no root, no application data access, no credentials. The
only content read is synthetic fixture and visible stock keyboard accessibility
tree. If the stock package or UI cannot be verified, abort rather than guess.
"""
from __future__ import annotations
from dataclasses import dataclass
import re, subprocess, time, xml.etree.ElementTree as ET, json, sys
from pathlib import Path

IME = "com.google.android.inputmethod.latin"
FIXTURE = "qa.synapse.calibration.v2"
VERSION = "18.0.3.954559732"
SERIAL = "emulator-5554"
CONTROLS = [
 ("becuase","because"), ("becuase","because"), ("becuase","because"),
 ("mesage","message"),("setings","settings"),("corection","correction"),
 ("teh","the"),("recieve","receive"),("wierd","weird"),("definately","definitely"),
 ("tommorow","tomorrow"),("becuase","because"),("seperate","separate"),
 ("adress","address"),("beleive","believe"),("occured","occurred"),
 ("acheive","achieve"),("freind","friend")]
class Blocked(RuntimeError): pass

@dataclass(frozen=True)
class Node:
    package: str
    text: str
    desc: str
    bounds: tuple[int,int,int,int]
    enabled: bool
    cls: str
    @property
    def center(self):
        a,b,c,d=self.bounds
        return ((a+c)//2,(b+d)//2)
    @property
    def labels(self):
        return (self.text.strip(),self.desc.strip())

def parse(xml: str, width:int, height:int) -> list[Node]:
    if width<=0 or height<=0 or len(xml)>2_000_000:
        raise Blocked("invalid screen or oversized accessibility tree")
    try: root=ET.fromstring(xml)
    except ET.ParseError: raise Blocked("accessibility tree unreadable") from None
    result=[]
    for el in root.iter("node"):
        s=el.get("bounds","")
        m=re.fullmatch(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]",s)
        if not m:continue
        a,b,c,d=map(int,m.groups())
        if not (0<=a<c<=width and 0<=b<d<=height):continue
        result.append(Node(el.get("package",""),el.get("text",""),el.get("content-desc",""),(a,b,c,d),el.get("enabled","")=="true",el.get("class","")))
    return result

def unique(nodes:list[Node],pkg:str,label:str,cls:str|None=None)->Node:
    # Match only exact accessible labels and positive in-screen bounds. A
    # repeated key label/suggestion causes a refusal, never choose at random.
    match=[n for n in nodes if n.package==pkg and n.enabled and (cls is None or n.cls==cls) and label in n.labels]
    if len(match)!=1:raise Blocked(f"expected one visible {pkg} control labelled {label!r}; found {len(match)}")
    return match[0]

def field(nodes:list[Node])->Node:
    x=[n for n in nodes if n.package==FIXTURE and n.cls=="android.widget.EditText"]
    if len(x)!=1:raise Blocked("synthetic fixture editor not uniquely visible")
    return x[0]

def keyboard_grid(nodes:list[Node])->dict[str,Node]:
    buttons=[n for n in nodes if n.package==IME and n.enabled and n.cls in ("android.widget.Button","android.inputmethodservice.KeyboardView$Key")]
    keys={}
    row_strings=("qwertyuiop","asdfghjkl","zxcvbnm")
    for ch in "".join(row_strings):
        hits=[n for n in buttons if any(label in (ch,f"{ch}, key",f"Key {ch}") for label in n.labels)]
        if len(hits)!=1:raise Blocked("visible Gboard alphabet is not uniquely accessible")
        keys[ch]=hits[0]
    # Require all 26 individually accessible physical buttons arranged in
    # QWERTY order across three distinct rows. No guessed key coordinates or
    # isolated suggestion labels can establish the grid.
    if len(set(x.bounds for x in keys.values()))!=26:
        raise Blocked("keyboard keys overlap or are not distinct")
    spans=[]
    for row in row_strings:
        x=[keys[ch].center[0] for ch in row]
        y=[keys[ch].center[1] for ch in row]
        heights=[keys[ch].bounds[3]-keys[ch].bounds[1] for ch in row]
        if any(b<=a for a,b in zip(x,x[1:])) or max(y)-min(y)>max(heights)//2:
            raise Blocked("accessible keys are not ordered in a physical QWERTY row")
        spans.append((min(y),max(y)))
    if not (spans[0][1]<spans[1][0] and spans[1][1]<spans[2][0]):
        raise Blocked("keyboard rows do not have distinct ordered vertical positions")
    space=[n for n in buttons if any(s in ("Space","space","Space bar","space bar") for s in n.labels)]
    if len(space)!=1 or space[0].center[1]<=spans[2][1] or not keys["z"].center[0]<=space[0].center[0]<=keys["m"].center[0]:
        raise Blocked("spacebar not uniquely accessible below verified letter grid")
    keys[" "]=space[0]
    # A distinct, ordered rectangle can still contain another key's tap center.
    # A center inside more than one enabled keyboard button is ambiguous;
    # refuse rather than guess which accessibility region receives the tap.
    for selected in keys.values():
        x,y=selected.center
        containing=[n for n in buttons if n.bounds[0]<=x<n.bounds[2] and n.bounds[1]<=y<n.bounds[3]]
        if containing != [selected]:
            raise Blocked("keyboard tap center is not uniquely contained in its accessible button")
    return keys

def keyboard_key(nodes:list[Node],letter:str)->Node:
    keys=keyboard_grid(nodes)
    if letter not in keys:raise Blocked("not a declared synthetic key")
    return keys[letter]

def verify_identity(nodes:list[Node]) -> None:
    labels=[n.text for n in nodes if n.package==FIXTURE]
    if "Stock Gboard calibration v2" not in labels:
        raise Blocked("fixture title not visible")
    combined="\n".join(labels)
    if not re.search(r"Current IME: "+re.escape(IME)+r"/[^\s]+",combined):
        raise Blocked("fixture did not verify stock Gboard")
    if not re.search(r"Gboard version: "+re.escape(VERSION)+r"(?:\s|$)",combined):
        raise Blocked("target Gboard version absent")
    m=re.search(r"Language subtype: ([^\n]+)",combined)
    if not m or "en-in" not in re.split(r"[\s,;]+",m.group(1).lower().replace("_","-")):
        raise Blocked("fixture did not verify English (India)")

def run_adb(*args, timeout=20):
    return subprocess.run(["adb","-s",SERIAL,*args],check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,timeout=timeout).stdout

def require_isolated_emulator():
    p=subprocess.run(["adb","devices"],check=True,capture_output=True,text=True,timeout=15)
    rows=[line.split() for line in p.stdout.splitlines() if line.strip() and not line.startswith("List of devices")]
    if rows!=[[SERIAL,"device"]]:raise Blocked("expected exactly one isolated emulator and no physical devices")
    if run_adb("shell","getprop","ro.kernel.qemu").strip()!="1" or run_adb("shell","getprop","sys.boot_completed").strip()!="1":
        raise Blocked("emulator identity or boot state unverified")
    package=run_adb("shell","dumpsys","package",IME)
    m=re.search(r"(?m)^\s*versionName=(\S+)\s*$",package)
    if not m or m.group(1)!=VERSION:raise Blocked("official image does not have exact target Gboard build")
    # Only use supported, visible user settings; no app data wipe or direct preference mutation.
    if not run_adb("shell","settings","get","secure","default_input_method").strip().startswith(IME+"/"):
        raise Blocked("stock Gboard not selected by normal setup")

def size():
    vals=re.findall(r"(?:Physical|Override) size: (\d+)x(\d+)",run_adb("shell","wm","size"))
    if not vals:raise Blocked("display size unavailable")
    return tuple(map(int,vals[-1]))

def get_nodes():
    w,h=size()
    run_adb("shell","uiautomator","dump","/sdcard/synapse-calibration-ui.xml",timeout=25)
    xml=run_adb("shell","cat","/sdcard/synapse-calibration-ui.xml",timeout=10)
    # Avoid emitting UI tree or screenshots. The emulator contains synthetic
    # data only. No access to other applications.
    return parse(xml,w,h)

def tap(n:Node):
    x,y=n.center
    run_adb("shell","input","tap",str(x),str(y))

def poll(check,timeout=12):
    end=time.monotonic()+timeout
    while time.monotonic()<end:
        ns=get_nodes()
        if check(ns):return ns
        time.sleep(.3)
    raise Blocked("expected fixture state did not settle")

def exact_raw(ns,raw):
    verify_identity(ns)
    return field(ns).text==raw

def recorded(ns,target):
    # Validate exact result through synthetic fixture's own observed control.
    # The app disables the editor after settle. No read of private app state.
    verify_identity(ns)
    labels=[n.text for n in ns if n.package==FIXTURE]
    after=field(ns)
    if after.enabled:return False
    return ("Corrected" in labels and after.text==target+" ") or ("Not corrected — expected "+target in labels and bool(re.fullmatch(r"[A-Za-z]{1,32} ",after.text)))

def run():
    require_isolated_emulator()
    ns=get_nodes();verify_identity(ns)
    repaired=[]
    for i,(raw,target) in enumerate(CONTROLS):
        ns=get_nodes();verify_identity(ns)
        # The current screen must instruct the exact expected synthetic word.
        labels=[n.text for n in ns if n.package==FIXTURE]
        if raw not in labels or f"Type {raw} and immediately press Space. Do not choose a suggestion." not in labels:
            raise Blocked("expected control not presented by fixture")
        # Each contact is a visible stock keyboard button, never adb input text.
        for j,ch in enumerate(raw):
            ns=get_nodes();verify_identity(ns)
            tap(keyboard_key(ns,ch))
            ns=poll(lambda a:exact_raw(a,raw[:j+1]))
        ns=get_nodes();verify_identity(ns)
        if field(ns).text!=raw:raise Blocked("exact raw input not observed")
        tap(keyboard_key(ns," "))
        ns=poll(lambda a:recorded(a,target))
        labels=[n.text for n in ns if n.package==FIXTURE]
        matched="Corrected" in labels and field(ns).text==target+" "
        repaired.append(matched)
        if i<3 and not matched:
            raise Blocked("positive preflight correction failed; no accuracy score")
        # Next appears only after fixture records a stable outcome.
        tap(unique(ns,FIXTURE,"Next","android.widget.Button"))
        time.sleep(.4)
    strict=all(repaired[:6]) and sum(repaired[3:])>=12
    return {"target_version":VERSION,"raw_exact":len(repaired),"preflight":sum(repaired[:3]),"original_three":sum(repaired[3:6]),"strict_controls":sum(repaired[3:]),"strict_pass":strict,"matched_benchmark":False,"device_speed_claim":False}

if __name__=="__main__":
    try:
        result=run()
        print(json.dumps(result))
        if not result["strict_pass"]:sys.exit(2)
    except (Blocked,subprocess.SubprocessError) as e:
        print(json.dumps({"strict_pass":False,"matched_benchmark":False,"reason":str(e)}))
        sys.exit(2)
