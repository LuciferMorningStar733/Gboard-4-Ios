package qa.gboard;
import android.app.*;
import android.content.*;
import android.os.*;
import android.view.*;
import android.view.inputmethod.*;
import java.util.*;
import java.io.*;
import java.nio.charset.StandardCharsets;

public class GestureRunner extends Instrumentation {
 Bundle args;
 @Override public void onCreate(Bundle b){super.onCreate(b);args=b;start();}
 @Override public void onStart(){
  Bundle result=new Bundle();
  try {
   Intent intent=new Intent(getTargetContext(),Main.class);intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
   Main activity=(Main)startActivitySync(intent);
   UiAutomation automation=getUiAutomation();
   SystemClock.sleep(1000);
   Map<Character,float[]> keys=new HashMap<>();
   String calibrated=args.getString("keys");
   String alphabet="qwertyuiopasdfghjklzxcvbnm";
   String[] coords=calibrated.split(";");
   if(coords.length!=26)throw new IllegalArgumentException("Need 26 validated coordinates");
   for(int i=0;i<26;i++){String[] p=coords[i].split(",");keys.put(alphabet.charAt(i),new float[]{Float.parseFloat(p[0]),Float.parseFloat(p[1])});}
   String[] words=args.getString("words").split(",");
   int targetMode=Integer.parseInt(args.getString("duration","0"));
   StringBuilder out=new StringBuilder("word\tactual\ttarget_duration_ms\tactual_duration_ms\tinjected_all\n");
   for(String word:words){
    int duration=targetMode==0?Math.max(250,Math.min(1800,word.length()*120)):targetMode;
    runOnMainSync(()->{
      activity.field.setText("");activity.field.setSelection(0);activity.field.requestFocus();
      InputMethodManager imm=(InputMethodManager)activity.getSystemService(Context.INPUT_METHOD_SERVICE);
      imm.restartInput(activity.field);imm.showSoftInput(activity.field,InputMethodManager.SHOW_IMPLICIT);
    });
    SystemClock.sleep(1000);
    ArrayList<float[]> p=new ArrayList<>();
    p.add(keys.get(word.charAt(0)));
    for(int i=1;i<word.length();i++){
     float[] a=keys.get(word.charAt(i-1)),b=keys.get(word.charAt(i));
     if(duration==103){
       if(word.length()==2)p.add(new float[]{(a[0]+b[0])/2,(a[1]+b[1])/2});
       p.add(b);
     } else{
       for(float f:new float[]{.15f,.38f,.82f,1f})p.add(new float[]{a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f});
     }
    }
    long down=SystemClock.uptimeMillis(),ending=down;boolean all=true;
    for(int i=0;i<p.size();i++){
     long wanted=down+Math.round(duration*Math.pow((double)i/(p.size()-1),1.31));
     long now=SystemClock.uptimeMillis();if(wanted>now)SystemClock.sleep(wanted-now);
     float[] pos=p.get(i);int action=i==0?MotionEvent.ACTION_DOWN:(i==p.size()-1?MotionEvent.ACTION_UP:MotionEvent.ACTION_MOVE);
     ending=SystemClock.uptimeMillis();
     MotionEvent event=MotionEvent.obtain(down,ending,action,pos[0],pos[1],0);event.setSource(InputDevice.SOURCE_TOUCHSCREEN);
     all&=automation.injectInputEvent(event,i==0||i==p.size()-1);event.recycle();
    }
    SystemClock.sleep(650);
    final String[] actual={""};
    runOnMainSync(()->actual[0]=activity.field.getText().toString());
    out.append(word).append('\t').append(actual[0].replace("\t"," ").replace("\n"," ")).append('\t').append(duration).append('\t').append(ending-down).append('\t').append(all).append('\n');
    activity.write("swipes-"+targetMode+".tsv",out.toString());
   }
   result.putString("stream",out.toString());
   finish(Activity.RESULT_OK,result);
  }catch(Throwable t){
   result.putString("stream",android.util.Log.getStackTraceString(t));finish(Activity.RESULT_CANCELED,result);
  }
 }
}
