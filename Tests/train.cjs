// node Tests/train.cjs <folder of GITenberg texts> > CoreEngine/SwipeModel.hpp
function train(read) {
 const ids=[1342,11,1661,158,514,35,120];
 const counts=[new Map(),new Map(),new Map()];
 let total=0;
 for(const id of ids) {
   const text=read(id).split(/^\*\*\* (?:START|END) OF .+$/gm)[1];
   for(const sentence of text.replace(/\r/g,"").split(/\n\s*\n|[.!?;:]/)) {
     let a="",b="";
     for(const w of sentence.toLowerCase().match(/[a-z]+(?:'[a-z]+)?/g)||[]) {
       ++total;
       for(const [order,key] of [[0,w],[1,b+" "+w],[2,a+" "+b+" "+w]]) {
         if(key.startsWith(" ")) continue;
         const m=counts[order];m.set(key,(m.get(key)||0)+1);
       }
       a=b;b=w;
     }
   }
 }
 function hash(s) {
   let h=2166136261;
   for(let i=0;i<s.length;i++) h=Math.imul(h^s.charCodeAt(i),16777619);
   return h>>>0;
 }
 let out="// Generated with Tests/train.cjs on "+total+" tokens. Quantized n-gram priors only.\n#pragma once\n";
 counts.forEach((m,n)=>{
   const top=[...m].filter(([w,c])=>c>=3).sort((a,b)=>b[1]-a[1]||(a[0]<b[0]?-1:1)).slice(0,[8500,15500,6500][n]);
   const rows=top.map(([key,c])=>{
     const prefix=key.slice(0,key.lastIndexOf(" "));
     const log=Math.log2(1+c);
     const weight=n===0 ? Math.min(0.91,log*0.079) :
       Math.min(n===1?0.52:0.38,log*0.047+0.42*Math.sqrt(c/(counts[n-1].get(prefix)+12)));
     return hash(key)*256+Math.round(255*weight);
   }).sort((a,b)=>a-b);
   out+="static constexpr uint64_t prior"+n+"[] = {\n";
   for(let i=0;i<rows.length;i+=10) out+=rows.slice(i,i+10).join(",")+",\n";
   out+="};\n";
 });
 return out;
}

const fs=require('fs'),path=require('path');
process.stdout.write(train(id=>fs.readFileSync(path.join(process.argv[2],id+'.txt'),'utf8')));
