package qa.gboard;
import android.app.*;
import android.content.*;
import android.os.*;
import android.graphics.Bitmap;
import android.text.InputType;
import android.util.Base64;
import android.view.*;
import android.view.inputmethod.*;
import org.json.*;
import java.util.*;
import java.io.*;
import java.nio.charset.StandardCharsets;

public class TimedTapRunner extends Instrumentation{
 Bundle args;Main activity;UiAutomation ui;float w,h,top,span;boolean literal,all=true;int page=0,extra=0;boolean upper=false;
 int[] intervals={60,70,110,180,247};
 int[][] templates=new int[4][];
 Map<Integer,K> map=new HashMap<>();Set<Integer> failedPopup=new HashSet<>();
 static class K{int mode;float x,y,kw,kh;Float popupX,popupY;
 K(int m,float x,float y,float kw,float kh){mode=m;this.x=x;this.y=y;this.kw=kw;this.kh=kh;}}
 @Override public void onCreate(Bundle b){super.onCreate(b);args=b;start();}
 K key(int mode,float xn,float yn){return new K(mode,w*xn,top+span*yn,w*.086f,span*.152f);}
 void row(String s,int mode,float x,float step,float y){for(int i=0;i<s.length();i++)map.put((int)s.charAt(i),key(mode,x+i*step,y));}
 void popup(int c,K k,float rx,float ry){K v=new K(k.mode,k.x,k.y,k.kw,k.kh);v.popupX=w*rx;v.popupY=top+span*ry;map.put(c,v);}
 void buildMap(){
  row("qwertyuiop",0,.054f,.0991f,.2454f);row("asdfghjkl",0,.103f,.0991f,.4364f);row("zxcvbnm",0,.202f,.0991f,.6279f);
  K space=key(0,.55f,.8195f);space.kw=w*.383f;map.put((int)' ',space);
  map.put((int)',',key(0,.202f,.8195f));map.put((int)'.',key(0,.797f,.8195f));
  row("1234567890",1,.054f,.0991f,.2454f);row("@#$_&-+()/",1,.054f,.0991f,.4364f);row("*\"':;!?",1,.202f,.0991f,.6279f);
  row("~`|•√π÷×§∆",2,.054f,.0991f,.2454f);row("£¢€¥^°={}\\",2,.054f,.0991f,.4364f);row("%©®™✓[]",2,.202f,.0991f,.6279f);
  map.put((int)'<',key(2,.202f,.8195f));map.put((int)'>',key(2,.797f,.8195f));
  popup(0x20b9,map.get((int)'$'),155f/1080f,(1115f-1048f)/809f);
  popup(0x2018,map.get((int)39),316f/1080f,(1370f-1048f)/809f);popup(0x2019,map.get((int)39),432f/1080f,(1370f-1048f)/809f);
  popup(0x201c,map.get((int)34),209f/1080f,(1370f-1048f)/809f);popup(0x201d,map.get((int)34),325f/1080f,(1370f-1048f)/809f);
  popup(0x2014,map.get((int)'-'),476f/1080f,(1234f-1048f)/809f);popup(0x2013,map.get((int)'-'),708f/1080f,(1234f-1048f)/809f);
  popup(0xe9,map.get((int)'e'),388f/1080f,(1080f-1048f)/809f);popup(0xef,map.get((int)'i'),807f/1080f,(961f-1048f)/809f);popup(0xf1,map.get((int)'n'),753f/1080f,(1385f-1048f)/809f);
  popup(0xb1,map.get((int)'+'),700f/1080f,(1233f-1048f)/809f);
  popup(0x2026,key(1,.797f,.8195f),860f/1080f,(1542f-1048f)/809f);
  map.put(0x1f642,key(0,.30f,.8195f));
 }
 boolean event(long d,int action,float x,float y,boolean sync){MotionEvent e=MotionEvent.obtain(d,SystemClock.uptimeMillis(),action,x,y,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);boolean b=ui.injectInputEvent(e,sync);e.recycle();all &= b;return b;}
 long tap(float x,float y,boolean sync){long d=SystemClock.uptimeMillis();event(d,MotionEvent.ACTION_DOWN,x,y,false);SystemClock.sleep(22);event(d,MotionEvent.ACTION_UP,x,y,sync);return d;}
 void modeTap(float xn,float yn){tap(w*xn,top+span*yn,true);extra++;SystemClock.sleep(110);}
 int[] glyph(){Bitmap b=ui.takeScreenshot();if(b==null)throw new RuntimeException("No keyboard template screenshot");int[] p=new int[20*24];int k=0;for(int iy=0;iy<24;iy++)for(int ix=0;ix<20;ix++){int x=Math.round(w*(.026f+ix*.0028f)),y=Math.round(top+span*(.19f+iy*.0048f));int c=b.getPixel(x,y);p[k++]=((c>>16)&255)*3+((c>>8)&255)*5+(c&255)*2;}b.recycle();return p;}
 int detect(){int[] a=glyph();long best=Long.MAX_VALUE;int ix=-1;for(int t=0;t<templates.length;t++){if(templates[t]==null)continue;long d=0;for(int i=0;i<a.length;i++)d+=Math.abs(a[i]-templates[t][i]);if(d<best){best=d;ix=t;}}if(ix<0)throw new RuntimeException("Page detection unavailable");upper=ix==3;page=ix==3?0:ix;return page;}
 void need(int want){
  if(page==want)return;
  for(int retry=0;retry<3;retry++){
   int actual=detect();if(actual==want)return;
   if(actual==0||want==0){modeTap(.078f,.8195f);}
   else {modeTap(.078f,.6279f);}
   SystemClock.sleep(200);detect();
  }
  if(page!=want)throw new RuntimeException("Mode transition expected "+want+" actual "+page);
 }
 String field(){return activity.latestText;}
 void reset(){
  for(int attempt=0;attempt<3;attempt++){
   runOnMainSync(()->{
    activity.field.setText("");activity.field.setSelection(0);activity.field.requestFocus();
    InputMethodManager im=(InputMethodManager)activity.getSystemService(Context.INPUT_METHOD_SERVICE);
    im.restartInput(activity.field);im.showSoftInput(activity.field,InputMethodManager.SHOW_IMPLICIT);
   });
   SystemClock.sleep(1000);
   try{detect();need(0);return;}catch(RuntimeException ex){if(attempt==2)throw ex;}
  }
 }
 void templates(){
  templates[0]=glyph();modeTap(.078f,.6279f);templates[3]=glyph();modeTap(.078f,.6279f);
  modeTap(.078f,.8195f);templates[1]=glyph();modeTap(.078f,.6279f);templates[2]=glyph();modeTap(.078f,.8195f);page=0;upper=false;
 }
 K find(int cp){return map.get(Character.isUpperCase(cp)?Character.toLowerCase(cp):cp);}
 long printable(int cp,double dx,double dy,long planned){
  K k=find(cp);if(k==null)throw new RuntimeException("Unsupported char "+new String(Character.toChars(cp)));
  if(cp==0x1f642){
   need(0);modeTap(.30f,.8195f);SystemClock.sleep(250);
   tap(w*.535f,h*.405f,true);extra++;SystemClock.sleep(250);
   long now=SystemClock.uptimeMillis();if(planned>now)SystemClock.sleep(planned-now);
   long d=tap(w*.562f,h*.645f,true);SystemClock.sleep(300);
   tap(w*.078f,h*.90f,true);extra++;SystemClock.sleep(300);detect();
   return d;
  }
  need(k.mode);
  boolean capital=Character.isUpperCase(cp);
  if(k.mode==0&&capital&&!upper){modeTap(.078f,.6279f);upper=true;}
  else if(k.mode==0&&!capital&&upper){modeTap(.078f,.6279f);upper=false;}
  long now=SystemClock.uptimeMillis();if(planned>now)SystemClock.sleep(planned-now);
  float x=k.x+(float)dx*k.kw,y=k.y+(float)dy*k.kh;
  long down;
  if(k.popupX!=null){down=SystemClock.uptimeMillis();event(down,MotionEvent.ACTION_DOWN,x,y,false);SystemClock.sleep(700);event(down,MotionEvent.ACTION_MOVE,k.popupX,k.popupY,true);SystemClock.sleep(70);event(down,MotionEvent.ACTION_UP,k.popupX,k.popupY,true);SystemClock.sleep(160);detect();}
  else{
   down=tap(x,y,false);if(capital)upper=false;
   if(k.mode!=0){SystemClock.sleep(100);detect();}
  }
  return down;
 }
 JSONObject runCase(JSONObject c,int rotation,boolean pace)throws Exception{
  String raw=c.getString("raw"),expected=c.getString("expected");
  int[] cps=raw.codePoints().toArray();JSONArray offsets=c.getJSONArray("offsets");
  JSONObject r=new JSONObject().put("id",c.getString("id")).put("raw",raw).put("expected",expected).put("required",c.optBoolean("required",true));
  for(int cp:cps)if(find(cp)==null||failedPopup.contains(cp))return r.put("status","unsupported").put("unsupported_char",new String(Character.toChars(cp)));
  extra=0;all=true;JSONArray downs=new JSONArray(),boundaries=new JSONArray();long first=0,last=0,planned=0,cumulative=0;
  try{
   reset();extra=0;all=true;planned=SystemClock.uptimeMillis()+80;
   for(int i=0;i<cps.length;i++){
    int cp=cps[i];if(cp==32&&i>0){String pre=field();boundaries.put(new JSONObject().put("char_index",i).put("raw_prefix",new String(cps,0,i)).put("actual_before_space",pre));}
    JSONArray off=offsets.getJSONArray(i);
    long down=printable(cp,off.getDouble(0),off.getDouble(1),planned);
    if(i==0)first=down;last=down;downs.put(down-first);
    cumulative+=(pace?intervals[(i+rotation)%intervals.length]:180);
    planned=Math.max(first+cumulative,down+35);
   }
   SystemClock.sleep(800);String actual=field();
   r.put("status","tested").put("actual",actual).put("exact",actual.equals(expected)).put("all_events_injected",all).put("extra_mode_shift_taps",extra).put("down_ms",downs).put("boundaries",boundaries).put("elapsed_ms",last-first).put("printable_chars",cps.length).put("achieved_wpm",cps.length>1&&last>first?(cps.length-1)*12000.0/(last-first):0);
  }catch(Throwable t){r.put("status","harness-invalid").put("error",android.util.Log.getStackTraceString(t)).put("actual",field()).put("down_ms",downs).put("boundaries",boundaries).put("extra_mode_shift_taps",extra);}
  return r;
 }
 JSONObject warm(String id,String txt)throws Exception{JSONArray o=new JSONArray();for(int v:txt.codePoints().toArray())o.put(new JSONArray().put(0).put(0));return new JSONObject().put("id",id).put("raw",txt).put("expected",txt).put("offsets",o);}
 @Override public void onStart(){
  Bundle res=new Bundle();
  try{
   literal=args.getBoolean("literal",false)||"true".equals(args.getString("literal"));w=Float.parseFloat(args.getString("w"));h=Float.parseFloat(args.getString("h"));top=Float.parseFloat(args.getString("top"));span=Float.parseFloat(args.getString("span"));
   Intent intent=new Intent(getTargetContext(),Main.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK).putExtra("literal",literal).putExtra("timed",true);
   activity=(Main)startActivitySync(intent);ui=getUiAutomation();SystemClock.sleep(1200);buildMap();templates();
   JSONObject control=runCase(warm("warm","qwertyuiopasdfghjklzxcvbnm"),0,false);
   activity.write("timed-warm.json",control.toString(2));
   if(!control.optBoolean("exact"))throw new RuntimeException("Real touch alphabet calibration failed: "+control);
   JSONArray cases=new JSONArray(new String(Base64.decode(args.getString("cases"),Base64.DEFAULT),StandardCharsets.UTF_8));int offset=Integer.parseInt(args.getString("rotation","0"));
   Set<Integer> needed=new HashSet<>();for(int i=0;i<cases.length();i++)for(int cp:cases.getJSONObject(i).getString("raw").codePoints().toArray())if(find(cp)!=null&&(find(cp).popupX!=null||cp==0x1f642))needed.add(cp);
   JSONArray popupTests=new JSONArray();for(int cp:needed){String ch=new String(Character.toChars(cp));JSONObject v=runCase(warm("popup-"+cp,ch),0,false);popupTests.put(v);if(!v.optBoolean("exact"))failedPopup.add(cp);}activity.write("timed-popup-validation.json",popupTests.toString(2));
   JSONArray results=new JSONArray();for(int i=0;i<cases.length();i++){JSONObject row=runCase(cases.getJSONObject(i),offset+i,true);results.put(row);activity.write("timed-result.json",results.toString(2));}
   res.putString("stream","Timed rows complete "+results.length());finish(Activity.RESULT_OK,res);
  }catch(Throwable t){res.putString("stream",android.util.Log.getStackTraceString(t));finish(Activity.RESULT_CANCELED,res);}
 }
}
