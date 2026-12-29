package qa.synapse.calibration;

import android.app.Activity;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.pm.PackageInfo;
import android.graphics.Color;
import android.provider.Settings;
import android.text.Editable;
import android.text.InputType;
import android.text.TextWatcher;
import android.view.View;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.InputMethodManager;
import android.view.inputmethod.InputMethodSubtype;
import android.widget.*;
import org.json.JSONArray;
import org.json.JSONObject;

/** Local manual calibration only; no permissions, internet, ordinary input
 * capture, background work, external accounts or remote QA access. */
public final class MainActivity extends Activity {
 private static final String PKG="com.google.android.inputmethod.latin";
 private static final String[][] CONTROLS={
  {"becuase","because"},{"becuase","because"},{"becuase","because"},
  {"mesage","message"},{"setings","settings"},{"corection","correction"},
  {"teh","the"},{"recieve","receive"},{"wierd","weird"},{"definately","definitely"},
  {"tommorow","tomorrow"},{"becuase","because"},{"seperate","separate"},
  {"adress","address"},{"beleive","believe"},{"occured","occurred"},{"acheive","achieve"},{"freind","friend"}
 };
 private final Handler handler=new Handler(Looper.getMainLooper());
 private JSONArray results=new JSONArray();
 private TextView identity,prompt,status,progress,summary;
 private EditText field;private Button retry,next,copy,restart;
 private int index=0,generation=0;private boolean active=false,internal=false,recorded=false;
 private String locale="",ime="",version="",startKey="",firstVersion="";
 private CalibrationGate gate;
 @Override public void onCreate(Bundle state){super.onCreate(state);build();showControl();}
 @Override public void onResume(){super.onResume();if(identity!=null){readIdentity();if(active&&!key().equals(startKey))reject("Keyboard identity changed. Retry." );}}
 @Override public void onPause(){if(active&&!recorded)reject("Control interrupted. Retry.");super.onPause();}
 private int dp(float n){return Math.round(n*getResources().getDisplayMetrics().density);}
 private TextView text(String value,int sp){TextView x=new TextView(this);x.setText(value);x.setTextSize(sp);x.setTextColor(Color.rgb(35,45,58));x.setPadding(0,dp(5),0,dp(5));return x;}
 private Button btn(String value){Button b=new Button(this);b.setText(value);b.setAllCaps(false);return b;}
 private void build(){
  ScrollView sc=new ScrollView(this);sc.setFillViewport(true);
  LinearLayout box=new LinearLayout(this);box.setOrientation(LinearLayout.VERTICAL);box.setPadding(dp(18),dp(12),dp(18),dp(12));box.setBackgroundColor(Color.rgb(244,246,250));sc.addView(box);
  TextView title=text("Stock Gboard calibration v2",22);title.setTypeface(null,1);box.addView(title);
  box.addView(text("Synthetic controls only. Open stock Gboard, enable English (India) and auto-correction. Allow its language setup to finish through the normal Gboard UI; do not clear Gboard data afterwards. Type each exact displayed misspelling and press Space without tapping suggestions. First 3 controls check correction readiness; never enter personal text.",14));
  identity=text("",13);box.addView(identity);progress=text("",14);box.addView(progress);
  prompt=text("",25);prompt.setTypeface(null,1);box.addView(prompt);
  field=new EditText(this);field.setSingleLine(false);field.setMaxLines(2);field.setTextSize(22);field.setHint("Type the shown control");
  field.setInputType(InputType.TYPE_CLASS_TEXT|InputType.TYPE_TEXT_FLAG_AUTO_CORRECT);
  field.setImeOptions(EditorInfo.IME_ACTION_NONE);
  field.setImportantForAutofill(View.IMPORTANT_FOR_AUTOFILL_NO);
  box.addView(field,new LinearLayout.LayoutParams(-1,dp(70)));
  status=text("",15);box.addView(status);
  LinearLayout actions=new LinearLayout(this);actions.setOrientation(LinearLayout.HORIZONTAL);
  retry=btn("Retry");next=btn("Next");actions.addView(retry,new LinearLayout.LayoutParams(0,-2,1));actions.addView(next,new LinearLayout.LayoutParams(0,-2,1));box.addView(actions);
  summary=text("",14);box.addView(summary);restart=btn("Restart all after Gboard setup");box.addView(restart);
  copy=btn("Copy diagnostic result");copy.setEnabled(false);box.addView(copy);
  retry.setOnClickListener(v->showControl());
  next.setOnClickListener(v->{if(recorded&&index<CONTROLS.length){index++;showControl();}});
  restart.setOnClickListener(v->{active=false;generation++;results=new JSONArray();index=0;firstVersion="";showControl();});
  copy.setOnClickListener(v->{try{
   JSONObject j=new JSONObject();j.put("kind","manual synthetic Gboard calibration v2 only");j.put("device",android.os.Build.MODEL);j.put("os",android.os.Build.VERSION.RELEASE);j.put("results",results);
   j.put("complete",results.length()==CONTROLS.length);j.put("preflight_pass",preflight());j.put("strict_pass",calibrated());
   j.put("not_matched_benchmark",true);j.put("downloaded_lm_version_unverified",true);j.put("manual_no_suggestion_tap_self_report",true);
   ((ClipboardManager)getSystemService(Context.CLIPBOARD_SERVICE)).setPrimaryClip(ClipData.newPlainText("Gboard controls",j.toString()));Toast.makeText(this,"Synthetic result copied",Toast.LENGTH_SHORT).show();
  }catch(Exception e){Toast.makeText(this,"Could not copy",Toast.LENGTH_SHORT).show();}});
  field.addTextChangedListener(new TextWatcher(){
   public void beforeTextChanged(CharSequence s,int start,int count,int after){}
   public void onTextChanged(CharSequence s,int start,int before,int count){
    if(internal||!active||recorded||gate==null)return;
    readIdentity();
    boolean b=gate.observe(s.toString(),key());
    if(gate.state()==CalibrationGate.State.INVALID){reject("Exact synthetic input or stable keyboard identity not observed. Retry.");return;}
    if(b){
     final int ticket=generation,rev=gate.revision();
     handler.postDelayed(()->{
      if(ticket!=generation||!active||recorded||gate==null)return;
      readIdentity();
      if(!key().equals(startKey)){reject("Keyboard identity changed. Retry.");return;}
      if(gate.stable(rev,field.getText().toString(),key()))finishControl(rev);
     },350);
    }
   }
   public void afterTextChanged(Editable e){}
  });
  setContentView(sc);
 }
 private void readIdentity(){
  InputMethodManager m=(InputMethodManager)getSystemService(INPUT_METHOD_SERVICE);
  InputMethodSubtype st=m==null?null:m.getCurrentInputMethodSubtype();
  locale=st==null?"unknown":st.getLanguageTag()+" "+st.getLocale();
  ime=Settings.Secure.getString(getContentResolver(),Settings.Secure.DEFAULT_INPUT_METHOD);
  if(ime==null)ime="unknown";version="unknown";
  try{PackageInfo pi=getPackageManager().getPackageInfo(PKG,0);version=pi.versionName==null?"unknown":pi.versionName;}catch(Exception ignored){}
  identity.setText("Current IME: "+ime+"\nGboard version: "+version+"\nLanguage subtype: "+locale+"\nDownloaded language-model version not verified by this fixture.");
 }
 private boolean stock(){return ime.startsWith(PKG+"/")&&!version.equals("unknown");}
 private boolean india(){return CalibrationGate.india(locale);}
 private String key(){return ime+"|"+locale+"|"+version;}
 private void reject(String why){generation++;active=false;if(gate!=null)gate.invalidate();status.setText(why);next.setEnabled(false);retry.setEnabled(true);}
 private void showControl(){
  generation++;active=false;recorded=false;gate=null;readIdentity();
  copy.setEnabled(results.length()>0);summary.setText(summaryText());next.setEnabled(false);
  if(index==3&&!preflight()){
   progress.setText("Readiness preflight failed");prompt.setText("Correct Gboard setup, then restart");
   status.setText("No accuracy comparison is valid. All 3 becuase probes must auto-correct. Do not clear Gboard data after normal language setup.");
   field.setEnabled(false);retry.setEnabled(false);return;
  }
  if(index>=CONTROLS.length){
   progress.setText("Completed "+results.length()+"/18");
   prompt.setText("Calibration finished");status.setText(calibrated()?"Strict positive-control gate PASSED (manual diagnostic)":"Strict positive-control gate NOT PASSED");
   field.setEnabled(false);retry.setEnabled(false);((InputMethodManager)getSystemService(INPUT_METHOD_SERVICE)).hideSoftInputFromWindow(field.getWindowToken(),0);return;
  }
  progress.setText(index<3?"Readiness preflight "+(index+1)+"/3":"Strict control "+(index-2)+"/15");
  prompt.setText(CONTROLS[index][0]);internal=true;field.setEnabled(true);field.setText("");internal=false;
  retry.setEnabled(true);
  if(!stock()||!india()){
   status.setText("Stock Gboard and English (India) not verified. Choose the correct keyboard and language, then Retry.");
   field.setEnabled(false);return;
  }
  if(!firstVersion.isEmpty()&&!firstVersion.equals(version)){status.setText("Gboard version changed during this run. Restart all.");field.setEnabled(false);return;}
  startKey=key();gate=new CalibrationGate(CONTROLS[index][0],CONTROLS[index][1],startKey);
  status.setText("Type "+CONTROLS[index][0]+" and immediately press Space. Do not choose a suggestion.");
  active=true;field.requestFocus();final int ticket=generation;
  handler.postDelayed(()->{if(active&&ticket==generation)((InputMethodManager)getSystemService(INPUT_METHOD_SERVICE)).showSoftInput(field,InputMethodManager.SHOW_IMPLICIT);},350);
 }
 private void finishControl(int rev){
  if(!stock()||!india()||!gate.finish(rev,field.getText().toString(),key())){reject("Unstable field or keyboard identity; retry.");return;}
  if(firstVersion.isEmpty())firstVersion=version;
  boolean match=gate.matched();
  try{
   JSONObject j=new JSONObject();j.put("phase",index<3?"preflight":"strict");j.put("raw",CONTROLS[index][0]);j.put("target",CONTROLS[index][1]);
   j.put("actual",gate.safeActual());j.put("raw_exact",true);j.put("match",match);j.put("gboard",stock());j.put("en_in",india());j.put("locale",locale);j.put("version",version);results.put(j);
  }catch(Exception e){reject("Could not record the synthetic result; retry.");return;}
  recorded=true;active=false;status.setText(match?"Corrected":"Not corrected — expected "+CONTROLS[index][1]);summary.setText(summaryText());next.setEnabled(true);retry.setEnabled(false);copy.setEnabled(true);field.setEnabled(false);
 }
 private boolean preflight(){
  if(results.length()<3)return false;
  for(int i=0;i<3;i++){JSONObject o=results.optJSONObject(i);if(o==null||!o.optBoolean("raw_exact")||!o.optBoolean("gboard")||!o.optBoolean("en_in")||!o.optBoolean("match"))return false;}
  return true;
 }
 private String summaryText(){
  int p=0,c=0;for(int i=0;i<results.length();i++){JSONObject o=results.optJSONObject(i);if(o!=null&&o.optBoolean("match")){if(i<3)p++;else c++;}}
  return "Readiness: "+p+"/"+Math.min(results.length(),3)+"\nStrict repairs: "+c+"/"+Math.max(0,results.length()-3)+"\nCalibration only — not a matched benchmark or speed score.";
 }
 private boolean calibrated(){
  if(results.length()!=18)return false;
  boolean[] exact=new boolean[18],match=new boolean[18],g=new boolean[18],en=new boolean[18];boolean same=true;
  for(int i=0;i<18;i++){JSONObject o=results.optJSONObject(i);if(o==null)return false;exact[i]=o.optBoolean("raw_exact");match[i]=o.optBoolean("match");g[i]=o.optBoolean("gboard");en[i]=o.optBoolean("en_in");same&=firstVersion.equals(o.optString("version"));}
  return CalibrationGate.strict(exact,match,g,en,same);
 }
}
