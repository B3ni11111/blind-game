// Are the recordings of one kind equally loud, do they begin at once, and are they over when they end?
//   node tools/loud.mjs | sort      SPREAD: takes differ by more than 4 dB, LATE: silence first, CUT: it stops in the middle
import fs from 'fs';
const rd=f=>{const b=fs.readFileSync(f);let p=12,fmt,d;while(p+8<=b.length){const id=b.toString('latin1',p,p+4),n=b.readUInt32LE(p+4);if(id==='fmt ')fmt={t:b.readUInt16LE(p+8),c:b.readUInt16LE(p+10),r:b.readUInt32LE(p+12),bits:b.readUInt16LE(p+22)};if(id==='data')d=b.subarray(p+8,p+8+n);p+=8+n+(n&1)}
 if(!fmt||fmt.bits!==16)return null;const N=Math.floor(d.length/2/fmt.c),x=new Float32Array(N);for(let i=0;i<N;i++){let s=0;for(let c=0;c<fmt.c;c++)s+=d.readInt16LE((i*fmt.c+c)*2);x[i]=s/fmt.c/32768}return{x,r:fmt.r}};
const db=v=>10*Math.log10(v+1e-9);
const m=f=>{const a=rd(f);if(!a)return null;const w=Math.round(a.r*.05);let best=0,first=-1,pk=0;const e=[];for(let i=0;i<a.x.length;i+=w>>1){let s=0;const n=Math.min(w,a.x.length-i);for(let j=0;j<n;j++){s+=a.x[i+j]**2;pk=Math.max(pk,Math.abs(a.x[i+j]))}e.push(s/w);best=Math.max(best,s/w)}
 first=e.findIndex(v=>v>best*.01)*.025;const end=Math.abs(a.x.at(-1));return{l:db(best),pk:20*Math.log10(pk),first,len:a.x.length/a.r,cut:db((e.at(-2)||0)/best)}};
const g={};for(const f of fs.readdirSync('audio').filter(f=>f.endsWith('.wav'))){const k=f.replace(/(_\d)?\.wav$/,'');(g[k]??=[]).push([f,m('audio/'+f)])}
const src=fs.readFileSync('scripts/happen.gd','utf8');
for(const k in g){if(!src.includes(`"${k}": [`))continue;const v=g[k].filter(x=>x[1]);if(!v.length){console.log('??',k);continue}
 const L=v.map(x=>x[1].l),sp=Math.max(...L)-Math.min(...L);const late=Math.max(...v.map(x=>x[1].first)),cut=Math.max(...v.map(x=>x[1].cut));
 const mean=L.reduce((a,b)=>a+b)/L.length;
 console.log((sp>4?'SPREAD ':late>.12?'LATE   ':cut>-22?'CUT    ':'       ')+k.padEnd(14),'mean',mean.toFixed(0).padStart(4),'| '+L.map(x=>x.toFixed(0)).join(' '),'| starts',v.map(x=>x[1].first.toFixed(2)).join(' '),'| ends',cut.toFixed(0))}
