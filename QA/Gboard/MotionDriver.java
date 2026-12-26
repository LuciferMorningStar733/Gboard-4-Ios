package qa.gboard;
import android.os.*;
import android.view.*;
import android.util.Base64;
import org.json.*;
import java.lang.reflect.*;
import java.nio.charset.StandardCharsets;

// Device-local standalone shell process, not a keyboard or text injection.
// Calls Android's InputManager for actual MotionEvent touchscreen down/up events.
// No root, no hidden-API-policy setting changes, no credentials.
public class MotionDriver {
 static void waitUntil(long t){
  long now=SystemClock.uptimeMillis(),left=t-now;
  if(left>3)SystemClock.sleep(left-2);
  while(SystemClock.uptimeMillis()<t)Thread.yield();
 }
 public static void main(String[] argv)throws Exception{
  if(Looper.myLooper()==null)Looper.prepareMainLooper();
  Class<?> cls=Class.forName("android.hardware.input.InputManagerGlobal");
  Object manager=cls.getMethod("getInstance").invoke(null);
  Method inject=cls.getMethod("injectInputEvent",InputEvent.class,int.class);
  JSONArray plan=new JSONArray(new String(Base64.decode(argv[0],Base64.DEFAULT),StandardCharsets.UTF_8));
  JSONArray downs=new JSONArray(),ups=new JSONArray();boolean all=true;long base=SystemClock.uptimeMillis()+150,cumulative=0,last=0;
  for(int i=0;i<plan.length();i++){
   JSONObject p=plan.getJSONObject(i);float x=(float)p.getDouble("x"),y=(float)p.getDouble("y");
   long target=Math.max(base+cumulative,last+35);
   waitUntil(target);long t=SystemClock.uptimeMillis();downs.put(t);
   MotionEvent down=MotionEvent.obtain(t,t,MotionEvent.ACTION_DOWN,x,y,0);down.setSource(InputDevice.SOURCE_TOUCHSCREEN);
   all &= (Boolean)inject.invoke(manager,down,0);down.recycle();
   waitUntil(t+22);long u=SystemClock.uptimeMillis();
   MotionEvent up=MotionEvent.obtain(t,u,MotionEvent.ACTION_UP,x,y,0);up.setSource(InputDevice.SOURCE_TOUCHSCREEN);all &= (Boolean)inject.invoke(manager,up,0);up.recycle();ups.put(u);
   cumulative+=p.getInt("interval");last=t;
  }
  System.out.println(new JSONObject().put("all_events_injected",all).put("down_uptime_ms",downs).put("up_uptime_ms",ups));
 }
}
