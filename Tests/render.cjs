const {createCanvas,loadImage}=require('@napi-rs/canvas'),fs=require('fs');
const planes=require('../docs/planes.json');
const dst=createCanvas(1824,2700),g=dst.getContext('2d')
g.fillStyle='#101621';g.fillRect(0,0,1824,2700)
function line(t,y,size=29,c='#c6d4eb'){g.fillStyle=c;g.font=size+'px DejaVu Sans';g.fillText(t,40,y)}
line('GLASSBOARD     /     PHOTO ALIGNMENT     /     428 × 280 PT',52,33,'#62ebcc')
line('Rectified photo with layout outlines and sampled centres                              Layout drawing in Search mode',108,27)
let y=132
const document={createElement:()=>createCanvas(960,1280),querySelector:()=>({append:(title,c)=>{line(title.textContent,y+44);g.drawImage(c,40,y+67);y+=c.height+80}})}
function board(name,d,im,compact=false,typing=false){
 const h=compact?248:280, W=428,H=h;
 let c=document.createElement('canvas'); c.width=1744;c.height=h*2;
 let ctx=c.getContext('2d');ctx.scale(2,2);
 function label(t,x,y,f=19,color='#f6f8ff'){ctx.fillStyle=color;ctx.font=f+'px DejaVu Sans';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(t,x,y)}
 function cap(k){ctx.beginPath();ctx.roundRect(k.x*W,k.y*H,k.w*W,k.h*H,['action','pill_modifier'].includes(k.kind)?22:6)}
 if(!compact){
 let raw=document.createElement('canvas');raw.width=960;raw.height=1280;let p=raw.getContext('2d');p.drawImage(im,0,0);let src=p.getImageData(0,0,960,1280).data;
 let dest=ctx.createImageData(856,h*2),m=d.matrix;
 for(let i=0;i<856*h*2;i++){
 let u=(i%856)/856,v=Math.floor(i/856)/(2*h),z=m[6]*u+m[7]*v+m[8],x=Math.round((m[0]*u+m[1]*v+m[2])/z),y=Math.round((m[3]*u+m[4]*v+m[5])/z);
 let j=(y*960+x)*4;dest.data.set(src.subarray(j,j+4),i*4)
 }
 ctx.putImageData(dest,0,0);
 d.keys.forEach((k,i)=>{cap(k);ctx.lineWidth=.7;ctx.strokeStyle='#79f8e6';ctx.stroke();let [x,y]=d.marks[i];ctx.fillStyle='#65ffd2';ctx.fillRect(x*W-1.3,y*H-1.3,2.6,2.6)})
 }
 for(let j=compact?0:1;j<=1;j++){
 ctx.save();ctx.translate(444*j,0);ctx.fillStyle='#1b202c';ctx.fillRect(0,0,W,H);
 const show=compact&&j;
 (show?['▦','▤','the','teh','ten','◎']:['▦','▤','A⇄','⚙','◎']).forEach((t,i)=>label(t,(show?[.045,.135,.3,.54,.78,.95]:[.07,.26,.5,.74,.93])[i]*W,.082*H,show?15:20));
 d.keys.forEach(k=>{cap(k);ctx.fillStyle=k.kind=='action'?'#506280':/modifier|rail/.test(k.kind)?'#333b4d':'#3a4151';ctx.fill();ctx.lineWidth=.55;ctx.strokeStyle='#647187';ctx.stroke();
 let t=({BKSP:'⌫',SHIFT:'⇧',SPACE_GLYPH:'␣',EMOJI:'☺',SEARCH:'⚲'})[k.label]??k.label;
 if(t=='⚲'){ctx.save();ctx.translate(k.cx*W,k.cy*H);ctx.rotate(-.78);label(t,0,0,25);ctx.restore()}
 else t.split('\n').forEach((a,i)=>label(a,k.cx*W,k.cy*H+(t.includes('\n')?i*13-6:0),t.length>2?13:k.kind=='digit_wide'?26:19))
 });ctx.restore()
 }
 let title=document.createElement('h2'); title.textContent=compact?'04    Compact  /  candidate strip     ·     layout drawings only':name+'     ·     '+d.keys.length+' keys     /     Max centre error '+Math.max(...d.errors).toFixed(2)+'%     /     Max width error '+Math.max(...d.widths).toFixed(2)+'%';
 document.querySelector('main').append(title,c)
}
;(async()=>{
for(const [name,d] of Object.entries(planes)){
const im=await loadImage((process.argv[2]||'../../upload')+'/IMG_0'+d.num+'(1).jpeg')
board(({letters:'01    Letters',symbols:'02    Symbols',numpad:'03    Number pad'})[name],d,im)
}
board('',planes.letters,null,true)
line('Measured against manual landmarks • errors relative to width • illustrative icons • no simulator captures',2670,27,'#62ebcc')
fs.writeFileSync(process.argv[3]||'GlassBoard-Geometry.png',dst.toBuffer('image/png'))
})()
