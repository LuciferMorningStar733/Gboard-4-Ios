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
 void write(String name, String value) {
   try(FileOutputStream f=openFileOutput(name,MODE_PRIVATE)){f.write(value.getBytes(StandardCharsets.UTF_8));}catch(Exception e){throw new RuntimeException(e);}
 }
 String prefix(){return getIntent().getStringExtra("prefix")==null?"":getIntent().getStringExtra("prefix");}
 @Override public void onCreate(Bundle b) {
   super.onCreate(b);
   getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE|WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
   field=new EditText(this);
   field.setTextColor(Color.BLACK);field.setBackgroundColor(Color.WHITE);field.setTextSize(23);field.setSingleLine(false);
   field.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE |
    (getIntent().getBooleanExtra("literal",false)?InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS:InputType.TYPE_TEXT_FLAG_AUTO_CORRECT));
   field.setImeOptions(EditorInfo.IME_FLAG_NO_EXTRACT_UI|EditorInfo.IME_FLAG_NO_PERSONALIZED_LEARNING);
   setContentView(field);
   field.setText(prefix());field.setSelection(field.length());write("field",field.getText().toString());
   field.addTextChangedListener(new TextWatcher(){
     public void beforeTextChanged(CharSequence s,int st,int count,int after){}
     public void onTextChanged(CharSequence s,int st,int before,int count){write("field",s.toString());}
     public void afterTextChanged(Editable e){}
   });
   field.getViewTreeObserver().addOnGlobalLayoutListener(()->{
     WindowInsets w=field.getRootWindowInsets();if(w==null)return;
     android.util.DisplayMetrics m=new android.util.DisplayMetrics();getWindowManager().getDefaultDisplay().getRealMetrics(m);
     write("geometry",m.widthPixels+" "+m.heightPixels+" "+w.getInsets(WindowInsets.Type.ime()).bottom+" "+w.getInsets(WindowInsets.Type.navigationBars()).bottom);
     InputMethodSubtype subtype=((InputMethodManager)getSystemService(INPUT_METHOD_SERVICE)).getCurrentInputMethodSubtype();
     write("locale",subtype==null?"null":subtype.getLocale()+" "+subtype.getLanguageTag()+" "+subtype.getExtraValue());
   });
   field.requestFocus();field.postDelayed(()->((InputMethodManager)getSystemService(INPUT_METHOD_SERVICE)).showSoftInput(field,InputMethodManager.SHOW_IMPLICIT),300);
 }
}
