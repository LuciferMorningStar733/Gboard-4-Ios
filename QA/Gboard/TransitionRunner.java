package qa.gboard;
import android.app.*;import android.content.*;import android.os.*;import android.view.*;import android.view.inputmethod.*;import org.json.*;import java.util.*;import java.nio.charset.StandardCharsets;
public class TransitionRunner extends Instrumentation{
 Bundle args;Main a;UiAutomation ui;Map<Character,float[]> keys=new HashMap<>();float keyW,keyH;int[] intervals={60,70,110,180,247};
 @Override public void onCreate(Bundle b){super.onCreate(b);args=b;start();}
 boolean inject(long d,int action,float x,float y,boolean sync){MotionEvent e=MotionEvent.obtain(d,SystemClock.uptimeMillis(),action,x,y,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);boolean ok=ui.injectInputEvent(e,sync);e.recycle();return ok;}
 String value(){final String[] v={""};runOnMainSync(()->v[0]=a.field.getText().toString());return v[0];}
 void reset(){runOnMainSync(()->{a.field.setText("");a.field.setSelection(0);a.field.requestFocus();InputMethodManager m=(InputMethodManager)a.getSystemService(Context.INPUT_METHOD_SERVICE);m.restartInput(a.field);m.showSoftInput(a.field,InputMethodManager.SHOW_IMPLICIT);});SystemClock.sleep(1000);}
 float[] p(char c,JSONArray off)throws JSONException{float[] k=keys.get(c);return new float[]{k[0]+(c==32?keyW*(.383f/.086f):keyW)*(float)off.getDouble(0),k[1]+keyH*(float)off.getDouble(1)};}
 JSONObject measure(JSONObject c,int rotation)throws Exception{
  reset();String word=c.getString("word"),suffix=c.getString("after_tap");JSONArray so=c.getJSONArray("swipeOffsets"),to=c.getJSONArray("tapOffsets");int duration=c.optInt("duration_ms",Math.max(250,Math.min(1800,word.length()*120)));
  ArrayList<float[]> points=new ArrayList<>();float[] old=p(word.charAt(0),so.getJSONArray(0));points.add(old);
  for(int i=1;i<word.length();i++){float[] next=p(word.charAt(i),so.getJSONArray(i));for(float f:new float[]{.15f,.38f,.82f,1f})points.add(new float[]{old[0]+(next[0]-old[0])*f,old[1]+(next[1]-old[1])*f});old=next;}
  boolean all=true;long d=SystemClock.uptimeMillis(),end=d;for(int i=0;i<points.size();i++){long target=d+Math.round(duration*Math.pow((double)i/(points.size()-1),1.31));long now=SystemClock.uptimeMillis();if(target>now)SystemClock.sleep(target-now);float[] q=points.get(i);int act=i==0?MotionEvent.ACTION_DOWN:(i==points.size()-1?MotionEvent.ACTION_UP:MotionEvent.ACTION_MOVE);end=SystemClock.uptimeMillis();all&=inject(d,act,q[0],q[1],i==0||i==points.size()-1);}
  SystemClock.sleep(650);String afterSwipe=value();JSONArray tapTimes=new JSONArray(),trace=new JSONArray();long start=SystemClock.uptimeMillis()+80,planned=start,first=0,last=0;
  for(int i=0;i<suffix.length();i++){long now=SystemClock.uptimeMillis();if(planned>now)SystemClock.sleep(planned-now);float[] q=p(suffix.charAt(i),to.getJSONArray(i));long t=SystemClock.uptimeMillis();if(i==0)first=t;last=t;all&=inject(t,MotionEvent.ACTION_DOWN,q[0],q[1],false);SystemClock.sleep(22);all&=inject(t,MotionEvent.ACTION_UP,q[0],q[1],false);tapTimes.put(t-first);planned+=intervals[(i+rotation)%5];planned=Math.max(planned,t+35);}
  SystemClock.sleep(650);String after=value();return new JSONObject().put("id",c.getString("id")).put("required",c.optBoolean("required",true)).put("word",word).put("after_tap",suffix).put("expected",c.getString("expected")).put("swipe_actual",afterSwipe).put("actual",after).put("target_duration_ms",duration).put("actual_duration_ms",end-d).put("tap_down_ms",tapTimes).put("tap_elapsed_ms",last-first).put("tap_wpm",last>first?(suffix.length()-1)*12000.0/(last-first):0).put("transition_ms",first-end).put("injected_all",all);
 }
 @Override public void onStart(){Bundle result=new Bundle();try{
  Intent intent=new Intent(getTargetContext(),Main.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);a=(Main)startActivitySync(intent);ui=getUiAutomation();SystemClock.sleep(1000);
  String alphabet="qwertyuiopasdfghjklzxcvbnm ";String[] coords=args.getString("keys").split(";");if(coords.length!=27)throw new IllegalArgumentException("Need 27 calibrated keys");for(int i=0;i<27;i++){String[] p=coords[i].split(",");keys.put(alphabet.charAt(i),new float[]{Float.parseFloat(p[0]),Float.parseFloat(p[1])});}
  keyW=Float.parseFloat(args.getString("kw"));keyH=Float.parseFloat(args.getString("kh"));JSONArray cases=new JSONArray(new String(android.util.Base64.decode(args.getString("cases"),android.util.Base64.DEFAULT),StandardCharsets.UTF_8));JSONArray rows=new JSONArray();
  for(int i=0;i<cases.length();i++){rows.put(measure(cases.getJSONObject(i),i));a.write("transition-rows.json",rows.toString(2));}
  result.putString("stream","Actual gesture transition rows: "+rows.length());finish(Activity.RESULT_OK,result);
 }catch(Throwable t){result.putString("stream",android.util.Log.getStackTraceString(t));finish(Activity.RESULT_CANCELED,result);}}
}
