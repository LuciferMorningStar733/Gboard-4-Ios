package qa.gboard;
import android.app.*;
import android.content.*;
import android.os.*;
import android.graphics.*;
import android.text.*;
import android.view.*;
import android.view.inputmethod.*;
import android.widget.*;
import java.io.*;
import java.nio.charset.StandardCharsets;

public class Main extends Activity {
 EditText field;
 volatile String latestText="";
 android.os.Handler telemetryHandler=new android.os.Handler(android.os.Looper.getMainLooper());
 org.json.JSONArray telemetry=new org.json.JSONArray();
 Runnable flush=()->{write("field",latestText);write("timed-telemetry.json",telemetry.toString());};
 boolean timed(){return getIntent().getBooleanExtra("timed",false);}
 void write(String name, String value) {
   try(FileOutputStream f=openFileOutput(name,MODE_PRIVATE)){f.write(value.getBytes(StandardCharsets.UTF_8));}catch(Exception e){throw new RuntimeException(e);}
 }
 String prefix(){return getIntent().getStringExtra("prefix")==null?"":getIntent().getStringExtra("prefix");}
 @Override public void onCreate(Bundle b) {
   super.onCreate(b);
   getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE|WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
   field=new EditText(this);
   field.setTextColor(Color.BLACK);field.setBackgroundColor(Color.WHITE);field.setTextSize(23);field.setSingleLine(false);
   String trait=getIntent().getStringExtra("trait");if(trait==null)trait="ordinary";
   int type=InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | (getIntent().getBooleanExtra("literal",false)?InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS:InputType.TYPE_TEXT_FLAG_AUTO_CORRECT);
   if(trait.equals("email"))type=InputType.TYPE_CLASS_TEXT|InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS;
   if(trait.equals("url"))type=InputType.TYPE_CLASS_TEXT|InputType.TYPE_TEXT_VARIATION_URI;
   if(trait.equals("decimal"))type=InputType.TYPE_CLASS_NUMBER|InputType.TYPE_NUMBER_FLAG_DECIMAL;
   if(trait.equals("secure"))type=InputType.TYPE_CLASS_TEXT|InputType.TYPE_TEXT_VARIATION_PASSWORD;
   if(!trait.startsWith("ordinary"))field.setSingleLine(true);
   field.setInputType(type);
   write("field-trait",trait+" "+Integer.toHexString(field.getInputType()));
   field.setImeOptions(EditorInfo.IME_FLAG_NO_EXTRACT_UI|EditorInfo.IME_FLAG_NO_PERSONALIZED_LEARNING);
   setContentView(field);
   field.setText(prefix());field.setSelection(field.length());latestText=field.getText().toString();write("field",latestText);
   field.addTextChangedListener(new TextWatcher(){
     public void beforeTextChanged(CharSequence s,int st,int count,int after){}
     public void onTextChanged(CharSequence s,int st,int before,int count){latestText=s.toString();if(!timed())write("field",latestText);else{try{telemetry.put(new org.json.JSONObject().put("uptime_ms",android.os.SystemClock.uptimeMillis()).put("text",latestText));}catch(Exception ignored){}telemetryHandler.removeCallbacks(flush);telemetryHandler.postDelayed(flush,300);}}
     public void afterTextChanged(Editable e){}
   });
   field.getViewTreeObserver().addOnGlobalLayoutListener(()->{
     WindowInsets w=field.getRootWindowInsets();if(w==null)return;
     android.util.DisplayMetrics m=new android.util.DisplayMetrics();getWindowManager().getDefaultDisplay().getRealMetrics(m);
     write("geometry",m.widthPixels+" "+m.heightPixels+" "+w.getInsets(WindowInsets.Type.ime()).bottom+" "+w.getInsets(WindowInsets.Type.navigationBars()).bottom);
   });
   field.requestFocus();field.postDelayed(()->((InputMethodManager)getSystemService(INPUT_METHOD_SERVICE)).showSoftInput(field,InputMethodManager.SHOW_IMPLICIT),300);
 }
}
