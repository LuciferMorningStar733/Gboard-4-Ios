package qa.gboard;
import android.app.*;
import android.content.*;
import android.os.*;
import android.graphics.Bitmap;
import android.view.*;
import android.view.inputmethod.*;
import java.io.*;

public class PopupProbe extends Instrumentation {
 Bundle args;
 @Override public void onCreate(Bundle b){super.onCreate(b);args=b;start();}
 static boolean event(UiAutomation ui,long down,int action,float x,float y){
  MotionEvent e=MotionEvent.obtain(down,SystemClock.uptimeMillis(),action,x,y,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);
  boolean ok=ui.injectInputEvent(e,true);e.recycle();return ok;
 }
 static void tap(UiAutomation ui,float x,float y){
  long d=SystemClock.uptimeMillis();event(ui,d,MotionEvent.ACTION_DOWN,x,y);event(ui,d,MotionEvent.ACTION_UP,x,y);
 }
 @Override public void onStart(){
  Bundle result=new Bundle();
  try{
   Intent intent=new Intent(getTargetContext(),Main.class);intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);intent.putExtra("literal",true);
   Main a=(Main)startActivitySync(intent);UiAutomation ui=getUiAutomation();
   SystemClock.sleep(1000);
   float modeX=Float.parseFloat(args.getString("modeX")),modeY=Float.parseFloat(args.getString("modeY"));
   StringBuilder log=new StringBuilder();
   for(String probe:args.getString("probes").split(";")){
    String[] t=probe.split(",");String label=t[0];int page=Integer.parseInt(t[1]);float x=Float.parseFloat(t[2]),y=Float.parseFloat(t[3]);
    runOnMainSync(()->{
     a.field.setText("");a.field.setSelection(0);a.field.requestFocus();
     InputMethodManager im=(InputMethodManager)a.getSystemService(Context.INPUT_METHOD_SERVICE);
     im.restartInput(a.field);im.showSoftInput(a.field,InputMethodManager.SHOW_IMPLICIT);
    });
    SystemClock.sleep(1000);
    if(page>=1){tap(ui,modeX,modeY);SystemClock.sleep(600);} if(page==2){tap(ui,modeX,Float.parseFloat(args.getString("toggleY")));SystemClock.sleep(600);}
    long d=SystemClock.uptimeMillis();boolean ok=event(ui,d,MotionEvent.ACTION_DOWN,x,y);
    SystemClock.sleep(700);
    Bitmap b=ui.takeScreenshot();
    if(b!=null){try(FileOutputStream f=a.openFileOutput("popup-"+label+".png",Context.MODE_PRIVATE)){b.compress(Bitmap.CompressFormat.PNG,100,f);}b.recycle();}
    event(ui,d,MotionEvent.ACTION_UP,x,y);SystemClock.sleep(350);
    final String[] after={""};runOnMainSync(()->after[0]=a.field.getText().toString());
    log.append(label).append("\t").append(ok).append("\t").append(after[0]).append("\n");
   }
   result.putString("stream",log.toString());finish(Activity.RESULT_OK,result);
  }catch(Throwable t){result.putString("stream",android.util.Log.getStackTraceString(t));finish(Activity.RESULT_CANCELED,result);}
 }
}
