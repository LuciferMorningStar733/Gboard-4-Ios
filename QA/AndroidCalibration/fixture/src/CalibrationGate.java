package qa.synapse.calibration;

/** Synthetic-control observation state, deliberately independent of Android. */
final class CalibrationGate {
 enum State { TYPING, RAW, REPLACEMENT, BOUNDARY, INVALID, FINISHED }
 private final String raw,target,identity;
 private State state=State.TYPING;
 private String text="",replacement="";
 private int revision=0;
 CalibrationGate(String raw,String target,String identity){
  if(raw==null||target==null||!raw.matches("[a-z]{1,32}")||!target.matches("[a-z]{1,32}")||raw.equals(target))
   throw new IllegalArgumentException("synthetic word");
  this.raw=raw;this.target=target;this.identity=identity;
 }
 int revision(){return revision;}
 State state(){return state;}
 void invalidate(){if(state!=State.FINISHED){state=State.INVALID;revision++;}}
 boolean observe(String next,String nowIdentity){
  if(state==State.INVALID||state==State.FINISHED)return false;
  if(!identity.equals(nowIdentity)||next==null){invalidate();return false;}
  ++revision;text=next;
  switch(state){
   case TYPING:
    if(next.equals(raw))state=State.RAW;
    else if(!raw.startsWith(next))invalidate();
    break;
   case RAW:
    if(next.equals(raw))break;
    if(raw.startsWith(next)){state=State.TYPING;break;}
    if(singleWordWithSpace(next)){state=State.BOUNDARY;break;}
    if(next.matches("[a-zA-Z]{1,32}")){replacement=next;state=State.REPLACEMENT;break;}
    invalidate();break;
   case REPLACEMENT:
    if(next.equals(replacement))break;
    if(next.equals(replacement+" ")){state=State.BOUNDARY;break;}
    // The raw text can be restored by editing; must observe it again.
    if(next.equals(raw)){state=State.RAW;break;}
    invalidate();break;
   case BOUNDARY:
    // Some IMEs commit the Space before replacing composing text. Only
    // single-word boundary frames are acceptable; settle restarts every time.
    if(!singleWordWithSpace(next))invalidate();
    break;
   default: return false;
  }
  return state==State.BOUNDARY;
 }
 boolean stable(int ticket,String current,String nowIdentity){
  return state==State.BOUNDARY&&ticket==revision&&text.equals(current)&&identity.equals(nowIdentity);
 }
 boolean finish(int ticket,String current,String nowIdentity){
  if(!stable(ticket,current,nowIdentity))return false;
  state=State.FINISHED;return true;
 }
 boolean matched(){return state==State.FINISHED&&text.equals(target+" ");}
 String safeActual(){return text.equals(raw+" ")||text.equals(target+" ")?text:"[other synthetic response]";}
 private static boolean singleWordWithSpace(String s){return s.matches("[A-Za-z]{1,32} ");}
 static boolean india(String subtype){
  if(subtype==null)return false;
  for(String s:subtype.toLowerCase(java.util.Locale.ROOT).split("[\\s,;]+"))
   if(s.replace('_','-').equals("en-in"))return true;
  return false;
 }
 static boolean strict(boolean[] exact,boolean[] matches,boolean[] stock,boolean[] india,boolean sameVersion){
  if(exact.length!=18||matches.length!=18||stock.length!=18||india.length!=18||!sameVersion)return false;
  int repairs=0;
  for(int i=0;i<18;i++){
   if(!exact[i]||!stock[i]||!india[i])return false;
   if(i<6&&!matches[i])return false; // 3 positive warm-ups + original 3 hard controls
   if(i>=3&&matches[i])repairs++;
  }
  return repairs>=12;
 }
}
