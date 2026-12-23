const C={out:'#20150d',rim:'#6a4a30',rimHi:'#86623f',rimLo:'#4b3320',plank:'#553623',plankHi:'#5c3b26',panel:'#5a4734',inset:'#271a11',stripe:'#342316',plate:'#3e2b1c',well:'#1a110a',deep:'#140e09',text:'#f3e6cc',dim:'#c4b090',price:'#f6d27e',accent:'#f0c070',accentDk:'#6a4416',accentText:'#24160a',shard:'#ff8e2e',soul:'#f2c4ff',evo:'#8a5fd0',sh:'#3d96e8',xp:'#9a5cf0',tan:'#ad8550',rope:'#c79a5e',ropeLo:'#7d5a34',tier:'#a6c6f4',tierFill:'#1e2a3b',off:'#6f7780'};
const IM={},IMG=['simdi.webp','taban.webp','seviye.webp','font_m.png','font_p.png','passive_icon.png','skill_icon.png','skill2_icon.png','skill3_icon.png','ruhani.png','silah_dagger.png','silah_uzunkilic.png','silah_yay.png','evcil.png','kalkan_kale.png','yuz.png','yuz_bg.png','parca.png','altin.png','ruh.png','sandik.png','sandik_elit.png','hud_icon_bag.png','hud_icon_shop.png','hud_evo_arrow_temel.png','damar.png','d_speed.png','d_burn.png','d_light_guard.png','hud_dock_tray.png','hud_dock_tray_side.png','hud_level_tray.png','hud_avatar_tray.png','hud_console_plate.png','hud_console_plate_pressed.png','hud_console_well.png',...[0,1,2,3,4,5].map(i=>`esya_${i}.png`)];
const load=()=>new Promise(ok=>{const i=new Image();i.onload=()=>{const c=document.createElement('canvas');c.width=i.width;c.height=i.height;const x=c.getContext('2d',{willReadFrequently:true});x.drawImage(i,0,0);karPx=x.getImageData(0,0,i.width,i.height);ok()};i.src=KAR_ATLAS}).then(()=>Promise.all(IMG.map(n=>new Promise((ok,no)=>{const i=new Image();i.onload=()=>{IM[n.split('.')[0]]=i;ok()};i.onerror=()=>no(n);i.src='img/'+n}))));
let karPx=null;

const HEART=["..XXX.XXX..",".XXXXXXXXX.","XXXXXXXXXXX","XXXXXXXXXXX","XXXXXXXXXXX",".XXXXXXXXX.","..XXXXXXX..","...XXXXX...","....XXX....",".....X....."];
const SHIELD=["XXXXXXXXXXX","XXXXXXXXXXX","XXXXXXXXXXX","XXXXXXXXXXX","XXXXXXXXXXX",".XXXXXXXXX.",".XXXXXXXXX.","..XXXXXXX..","...XXXXX...","....XXX...."];

const S={hp:130,hpMax:130,sh:150,shMax:150,hpLag:130,shLag:150,hit:0,cd:[0,0,0,0],cdMax:[6,9,22,16],flash:[0,0,0,0],swing:[0,0,0,0],xp:.62,level:12,hearts:2.35,gold:1240,shard:3,soul:4,chest:2,elite:1,shop:173,tab:true,items:3,weapons:3,evo:true,war:true,low:false,drawer:false,yesil:false,kar:0,on:false,t:0};

let g;
const tint={};
function rect(x,y,w,h,c){g.fillStyle=c;g.fillRect(Math.round(x),Math.round(y),Math.round(w),Math.round(h))}
function cut(x,y,w,h,c,p=3){rect(x+p,y,w-2*p,h,c);rect(x,y+p,w,h-2*p,c)}
function mix(a,b,t){const p=h=>[1,3,5].map(i=>parseInt(h.substr(i,2),16)),A=p(a),B=p(b);return'#'+A.map((v,i)=>Math.round(v+(B[i]-v)*t).toString(16).padStart(2,'0')).join('')}
function hsv(h,s,v){const f=n=>{const k=(n+h/60)%6;return v-v*s*Math.max(0,Math.min(k,4-k,1))};return'#'+[f(5),f(3),f(1)].map(x=>Math.round(x*255).toString(16).padStart(2,'0')).join('')}
function hpCol(p){if(p>=.5)return'#3f9a3c';const t=Math.max(0,Math.min(1,(p-.2)/.3));return hsv(118*t,.74+(.61-.74)*t,.84+(.6-.84)*t)}
function atlas(f,c){const k=f+c;if(!tint[k]){const s=IM['font_'+f],o=document.createElement('canvas');o.width=s.width;o.height=s.height;const x=o.getContext('2d');x.drawImage(s,0,0);x.globalCompositeOperation='source-in';x.fillStyle=c;x.fillRect(0,0,o.width,o.height);tint[k]=o}return tint[k]}
function tw(f,s,k){let w=0;for(const c of s)w+=(FONT[f].g[c]||FONT[f].g[' '])[1];return w*k}
function txt(f,s,x,y,k,c,al='l',ol=C.out){s=String(s);const F=FONT[f],w=tw(f,s,k);x=Math.round(al==='c'?x-(w-k)/2:al==='r'?x-w+k:x);y=Math.round(y-F.cap[0]*k);
  const put=(a,dx,dy)=>{let q=x+dx;for(const ch of s){const m=F.g[ch]||F.g[' '];g.drawImage(a,m[0],0,m[1],F.h,q,y+dy,m[1]*k,F.h*k);q+=m[1]*k}};
  if(ol){const a=atlas(f,ol),e=Math.min(k,3);for(const[dx,dy]of[[-e,0],[e,0],[0,-e],[0,e],[-e,-e],[e,-e],[-e,e],[e,e]])put(a,dx,dy)}
  put(atlas(f,c),0,0);return w}
function shape(m,x,y,k,c,fill=1){const hi=mix(c,'#ffffff',.4),lo=mix(c,'#000000',.35),on=(a,b)=>b>=0&&b<m.length&&m[b][a]==='X',H=m.length;
  for(let j=0;j<H;j++)for(let i=0;i<11;i++){if(!on(i,j))continue;let q=c;if(!(on(i-1,j)&&on(i+1,j)&&on(i,j-1)&&on(i,j+1)))q=C.out;else if(j<H*(1-fill))q='#3a2a22';else if(!on(i+2,j)||!on(i,j+2))q=lo;else if(i+j<=5)q=hi;rect(x+i*k,y+j*k,k,k,q)}}
function pic(n,x,y,w,h=w,crop=0){const i=IM[n];if(!i)return;const sw=i.width-2*crop,sh=i.height-2*crop;g.drawImage(i,crop,crop,sw,sh,Math.round(x),Math.round(y),w,h)}
function grain(x,y,w,h,a){g.save();g.globalAlpha=a;g.beginPath();g.rect(x,y,w,h);g.clip();const d=IM.damar;for(let i=x;i<x+w;i+=d.width)for(let j=y;j<y+h;j+=d.height)g.drawImage(d,i,j);g.restore()}
function plank(x,y,w,h,fill=C.stripe,edge=C.rim,gr=.9){cut(x,y,w,h,C.out);cut(x+3,y+3,w-6,h-6,edge);rect(x+6,y+3,w-12,3,mix(edge,'#ffffff',.18));rect(x+6,y+6,w-12,h-12,fill);if(gr)grain(x+6,y+6,w-12,h-12,gr);rect(x+6,y+6,w-12,3,'rgba(0,0,0,.28)')}
function rowsOf(n){const r=n/2,o=[];for(let i=0;i<n;i++){const d=i+.5-r;o.push(Math.max(1,Math.round(Math.sqrt(r*r-d*d))))}return o}
function disc(cx,cy,n,c,p=3){const R=rowsOf(n),y0=cy-n*p/2;g.fillStyle=c;R.forEach((h,i)=>g.fillRect(Math.round(cx-h*p),Math.round(y0+i*p),h*2*p,p))}
function discClip(cx,cy,n,p=3){const R=rowsOf(n),y0=cy-n*p/2;g.beginPath();R.forEach((h,i)=>g.rect(Math.round(cx-h*p),Math.round(y0+i*p),h*2*p,p));g.clip()}

function keycap(cx,y,s,on=true,w=0){w=w||Math.max(27,tw('m',s,2)+15);const x=Math.round(cx-w/2);cut(x,y,w,27,C.out);rect(x+3,y+3,w-6,21,on?C.rimLo:'#2b1f16');rect(x+3,y+3,w-6,3,on?C.rimHi:C.rimLo);rect(x+3,y+3,w-6,17,on?C.rim:C.stripe);rect(x+3,y+3,w-6,3,on?C.tan:C.rimLo);txt('m',s,x+w/2+1,y+6,2,on?C.text:C.dim,'c',null)}
function evoMark(cx,by){if(!S.evo)return;const b=Math.round((Math.sin(S.t*8.8)*.5+.5)*3);cut(cx-30,by-42,60,42,C.out);cut(cx-27,by-39,54,39,C.tier);rect(cx-24,by-36,48,36,C.tierFill);pic('hud_evo_arrow_temel',cx-24,by-36-b+3,48,33)}

const SK=['skill_icon','skill2_icon','skill3_icon','ruhani'],KEY=['Q','E','R','F'];
function cdVeil(i,x,y,s){const r=S.cd[i]/S.cdMax[i];if(r>0){g.fillStyle='rgba(16,10,6,.4)';g.fillRect(x,y,s,s);const h=Math.round(s*r/3)*3;g.fillStyle='rgba(16,10,6,.45)';g.fillRect(x,y,s,h);if(h>0&&h<s)rect(x,y+h-3,s,3,'rgba(243,230,204,.5)');txt('p',Math.ceil(S.cd[i]),x+s/2,y+s/2-10,3,C.text,'c')}else if(S.flash[i]>0){g.fillStyle=`rgba(255,244,214,${S.flash[i]*1.4})`;g.fillRect(x,y,s,s)}}
function skill(i,x,y,s,edge){const inn=s-12,ready=S.cd[i]<=0;edge=edge||(i===3?C.evo:C.tan);cut(x,y,s,s,C.out);cut(x+3,y+3,s-6,s-6,ready?edge:C.rimLo);const cr=48-inn/2>0?(48-inn/2)/2:0;g.save();g.beginPath();g.rect(x+6,y+6,inn,inn);g.clip();pic(SK[i],x+6,y+6,inn,inn,cr);cdVeil(i,x+6,y+6,inn);g.restore();hot.push([i,x,y,s,s])}
function slot(x,y,s,n,o={}){cut(x,y,s,s,C.out);cut(x+3,y+3,s-6,s-6,o.edge||(n?C.rimHi:C.rimLo));rect(x+6,y+6,s-12,s-12,o.fill||C.well);if(n){const i=IM[n],k=o.k||1,w=i.width*k,h=i.height*k,a=s-12;if(o.crop!=null)pic(n,x+6,y+6,a,a,o.crop);else pic(n,x+Math.round((s-w)/2),y+Math.round((s-h)/2),w,h)}else rect(x+s/2-2,y+s/2-2,3,3,C.rimLo);if(o.num)txt('p',o.num,x+s-6,y+s-6-(o.nk||1)*7-1,o.nk||1,C.accent,'r')}
function medal(cx,cy,n,name,o={}){disc(cx,cy,n,C.out);disc(cx,cy,n-2,o.edge||C.tan);disc(cx,cy,n-4,C.well);g.save();discClip(cx,cy,n-4);const a=(n-4)*3;const k=o.k;if(k){const i=IM[name];pic(name,cx-Math.round(i.width*k/2),cy-Math.round(i.height*k/2),i.width*k,i.height*k)}else pic(name,cx-a/2,cy-a/2,a,a,Math.max(0,(48-a/2)/2));if(o.i!=null)cdVeil(o.i,cx-a/2,cy-a/2,a);g.restore();if(o.i!=null)hot.push([o.i,cx-n*1.5,cy-n*1.5,n*3,n*3])}
function face(x,y,s){cut(x,y,s,s,C.out);cut(x+3,y+3,s-6,s-6,C.tan);const a=s-12;pic('yuz_bg',x+6,y+6,a,a);pic('yuz',x+6,y+6,a,a)}
function levelPlate(cx,y,w=54,h=36){if(S.level>99)w=Math.max(w,66);cut(cx-w/2,y,w,h,C.out);cut(cx-w/2+3,y+3,w-6,h-6,C.accent);rect(cx-w/2+6,y+6,w-12,h-12,C.well);txt('p',S.level,cx,y+h/2-7,2,C.accent,'c',null)}
function hearts(x,y,k=2,gap=4){for(let i=0;i<3;i++)shape(HEART,x+i*(11*k+gap),y,k,'#e6334a',Math.max(0,Math.min(1,S.hearts-i)))}
function statBtn(x,y,w=48,h=27){cut(x,y,w,h,C.out);rect(x+3,y+3,w-6,h-6,C.plate);const b=x+w/2-9;[6,9,12,15].forEach((q,i)=>rect(b+i*6,y+h-6-q,3,q,C.dim))}
function bar(x,y,w,h,r,lag,c,o={}){cut(x,y,w,h,C.out);if(o.edge){cut(x+3,y+3,w-6,h-6,o.edge);x+=3;y+=3;w-=6;h-=6;cut(x,y,w,h,C.out)}const X=x+3,Y=y+3,W=w-6,H=h-6;rect(X,Y,W,H,C.well);const f=Math.round(W*r/3)*3,l=Math.round(W*lag/3)*3,put=(d,q,cc,yy=0,hh=H)=>rect(o.rev?X+W-d-q:X+d,Y+yy,q,hh,cc);if(l>f)put(f,l-f,'#f3e6cc');if(f>0){put(0,f,c);put(0,f,mix(c,'#ffffff',.28),0,3);put(0,f,mix(c,'#000000',.25),H-3,3)}}
function status(cx,y,s=48){if(!S.war)return;const L=[['d_speed',7],['d_light_guard',4],['d_burn',3]],w=L.length*s+(L.length-1)*6;L.forEach(([n,sec],i)=>{const x=cx-w/2+i*(s+6);pic(n,x,y,48);txt('p',Math.max(1,sec-Math.floor(S.t)%sec),x+45,y+36,1,C.text,'r')})}
function xpStrip(y=1071,h=9){rect(0,y-3,1920,h+3,C.out);rect(0,y,1920,h,C.well);const w=Math.round(1920*S.xp/3)*3;rect(0,y,w,h,C.xp);rect(0,y,w,3,mix(C.xp,'#ffffff',.3))}
const mmss=s=>`${Math.floor(s/60)}:${String(Math.floor(s%60)).padStart(2,'0')}`;
const shc=()=>S.tab?C.sh:C.off;
let hot=[];

const orbCv={};
function orb(cx,cy,n,r,lag,c,id){disc(cx,cy,n,C.out);disc(cx,cy,n-2,C.rim);g.save();g.beginPath();g.rect(cx-n*2,cy-n*2,n*4,n*2-n*.45);g.clip();disc(cx,cy,n-2,C.rimHi);g.restore();disc(cx,cy,n-6,C.out);const m=n-8,o=orbCv[id]||(orbCv[id]=document.createElement('canvas'));o.width=o.height=m;const q=o.getContext('2d'),im=q.createImageData(m,m),R=m/2,hex=h=>[1,3,5].map(i=>parseInt(h.substr(i,2),16)),base=hex(c),hi=hex(mix(c,'#ffffff',.38)),lo=hex(mix(c,'#000000',.28)),lo2=hex(mix(c,'#000000',.45)),em=hex(C.well),em2=hex('#2a1c12'),lg=hex('#f3e6cc');
  for(let y=0;y<m;y++)for(let x=0;x<m;x++){const dx=x+.5-R,dy=y+.5-R,d=Math.hypot(dx,dy);if(d>R)continue;const w=Math.sin(x*.32+S.t*2.4)*.9+Math.sin(x*.17-S.t*1.7)*.8,lv=m-Math.max(m*r,r>0?4:0)+w*(r>.02&&r<.98?1:0),ll=m-m*lag;let p;if(y>=lv){p=y<lv+1?hi:base;const e=Math.hypot(dx+R*.16,dy+R*.2);if(e>R*.98)p=lo2;else if(e>R*.8)p=y<lv+1?hi:lo}else if(y>=ll&&lag>r+.005)p=lg;else p=d>R-2?em2:em;const gl=Math.hypot(dx+R*.42,dy+R*.5);let a=[...p];if(gl<R*.17||(Math.hypot(dx+R*.62,dy+R*.16)<R*.07))a=a.map(v=>Math.round(v+(255-v)*(y>=lv?.45:.12)));const i=(y*m+x)*4;im.data[i]=a[0];im.data[i+1]=a[1];im.data[i+2]=a[2];im.data[i+3]=255}
  q.putImageData(im,0,0);g.drawImage(o,cx-m*1.5,cy-m*1.5,m*3,m*3)}

const VES={};
function vesMask(kind){if(VES[kind])return VES[kind];const w=kind==='kalp'?61:53,h=kind==='kalp'?56:60,on=[];
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){const u=Math.abs(x+.5-w/2)/(w/2),v=(y+.5)/h;let i;if(kind==='kalp'){const a=u*1.139,b=1.235-v*2.235;i=(a*a+b*b-1)**3-a*a*b*b*b<=0}else{const top=u<.12?0:u>.9?.075:.035;const side=v<.46?1:Math.sqrt(Math.max(0,1-((v-.46)/.54)**2.1))*.86+.14*(1-(v-.46)/.54);i=v>=top&&u<=side}on.push(i?1:0)}
  const D=on.map(v=>v?99:0),at=(x,y)=>x<0||y<0||x>=w||y>=h?0:D[y*w+x];for(let k=1;k<9;k++)for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(D[y*w+x]===99&&(at(x-1,y)===k-1||at(x+1,y)===k-1||at(x,y-1)===k-1||at(x,y+1)===k-1))D[y*w+x]=k;
  const rows=Array(h).fill(0);D.forEach((d,i)=>{if(d>=5)rows[Math.floor(i/w)]++});const tot=rows.reduce((a,b)=>a+b,0);
  const level=q=>{if(q>=1)return 0;let left=tot*q;for(let y=h-1;y>=0;y--){if(left<=rows[y]&&rows[y])return y+1-left/rows[y];left-=rows[y]}return 0};
  return VES[kind]={w,h,D,level,cv:document.createElement('canvas')}}
function vessel(kind,cx,cy,r,lag,c){const M=vesMask(kind),{w,h,D}=M,o=M.cv;o.width=w;o.height=h;const q=o.getContext('2d'),im=q.createImageData(w,h),hex=t=>[1,3,5].map(i=>parseInt(t.substr(i,2),16)),K={out:hex(C.out),rim:hex(C.rim),rimHi:hex(C.rimHi),em:hex(C.well),em2:hex('#2a1c12'),lg:hex('#d79a4e'),b:hex(c),hi:hex(mix(c,'#ffffff',.42)),mid:hex(mix(c,'#000000',.13)),lo:hex(mix(c,'#000000',.3)),lo2:hex(mix(c,'#000000',.46))};
  const lv0=M.level(r>0?Math.max(r,.03):0),ll=M.level(lag),wave=r>.02&&r<.985;
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){const d=D[y*w+x];if(!d)continue;let p;const u=(x+.5-w/2)/(w/2),v=(y+.5)/h;
    if(d===1||d===4)p=K.out;else if(d<4)p=v<.34||(u<0&&v<.6)?K.rimHi:K.rim;else{const lv=lv0+(wave?Math.sin(x*.32+S.t*2.4)*.8+Math.sin(x*.17-S.t*1.7)*.7:0),dd=D[Math.max(0,y-2)*w+Math.max(0,x-2)],edge=d<8&&(kind==='kalp'?u+v*1.1>.75&&v>.3:u>0||v>.62);
      if(r>0&&y>=lv){p=y<lv+1?K.hi:edge?(d<6?K.lo2:K.lo):kind==='kalkan'&&u>0?K.mid:K.b}else if(y>=ll&&lag>r+.005)p=K.lg;else p=d<7?K.em2:K.em;
      const wet=r>0&&y>=lv,gl=kind==='kalp'?(((u+.56)/.2)**2+((v-.2)/.085)**2<1||((u+.76)/.07)**2+((v-.33)/.05)**2<1):(u>-.8&&u<-.66&&v>.16&&v<.42)||(u>-.8&&u<-.66&&v>.46&&v<.51);if(gl){const a=wet?.5:.1;p=p.map(t=>Math.round(t+(255-t)*a))}}
    const i=(y*w+x)*4;im.data[i]=p[0];im.data[i+1]=p[1];im.data[i+2]=p[2];im.data[i+3]=255}
  q.putImageData(im,0,0);g.drawImage(o,Math.round(cx-w*1.5),Math.round(cy-h*1.5),w*3,h*3)}
const SIL={};
function silMask(id,f){const key=id*2+f;if(SIL[key])return SIL[key];const W=karPx.width,px=karPx.data,A=(ff,x,y)=>(((id*48+y)*W)+ff*48+x)*4;
  let x0=48,x1=0,y0=48,y1=0;for(let y=0;y<48;y++)for(let x=0;x<48;x++)if(px[A(f,x,y)+3]>128){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y)}
  const sw=x1-x0+1,sh=y1-y0+1,P=3,w=sw*2+2*P,h=sh*2+2*P,at=(x,y)=>{if(x<0||y<0||x>=sw||y>=sh)return 0;const i=A(f,x+x0,y+y0);return px[i+3]>128?((px[i]<<16|px[i+1]<<8|px[i+2])>>>0)+1:0};
  const G=new Float64Array(w*h);for(let y=0;y<sh;y++)for(let x=0;x<sw;x++){const p=at(x,y),a=at(x,y-1),b=at(x+1,y),c=at(x-1,y),d=at(x,y+1),q=[p,p,p,p];if(c===a&&c!==d&&a!==b)q[0]=a;if(a===b&&a!==c&&b!==d)q[1]=b;if(d===c&&d!==b&&c!==a)q[2]=c;if(b===d&&b!==a&&d!==c)q[3]=d;for(let k=0;k<4;k++)G[(y*2+P+(k>>1))*w+x*2+P+(k&1)]=q[k]}
  const O=new Uint8Array(w*h),rows=Array(h).fill(0);
  const gez=new Uint8Array(w*h);for(let i=0;i<w*h;i++){if(G[i]||gez[i])continue;const st=[i],ad=[];gez[i]=1;let kenar=false;while(st.length){const j=st.pop(),X=j%w,Y=(j-X)/w;ad.push(j);if(!X||!Y||X===w-1||Y===h-1)kenar=true;for(const[a,b]of[[X-1,Y],[X+1,Y],[X,Y-1],[X,Y+1]])if(a>=0&&b>=0&&a<w&&b<h){const n=b*w+a;if(!G[n]&&!gez[n]){gez[n]=1;st.push(n)}}}if(!kenar&&ad.length<17)ad.forEach(j=>G[j]=1)}
  for(let i=0;i<w*h;i++)if(G[i])rows[Math.floor(i/w)]++;
  for(let k=1;k<3;k++)for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=y*w+x;if(G[i]||O[i])continue;for(let dy=-1;dy<2;dy++)for(let dx=-1;dx<2;dx++){if(k>1&&dx&&dy)continue;const X=x+dx,Y=y+dy;if(X<0||Y<0||X>=w||Y>=h)continue;const j=Y*w+X;if(k===1?G[j]:O[j]===k-1)O[i]=k}}
  const tot=rows.reduce((a,b)=>a+b,0),level=q=>{if(q>=1)return 0;let left=tot*q;for(let y=h-1;y>=0;y--){if(rows[y]&&left<=rows[y])return y+1-left/rows[y];left-=rows[y]}return 0};
  return SIL[key]={w,h,G,O,level,cv:document.createElement('canvas')}}
function siluet(id,cx,by,r,c,k=3){const M=silMask(id,S.on?1:0),{w,h,G,O}=M,o=M.cv;o.width=w;o.height=h;const q=o.getContext('2d'),im=q.createImageData(w,h),hex=t=>[1,3,5].map(i=>parseInt(t.substr(i,2),16)),kan=hex(c),out=hex(C.out),rim=hex(C.tan),bos=hex('#22160e'),lv=Math.round(M.level(r>0?Math.max(r,.05):0));
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=y*w+x,p=O[i]?(O[i]===1?rim:out):G[i]?(r>0&&y>=lv?kan:bos):null;if(!p)continue;const j=i*4;im.data[j]=p[0];im.data[j+1]=p[1];im.data[j+2]=p[2];im.data[j+3]=255}
  q.putImageData(im,0,0);g.drawImage(o,Math.round(cx-w*k/2),Math.round(by-(h-1)*k),w*k,h*k)}
const kanRenk=()=>S.yesil?hpCol(S.hp/S.hpMax):'#c3222e';
function kalpRenk(){const p=S.hp/S.hpMax;let c=S.yesil?hpCol(p):'#d63838';if(p<.35){const f=S.t*1.5%1,b=Math.max(0,1-Math.abs(f-.08)/.08,(1-Math.abs(f-.3)/.09)*.7);c=mix(c,'#ffffff',b*.38)}return c}

function res(x,y,n,v,c,k=1,box=false){const i=IM[n],w=i.width*k,h=i.height*k;pic(n,x,y+Math.round((32-h)/2),w,h);return w+9+txt('p',v,x+w+9,y+9,2,c)}

const W3=['silah_dagger','silah_uzunkilic','silah_yay'],WL=[3,1,5];
const weapon=(i,x,y,s,o={})=>slot(x,y,s,i<S.weapons?W3[i]:null,{num:i<S.weapons?WL[i]:0,edge:i<S.weapons?C.tan:C.rimLo,...o});
const item=(i,x,y,s,o={})=>slot(x,y,s,i<S.items?'esya_'+i:null,{edge:i<S.items?C.evo:C.rimLo,...o});

function drawA(kalp){const sil=kalp===2;
  const x0=702,w=516,y0=897;
  plank(x0-36,y0,w+72,168,C.stripe,C.rim);
  rect(x0+18,y0+159,w-36,6,C.out);rect(x0+18,y0+159,Math.round((w-36)*S.xp/3)*3,6,C.xp);
  let x=960-237;slot(x,y0+36,60-3,'passive_icon',{crop:1.5,edge:C.rimHi});x=960-174;
  const px=[960-171,960-81,960+9,960+105];
  px.forEach((q,i)=>{evoMarkIf(i,q+42,y0-9);skill(i,q,y0+15,84);keycap(q+42,y0-12,KEY[i],S.cd[i]<=0)});
  rect(960+97,y0+24,3,66,C.rimLo);
  slot(960+195,y0+36,57,'evcil',{k:2,edge:C.rimHi});
  const gy=y0+108;for(let i=0;i<3;i++)weapon(i,960-225+i*48,gy,45);
  rect(960-75,gy+3,3,39,C.rimLo);
  for(let i=0;i<6;i++)item(i,960-63+i*48,gy,45);
  const L=960-336,R=960+336,cy=978;
  if(kalp){if(sil){plank(519,1023,186,42,C.stripe,C.rimHi,0);siluet(S.kar,612,1026,S.hp/S.hpMax,kanRenk())}else vessel('kalp',L,cy+3,S.hp/S.hpMax,S.hpLag/S.hpMax,kalpRenk());vessel('kalkan',R,cy-3,S.sh/S.shMax,S.shLag/S.shMax,shc())}
  else{orb(L,cy,57,S.hp/S.hpMax,S.hpLag/S.hpMax,hpCol(S.hp/S.hpMax),'h');orb(R,cy,57,S.sh/S.shMax,S.shLag/S.shMax,shc(),'s')}
  const hy=kalp?cy-27:cy-12;if(sil){txt('p',S.level,549,1037,2,C.accent,'c',null);rect(573,1032,3,24,C.rimLo);const a=String(Math.round(S.hp)),uz=String(S.hpMax).length>3,k=uz?2:3,kb=uz?1:2,wa=tw('p',a,k),wb=tw('p','/'+S.hpMax,kb),x=Math.round(639-(wa+wb+3)/2);txt('p',a,x,1044-Math.ceil(k*3.5),k,C.text);txt('p','/'+S.hpMax,x+wa+3,uz?1044:1040,kb,C.dim)}else{txt('p',Math.round(S.hp),L,hy,4,C.text,'c');txt('p','/'+S.hpMax,L,hy+36,2,kalp?C.text:C.dim,'c')}
  pic('kalkan_kale',R-32,cy-66,64,64);
  txt('p',Math.round(S.sh),R,cy-3,4,S.tab?C.text:C.dim,'c');txt('p','/'+S.shMax,R,cy+(kalp?33:36),2,kalp&&S.tab?C.text:C.dim,'c');
  if(!sil)levelPlate(L,cy-99);keycap(R,cy-96,'TAB',S.tab);
  if(kalp){cut(711,y0-12,87,27,C.out);rect(714,y0-9,81,21,C.stripe);hearts(718,y0-8,2,4);statBtn(1149,y0-12)}
  else{cut(L-48,cy+63,96,27,C.out);rect(L-45,cy+66,90,21,C.stripe);hearts(L-41,cy+67,2,6);statBtn(L-141,cy+57)}
  status(960,y0-105);
  plank(21,21,477,75,C.stripe,C.rim);
  slot(33,30,57,'hud_icon_bag',{edge:C.rimHi});keycap(93,51,'I');
  slot(120,30,57,'hud_icon_shop',{edge:C.rimHi});txt('p',mmss(S.shop),183,33,2,C.dim);pic('sandik',183,54,27,24);txt('p',S.chest,213,60,2,C.price);pic('sandik_elit',231,54,27,24);txt('p',S.elite,261,60,2,C.soul);
  rect(279,33,3,51,C.rimLo);
  res(291,27,'altin',S.gold,C.price,2);res(291,60,'parca',S.shard,C.shard);res(384,60,'ruh',S.soul,C.soul,1);
}
function evoMarkIf(i,cx,by){if(i===0)evoMark(cx,by)}

function wing(x,y,w,h,r,lag,c,left){const n=h/3;for(let i=0;i<n;i++){const s=(left?i:i)*3;const xx=left?x+s:x,ww=w-s;rect(xx,y+i*3,ww,3,C.out)}
  const iw=w-6;for(let i=1;i<n-1;i++){const s=i*3,ww=iw-s,xx=left?x+3+s:x+3;rect(xx,y+i*3,ww,3,C.well);const f=Math.round(iw*r/3)*3,l=Math.round(iw*lag/3)*3,q=i===1?mix(c,'#ffffff',.3):i>=n-3?mix(c,'#000000',.22):c;const seg=(a,b,cc)=>{b=Math.min(b,ww);if(b>a)rect(left?x+3+iw-b:x+3+a,y+i*3,b-a,3,cc)};if(l>f)seg(f,l,'#f3e6cc');seg(0,f,q)}}
function drawB(){
  const y=894,cx=960;
  wing(627,y,303,36,S.hp/S.hpMax,S.hpLag/S.hpMax,hpCol(S.hp/S.hpMax),true);
  wing(990,y,303,36,S.sh/S.shMax,S.shLag/S.shMax,shc(),false);
  rect(666,y+36,264,9,C.out);rect(990,y+36,264,9,C.out);const xw=Math.round(522*S.xp/3)*3;rect(669,y+36,Math.min(xw,261),6,C.xp);if(xw>261)rect(990,y+36,xw-261,6,C.xp);
  shape(HEART,900,y+8,2,'#e6334a');shape(SHIELD,998,y+8,2,shc());
  txt('p',`${Math.round(S.hp)}/${S.hpMax}`,790,y+11,2,C.text,'c');txt('p',`${Math.round(S.sh)}/${S.shMax}`,1130,y+11,2,S.tab?C.text:C.dim,'c');
  disc(cx,y+18,22,C.out);disc(cx,y+18,20,C.accent);disc(cx,y+18,18,C.well);{const k=S.level>99?2:3;txt('p',S.level,cx,y+18-Math.floor(k*3.5),k,C.accent,'c',null)}
  face(564,y-12,60);slot(1296,y-12,60,'kalkan_kale',{edge:S.tab?C.sh:C.rimLo,fill:S.tab?'#0d1826':C.well});keycap(1326,y+36,'TAB',S.tab);
  hearts(630,y-27,2,5);
  medal(738,1005,28,'passive_icon',{edge:C.rimHi});
  [[840,993,36],[960,993,36],[1080,993,36],[1182,1005,28]].forEach(([mx,my,n],i)=>{medal(mx,my,n,SK[i],{edge:S.cd[i]>0?C.rimLo:i===3?C.evo:C.tan,i});keycap(mx,my+n*1.5-15,KEY[i],S.cd[i]<=0)});
  if(S.evo){const b=Math.round((Math.sin(S.t*8.8)*.5+.5)*3);disc(882,954,16,C.out);disc(882,954,14,C.tier);disc(882,954,12,C.tierFill);pic('hud_evo_arrow_temel',870,945-b+1,24,17)}
  for(let i=0;i<3;i++)weapon(i,540+i*48,963,45);slot(540,1011,45,'evcil',{edge:C.rimHi});cut(588,1011,93,45,C.out);cut(591,1014,87,39,C.rimLo);rect(594,1017,81,33,C.well);txt('m','Stat',600,1027,2,C.dim,'l',null);[6,9,12,15].forEach((q,i)=>rect(651+i*6,1042-q,3,q,C.dim));
  for(let i=0;i<6;i++)item(i,1236+(i%3)*48,(i<3?963:1011)+0,45);
  status(cx,816);
  medal(51,54,20,'hud_icon_bag',{k:1});keycap(51,75,'I');medal(123,54,20,'hud_icon_shop',{k:1});txt('p',mmss(S.shop),123,87,2,C.dim,'c');
  let x=171;x+=res(x,24,'altin',S.gold,C.price,2)+18;x+=res(x,24,'parca',S.shard,C.shard)+18;res(x,24,'ruh',S.soul,C.soul);
  pic('sandik',171,63,27,24);txt('p',S.chest,204,69,2,C.price);pic('sandik_elit',231,63,27,24);txt('p',S.elite,264,69,2,C.soul);
}

function drawC(){
  face(21,21,108);levelPlate(75,111,60,36);
  bar(138,21,363,42,S.hp/S.hpMax,S.hpLag/S.hpMax,hpCol(S.hp/S.hpMax),{edge:C.rimHi});shape(HEART,147,29,2.0,'#e6334a');txt('p',Math.round(S.hp),183,32,3,C.text);txt('p','/ '+S.hpMax,183+tw('p',String(Math.round(S.hp)),3)+9,38,2,C.dim);
  bar(138,69,312,33,S.sh/S.shMax,S.shLag/S.shMax,shc(),{edge:C.rimHi});shape(SHIELD,147,75,2,shc());txt('p',Math.round(S.sh),183,79,2,S.tab?C.text:C.dim);
  slot(456,66,45,'kalkan_kale',{edge:S.tab?C.sh:C.rimLo,fill:S.tab?'#0d1826':C.well});keycap(478,105,'TAB',S.tab);
  rect(138,108,312,12,C.out);rect(141,111,306,6,C.well);rect(141,111,Math.round(306*S.xp/3)*3,6,C.xp);
  hearts(141,129,2,5);if(S.hearts<3)txt('p','4:12',228,132,2,C.dim);statBtn(297,126);
  let x=21;x+=res(x,162,'altin',S.gold,C.price,2)+21;x+=res(x,162,'parca',S.shard,C.shard)+21;res(x,162,'ruh',S.soul,C.soul);
  const y=930;[726,843,960,1095].forEach((q,i)=>{evoMarkIf(i,q+54,y+3);skill(i,q,y,108);keycap(q+54,y+96,KEY[i],S.cd[i]<=0)});
  slot(657,978,60,'passive_icon',{crop:0,edge:C.rimHi});slot(1212,978,60,'evcil',{k:2,edge:C.rimHi});
  status(960,y-105);
  const R=1899;for(let i=0;i<6;i++)item(i,R-285+i*48,921,45);
  for(let i=0;i<3;i++)weapon(i,R-285+i*96,972,93,{k:2,nk:2});
  const bx=R-285-75;slot(bx,921,66,'hud_icon_bag',{edge:C.rimHi});keycap(bx+33,975,'I');
  slot(bx,1005,60+6,'hud_icon_shop',{edge:C.rimHi,fill:C.well});txt('p',mmss(S.shop),bx+33,1052,2,C.dim,'c');
  pic('sandik',bx-69,1008,27,24);txt('p',S.chest,bx-33,1014,2,C.price);pic('sandik_elit',bx-69,1038,27,24);txt('p',S.elite,bx-33,1044,2,C.soul);
}

function rope(x,y,h){rect(x-3,y,9,h,C.out);for(let i=0;i<h;i+=3)rect(x,y+i,3,3,(i/3)%2?C.rope:C.ropeLo)}
function drawD(){
  const x0=531,w=858,y=888,yb=y+51,ty=yb+12;
  const tag=(x,s,sw,fn)=>{const d=Math.round(sw);rope(x+Math.round(s*.22/3)*3+Math.round(d/2),yb-3,18);rope(x+s-Math.round(s*.22/3)*3-3+Math.round(d/2),yb-3,18);fn(x+d)};
  const chain=(x,a,b)=>{rope(x+21,yb-3,18);rope(x+21,ty+42,12);a(x,ty);b(x,ty+51)};
  tag(543,60,0,x=>{face(x,ty,60);levelPlate(x+30,ty+48,54,33)});
  [0,1,2].forEach(i=>chain(618+i*51,(x,yy)=>weapon(i,x,yy,45),(x,yy)=>i===0?slot(x,yy,45,'passive_icon',{crop:7.75,edge:C.rimHi}):i===1?slot(x,yy,45,'evcil',{edge:C.rimHi}):statBtn(x,yy,45,45)));
  [783,873,963,1059].forEach((q,i)=>tag(q-6,84,Math.sin(S.t*22)*S.swing[i]*6,x=>{skill(i,x,ty,84);keycap(x+42,ty+72,KEY[i],S.cd[i]<=0)}));
  [0,1,2].forEach(i=>chain(1155+i*51,(x,yy)=>item(i,x,yy,45),(x,yy)=>item(i+3,x,yy,45)));
  tag(1317,60,0,x=>{slot(x,ty,60,'kalkan_kale',{edge:S.tab?C.sh:C.rimLo,fill:S.tab?'#0d1826':C.well});keycap(x+30,ty+51,'TAB',S.tab)});
  cut(x0-12,y+6,24,39,C.out);cut(x0-9,y+9,18,33,C.tan);cut(x0+w-12,y+6,24,39,C.out);cut(x0+w-9,y+9,18,33,C.tan);
  plank(x0,y,w,51,C.plank,C.rimHi,.9);
  const bx=x0+15,bw=w-30,by=y+9;cut(bx,by,bw,33,C.out);const X=bx+3,W=bw-6,tot=S.hpMax+S.shMax,p=v=>Math.round(W*v/tot/3)*3;rect(X,by+3,W,27,C.well);const a=p(S.hp),b=p(S.hp+S.sh),l=p(S.hpLag+S.shLag),hc=hpCol(S.hp/S.hpMax),seg=(q,e,c)=>{if(e<=q)return;rect(X+q,by+3,e-q,27,c);rect(X+q,by+3,e-q,3,mix(c,'#ffffff',.28));rect(X+q,by+27,e-q,3,mix(c,'#000000',.25))};if(l>b)rect(X+b,by+3,l-b,27,'#f3e6cc');seg(0,a,hc);seg(a,b,shc());if(b>a)rect(X+a-3,by+3,3,27,C.out);
  shape(HEART,X+9,by+7,2,'#e6334a');txt('p',Math.round(S.hp),X+39,by+10,2,C.text);const nx=X+39+tw('p',String(Math.round(S.hp)),2)+6;txt('p','/'+S.hpMax,nx,by+10,2,C.text);
  shape(SHIELD,X+W-31,by+7,2,shc());txt('p',`${Math.round(S.sh)}/${S.shMax}`,X+W-39,by+10,2,S.tab?C.text:C.dim,'r');
  hearts(960-46,y-27,2,13);
  if(S.evo)evoMark(819,y+3);
  status(1230,y-60);
  xpStrip();
  [60,195,330,456].forEach(q=>rope(q,0,24));
  plank(21,21,216,57,C.plank,C.rimHi,.9);pic('hud_icon_bag',33,33,32);txt('m','Envanter',72,42,2,C.text,'l',null);keycap(210,36,'I');
  plank(249,21,234,57,C.plank,C.rimHi,.9);pic('hud_icon_shop',261,33,32);txt('m','Dükkan',300,42,2,C.dim,'l',null);txt('p',mmss(S.shop),468,42,2,C.dim,'r');
  const t2=(x,w,n,v,c)=>{rope(x+18,75,15);rope(x+w-21,75,15);cut(x,87,w,42,C.out);cut(x+3,90,w-6,36,C.rimHi);rect(x+6,93,w-12,30,C.well);const i=IM[n];{const k=n==='altin'?2:1;pic(n,x+12,108-Math.round(i.height*k/2),i.width*k,i.height*k)};txt('p',v,x+w-12,101,2,c,'r')};
  let tx=21;const gw=Math.max(123,Math.ceil((tw('p',String(S.gold),2)+63)/3)*3);[[gw,'altin',S.gold,C.price],[84,'parca',S.shard,C.shard],[72,'ruh',S.soul,C.soul],[72,'sandik',S.chest,C.price],[72,'sandik_elit',S.elite,C.soul]].forEach(([w,n,v,c])=>{t2(tx,w,n,v,c);tx+=w+9});
}

const RK={kan:['#3d0a14','#6f1220','#a81c2b','#d23a35','#ec6a4c','#ffc09a'],mavi:['#0f2148','#1a3f7c','#2667b4','#3d96e8','#7cc4f6','#d6f1ff'],gri:['#1c1e24','#33383f','#4d545c','#6f7780','#9aa3ab','#d5dade'],pirinc:['#6a4416','#8f5e24','#c0803a','#f0c070']};
const yesilR=c=>[mix(c,'#0a1408',.72),mix(c,'#0a1408',.48),mix(c,'#0a1408',.22),c,mix(c,'#ffffb0',.32),mix(c,'#ffffe0',.68)];
function nine(n,x,y,w,h,l,t,r=l,b=t){const i=IM[n],W=i.width,H=i.height,X=[0,l,W-r,W],Y=[0,t,H-b,H],DX=[x,x+l,x+w-r,x+w],DY=[y,y+t,y+h-b,y+h];for(let a=0;a<3;a++)for(let c=0;c<3;c++){const sw=X[a+1]-X[a],sh=Y[c+1]-Y[c],dw=DX[a+1]-DX[a],dh=DY[c+1]-DY[c];if(sw>0&&sh>0&&dw>0&&dh>0)g.drawImage(i,X[a],Y[c],sw,sh,DX[a],DY[c],dw,dh)}}
function tepsi(x,y,w,h){nine('hud_dock_tray',x,y,w,h,36,76,36,75);grain(x+12,y+12,w-24,h-24,1)}
function tepsiK(x,y,w,h){nine('hud_dock_tray_side',x,y,w,h,18,18);grain(x+12,y+12,w-24,h-24,1)}
function plaka(x,y,w,h,on=true){nine(on?'hud_console_plate':'hud_console_plate_pressed',x,y,w,h,9,9)}
function tus(cx,y,s,on=true){const w=Math.max(30,Math.ceil((tw('m',s,2)+15)/3)*3),x=Math.round(cx-w/2);plaka(x,y,w,30,on);if(!on){g.fillStyle='rgba(20,13,8,.45)';g.fillRect(x+3,y+3,w-6,24)}txt('m',s,x+w/2+1,y+(on?7:10),2,on?C.text:C.dim,'c')}
function hucre(x,y,s,edge,draw,o={}){cut(x,y,s,s,C.out);const hi=mix(edge,'#ffe2b0',.28),lo=mix(edge,'#1a0f08',.38);cut(x+3,y+3,s-6,s-6,edge);rect(x+6,y+3,s-12,3,hi);rect(x+3,y+6,3,s-12,hi);rect(x+6,y+s-6,s-12,3,lo);rect(x+s-6,y+6,3,s-12,lo);rect(x+6,y+6,s-12,s-12,o.fill||C.deep);if(draw)draw(x+6,y+6,s-12);g.fillStyle='rgba(0,0,0,.34)';g.fillRect(x+6,y+6,s-12,3);g.fillStyle='rgba(0,0,0,.2)';g.fillRect(x+6,y+9,3,s-15);if(o.num)txt('p',o.num,x+s-6,y+s-15,1,C.accent,'r')}
function bosIz(x,y,s){const q=x+s/2-1.5,v=y+s/2-1.5;rect(q-3,v,9,3,C.stripe);rect(q,v-3,3,9,C.stripe)}
const orta=n=>(x,y,s)=>{const i=IM[n];pic(n,x+(s-i.width)/2,y+(s-i.height)/2,i.width,i.height)};
const silahH=(i,x,y,s=48)=>i<S.weapons?hucre(x,y,s,C.rimHi,orta(W3[i]),{num:WL[i]}):hucre(x,y,s,C.rimLo,bosIz);
const esyaH=(i,x,y,s=48)=>i<S.items?hucre(x,y,s,C.evo,orta('esya_'+i),{fill:'#1b1224'}):hucre(x,y,s,C.rimLo,bosIz);
function yetenek(i,x,y,s=96){const h=S.cd[i]<=0,e=i===3?(h?C.evo:mix(C.evo,'#1a0f08',.45)):h?C.tan:C.rimLo;hucre(x,y,s,e,(a,b,n)=>{g.save();g.beginPath();g.rect(a,b,n,n);g.clip();pic(SK[i],a,b,n,n,3);cdVeil(i,a,b,n);g.restore()});hot.push([i,x,y,s,s])}
function evrimKulak(cx,by){if(!S.evo)return;const b=Math.round((Math.sin(S.t*8.8)*.5+.5))*3;cut(cx-30,by-48,60,54,C.out);cut(cx-27,by-45,54,51,C.tier);rect(cx-24,by-42,48,48,C.tierFill);pic('hud_evo_arrow_temel',cx-24,by-36-b,48,33)}
function ayrac(x,y,h){rect(x,y,3,h,C.out);g.fillStyle='rgba(134,98,63,.6)';g.fillRect(x+3,y,3,h)}
function cubuk(x,y,w,h,r,lag,R,o={}){cut(x,y,w,h,C.out);const B=RK.pirinc;for(const[a,f]of[[x+3,0],[x+w-9,1]]){rect(a,y+3,6,h-6,B[2]);rect(a+(f?3:0),y+3,3,h-6,B[1]);rect(a,y+3,6,3,B[3]);rect(a,y+h-6,6,3,B[0])}
  const X=x+12,Y=y+3,W=w-24,H=h-6;rect(X-3,Y,3,H,C.out);rect(X+W,Y,3,H,C.out);rect(X,Y,W,H,C.deep);rect(X,Y,W,3,'#0c0805');const f=Math.round(W*r/3)*3,l=Math.round(W*lag/3)*3;if(l>f){rect(X+f,Y,l-f,H,'#a8672f');rect(X+f,Y,l-f,3,'#c98a48')}
  if(f>0){rect(X,Y,f,H,R[3]);rect(X,Y,f,3,R[4]);rect(X,Y+H-6,f,3,R[2]);rect(X,Y+H-3,f,3,R[1]);for(let q=1;q<4;q++){const a=Math.round(W*q/4/3)*3;if(a<f-3)rect(X+a,Y+3,3,H-3,R[2])}if(f<W&&f>3)rect(X+f-3,Y,3,H,R[5]);const s=((S.t*.16)%1.6)*W;g.save();g.beginPath();g.rect(X,Y,f,H);g.clip();g.fillStyle='rgba(255,255,255,.13)';for(let j=0;j<H;j+=3)g.fillRect(X+Math.round((s-j)/3)*3,Y+j,15,3);g.restore()}
  txt('p',o.a,(o.cx||x+w/2)-2,y+Math.round((h-14)/2),2,o.off?C.dim:C.text,'c');}
function konsol(){g.drawImage(IM.simdi,20,20,456,126,20,20,456,126)}
function canlar(x,y){hearts(x,y,2,4)}
function drawN1(){
  const w=810,x0=960-405,h=192,y0=870;xpStrip();for(let i=1;i<10;i++){g.fillStyle='rgba(20,13,8,.45)';g.fillRect(i*192,1071,3,9)}konsol();
  evrimKulak(x0+183,y0);tepsi(x0,y0,w,h);
  const px=x0+18,cy=y0+15;nine('hud_avatar_tray',px,cy,96,96,24,24);pic('yuz_bg',px+12,cy+12,72,72);pic('yuz',px+12,cy+12,72,72);
  pic('hud_level_tray',px+21,cy+81,54,39);txt('p',S.level,px+48,cy+93,2,C.accent,'c',null);
  plaka(px+15,cy+129,66,30);[6,9,12,15].forEach((q,i)=>rect(px+36+i*6,cy+151-q,3,q,C.text));
  const sx=x0+135;[0,1,2,3].forEach(i=>{const x=sx+i*102+(i===3?15:0);yetenek(i,x,cy);tus(x+48,cy+81,KEY[i],S.cd[i]<=0)});ayrac(sx+306,cy+9,78);
  const bw=417,hr=S.hp/S.hpMax,sr=S.sh/S.shMax,by=cy+114;
  shape(HEART,x0+111+3,by+3,2,'#e6334a');shape(SHIELD,x0+111+3,by+27,2,shc());
  cubuk(sx+6,by-1,bw-9,27,hr,S.hpLag/S.hpMax,yesilR(hpCol(hr)),{a:`${Math.round(S.hp)} / ${S.hpMax}`});
  cubuk(sx+6,by+25,bw-9,24,sr,S.shLag/S.shMax,S.tab?RK.mavi:RK.gri,{a:`${Math.round(S.sh)} / ${S.shMax}`,off:!S.tab});
  const gx=x0+w-18-210,st=54;ayrac(gx-12,cy+3,156);
  hucre(gx,cy,48,S.tab?C.sh:C.rimLo,orta('kalkan_kale'),{fill:S.tab?'#0d1826':C.deep});
  hucre(gx,cy+st,48,C.rimHi,(a,b,n)=>pic('passive_icon',a,b,n,n,6));hucre(gx,cy+2*st,48,C.rimHi,(a,b,n)=>pic('evcil',a+n/2-IM.evcil.width/2,b+n/2-IM.evcil.height/2,IM.evcil.width,IM.evcil.height));
  for(let i=0;i<3;i++)silahH(i,gx+st*(i+1),cy);for(let i=0;i<6;i++)esyaH(i,gx+st*(i%3+1),cy+st*(1+Math.floor(i/3)));
  tus(gx+24,y0-15,'TAB',S.tab);
  const hw=S.hearts<3?147:90,hx=gx+210-hw;plaka(hx,y0-15,hw,30);canlar(hx+9,y0-10);if(S.hearts<3)txt('p','4:12',hx+hw-9,y0-7,2,C.text,'r');
  status(960+9,y0-(S.evo?102:78));
}

const KU={};
function kureM(){if(KU.w)return KU;const N=66,c=N/2,D=new Float32Array(N*N),rows=Array(N).fill(0);for(let y=0;y<N;y++)for(let x=0;x<N;x++){const d=Math.hypot(x+.5-c,y+.5-c);D[y*N+x]=d;if(d<26.5)rows[y]++}
  const tot=rows.reduce((a,b)=>a+b,0),level=q=>{let left=tot*Math.max(0,Math.min(1,q));for(let y=N-1;y>=0;y--){if(rows[y]&&left<=rows[y])return y+1-left/rows[y];left-=rows[y]}return c-26.5};return Object.assign(KU,{w:N,D,level,cv:{}})}
const RGB={};const rgb=t=>RGB[t]||(RGB[t]=[1,3,5].map(i=>parseInt(t.substr(i,2),16)));
function kure(id,cx,cy,r,lag,R){const M=kureM(),N=M.w,c=N/2,o=M.cv[id]||(M.cv[id]=document.createElement('canvas'));o.width=o.height=N;const q=o.getContext('2d'),im=q.createImageData(N,N),W=[C.rimLo,C.rim,C.rimHi,C.tan].map(rgb),B=RK.pirinc.map(rgb),L=R.map(rgb),OUT=rgb(C.out),T=S.t,rr=r>0?Math.max(r,.045):0,lv=M.level(rr),ll=M.level(lag),slosh=Math.min(1,Math.max(0,(lag-r)*7)),RI=26.5;
  const yl=lv-c,hw=Math.sqrt(Math.max(0,RI*RI-yl*yl)),ry=Math.min(4,Math.max(1,hw*.15));
  for(let y=0;y<N;y++)for(let x=0;x<N;x++){const d=M.D[y*N+x];if(d>33)continue;const dx=x+.5-c,dy=y+.5-c,lf=-(dx*.55+dy*.83)/(d||1);let p;
    if(d>=RI){const a=Math.atan2(dy,dx)*180/Math.PI,cl=[45,135,-45,-135].reduce((m,v)=>Math.min(m,Math.abs(((a-v+540)%360)-180)),99),P=cl<7.5;
      if(d>32||(cl>=7.5&&cl<9.6&&d<31.9&&d>28))p=OUT;else if(P&&d>28.2)p=d>31?(lf>.1?B[3]:B[1]):d>29.2?(lf>.45?B[3]:lf>-.3?B[2]:B[1]):B[0];
      else if(d>31)p=lf>.2?W[3]:lf>-.35?W[2]:W[0];else if(d>29.2){const n=Math.sin(a*.42+Math.floor(d)*2.1)>.93;p=n?W[0]:lf>-.2?W[2]:W[1]}else if(d>28.2)p=lf>.1?W[0]:W[1];else p=d>27.3?OUT:(lf<-.2?B[2]:B[0])}
    else{const wv=(Math.sin(x*.21+T*2.1)*.55+Math.sin(x*.12-T*1.5)*.5)*(1+slosh*1.8)+dx*.05*slosh*Math.sin(T*9),e=hw>1&&Math.abs(dx)<hw?Math.sqrt(1-(dx/hw)**2)*ry:0,full=r>.985,back=lv-e*.8+wv*.6,front=lv+e+wv,sd=Math.hypot(dx+7,dy+9);
      if(rr>0&&(full||y>=front)){const dep=(y-front)/Math.max(8,N-front);let k=sd<13?3:sd<25?3:sd<31?2:1;if(dep>.72&&k>1)k--;if(!full&&y<front+1)k=5;else if(!full&&y<front+2&&k===3)k=4;
          const c1=lv+11+Math.sin(x*.16+T*1.1)*2.2,c2=lv+21+Math.sin(x*.13-T*.8+2)*2.4;if(k===3&&((Math.abs(y-c1)<.6&&Math.sin(x*.3-T*.9)>.1)||(Math.abs(y-c2)<.6&&Math.sin(x*.26+T*.7)>.3)))k=4;
          if(d>RI-1.4&&lf<-.55)k=Math.min(3,k+2);else if(d>RI-1.2)k=Math.max(0,k-1);p=L[k]}
      else if(rr>0&&y>=back){p=y<back+1?L[5]:L[4]}
      else if(lag>r+.004&&y>=ll){p=y<ll+1?L[3]:L[1]}
      else{p=d>RI-1.3?rgb('#0d0805'):sd>30?rgb('#2b1d13'):rgb('#1a110a')}
      for(let b=0;b<6;b++){const life=((T*(.11+b*.017)+b*.37)%1),by=c+RI-3-life*(c+RI-3-front),bx=c+Math.sin(b*2.4)*13+Math.sin(T*2+b)*1.2,rb=b%3?.9:1.7,db=Math.hypot(x+.5-bx,y+.5-by);if(rr>.12&&life<.94&&by>front+2&&db<rb&&d<RI-2&&!(rb>1&&db<.8))p=L[4]}
      const a1=Math.hypot(dx,dy),a2=Math.hypot(dx-3.2,dy-4),an=Math.atan2(dy,dx)*180/Math.PI;let gl=0;if(a1<23.6&&a2>23.4&&an>-172&&an<-108)gl=.62;else if(Math.hypot(dx+8.5,dy+20)<1.7&&0)gl=.5;else if(a1<23.8&&a1>22.6&&an>28&&an<66)gl=.2;if(Math.hypot((dx-1.5)/1.8,dy+21.2)<1.2)gl=.5;if(gl)p=p.map(v=>Math.round(v+(255-v)*gl))}
    const i=(y*N+x)*4;im.data[i]=p[0];im.data[i+1]=p[1];im.data[i+2]=p[2];im.data[i+3]=255}
  q.putImageData(im,0,0);g.drawImage(o,cx-N*1.5,cy-N*1.5,N*3,N*3)}
function kureGolge(L,R,cy,y0,h){
  g.fillStyle='rgba(12,7,4,.42)';for(const q of[L,R])for(let k=0;k<2;k++){const n=70-k*2;const Z=rowsOf(n);Z.forEach((v,i)=>{const yy=cy-n*1.5+i*3;if(yy>=y0+12&&yy<y0+h-12)g.fillRect(Math.round(q-v*3),yy,v*6,3)})}}
function kemerXp(L,R,y0,h){
  const bx=L+81,bw=R-L-162,by=y0+h-12;cut(bx,by,bw,15,C.out);const X=bx+3,W=bw-6,f=Math.round(W*S.xp/3)*3;rect(X,by+3,W,9,C.deep);rect(X,by+3,f,9,C.xp);rect(X,by+3,f,3,mix(C.xp,'#ffffff',.38));rect(X,by+9,f,3,mix(C.xp,'#1a0f30',.35));if(f>3)rect(X+f-3,by+3,3,9,'#ecdcff');for(let i=1;i<10;i++){g.fillStyle='rgba(20,13,8,.5)';g.fillRect(X+Math.round(W*i/30)*3,by+3,3,9)}}
function kureCift(L,R,cy,esya){
  const p=S.hp/S.hpMax;let K=S.yesil?yesilR(hpCol(p)):RK.kan;if(p<.35){const b=S.t*1.5%1,a=Math.max(0,1-Math.abs(b-.08)/.08,(1-Math.abs(b-.3)/.09)*.7);K=K.map(v=>mix(v,'#ffffff',a*.22))}
  kure('h',L,cy,p,S.hpLag/S.hpMax,K);kure('s',R,cy,S.sh/S.shMax,S.shLag/S.shMax,S.tab?RK.mavi:RK.gri);
  txt('p',Math.round(S.hp),L,cy-15,4,C.text,'c');txt('p','/'+S.hpMax,L,cy+24,2,C.text,'c');
  const q=esya?9:0;if(esya)pic('kalkan_kale',R-32,cy-71,64,64);txt('p',Math.round(S.sh),R,cy-15+q,4,S.tab?C.text:C.dim,'c');txt('p','/'+S.shMax,R,cy+24+q,2,S.tab?C.text:C.dim,'c');
  pic('hud_level_tray',L-27,cy-117,54,39);txt('p',S.level,L,cy-105,2,C.accent,'c',null);tus(R,cy-111,'TAB',S.tab);
  const hw=S.hearts<3?147:90,hx=L-(S.hearts<3?72:45);plaka(hx,cy+78,hw,30);canlar(hx+9,cy+83);if(S.hearts<3)txt('p','4:12',hx+hw-9,cy+86,2,C.text,'r');
  if(esya){plaka(R-30,cy+78,60,30);[6,9,12,15].forEach((q,i)=>rect(R-12+i*6,cy+100-q,3,q,C.text))}
}
function drawN2(){
  const L=600,R=1320,cy=966,y0=879,h=186;konsol();
  [0].forEach(i=>evrimKulak(798,y0-9));tepsi(L,y0,R-L,h);
  kureGolge(L,R,cy,y0,h);
  const xs=[750,852,954,1071],sy=y0+15;hucre(693,sy+3,51,C.rimHi,(a,b,n)=>pic('passive_icon',a,b,n,n,4.5));xs.forEach((x,i)=>{yetenek(i,x,sy);tus(x+48,y0-15,KEY[i],S.cd[i]<=0)});ayrac(1057,sy+9,78);hucre(1173,sy+3,51,C.rimHi,(a,b,n)=>pic('evcil',a+(n-IM.evcil.width)/2,b+(n-IM.evcil.height)/2,IM.evcil.width,IM.evcil.height));
  const gy=sy+99,gx=723;for(let i=0;i<3;i++)silahH(i,gx+i*51,gy);ayrac(gx+156,gy+3,42);for(let i=0;i<6;i++)esyaH(i,gx+168+i*51,gy);
  kemerXp(L,R,y0,h);
  kureCift(L,R,cy,true);
  status(960,y0-(S.evo?114:78));
}

const pasifH=(x,y)=>hucre(x,y,48,C.rimHi,(a,b,n)=>pic('passive_icon',a,b,n,n,6));
const evcilH=(x,y)=>hucre(x,y,48,C.rimHi,(a,b,n)=>pic('evcil',a+(n-IM.evcil.width)/2,b+(n-IM.evcil.height)/2,IM.evcil.width,IM.evcil.height));
function drawS1(){
  const w=516,x0=960-258,h=192,y0=870,cy=y0+15,sx=x0+18;xpStrip();for(let i=1;i<10;i++){g.fillStyle='rgba(20,13,8,.45)';g.fillRect(i*192,1071,3,9)}konsol();
  evrimKulak(sx+48,y0);tepsi(x0,y0,w,h);
  [0,1,2,3].forEach(i=>{const x=sx+i*102+(i===3?15:0);yetenek(i,x,cy);tus(x+48,cy+81,KEY[i],S.cd[i]<=0)});ayrac(sx+306,cy+9,78);
  pasifH(sx+432,cy);evcilH(sx+432,cy+48);
  const by=cy+113,bx=sx+96,bw=384,hr=S.hp/S.hpMax,sr=S.sh/S.shMax;
  nine('hud_dock_tray_side',sx,by,60,51,18,18);txt('p',S.level,sx+30,by+18,2,C.accent,'c',null);
  shape(HEART,sx+66,by+4,2,'#e6334a');shape(SHIELD,sx+66,by+28,2,shc());
  cubuk(bx,by,bw,27,hr,S.hpLag/S.hpMax,yesilR(hpCol(hr)),{a:`${Math.round(S.hp)} / ${S.hpMax}`});
  cubuk(bx,by+27,bw-57,24,sr,S.shLag/S.shMax,S.tab?RK.mavi:RK.gri,{a:`${Math.round(S.sh)} / ${S.shMax}`,off:!S.tab,cx:bx+bw/2});
  plaka(bx+bw-54,by+27,54,24,S.tab);if(!S.tab){g.fillStyle='rgba(20,13,8,.45)';g.fillRect(bx+bw-51,by+30,48,18)}txt('m','TAB',bx+bw-26,by+(S.tab?30:31),2,S.tab?C.text:C.dim,'c');
  const hw=S.hearts<3?147:90,hx=x0+w-18-hw;plaka(hx,y0-15,hw,30);canlar(hx+9,y0-10);if(S.hearts<3)txt('p','4:12',hx+hw-9,y0-7,2,C.text,'r');
  status(960,y0-(S.evo?102:78));
}
function drawS2(){
  const L=609,R=1311,cy=966,h=132,y0=1065-h,sy=y0+15,x0=720;konsol();
  evrimKulak(x0+48,y0-9);tepsiK(L,y0,R-L,h);kureGolge(L,R,cy,y0,h);
  [0,1,2,3].forEach(i=>{const x=x0+i*102+(i===3?15:0);yetenek(i,x,sy);tus(x+48,y0-15,KEY[i],S.cd[i]<=0)});ayrac(x0+306,sy+9,78);
  pasifH(x0+429,sy);evcilH(x0+429,sy+48);
  kemerXp(L,R,y0,h);kureCift(L,R,cy,false);
  status(960,y0-(S.evo?114:78));
}

const V={simdi:null,S1:drawS1,S2:drawS2,N1:drawN1,N2:drawN2,A:()=>drawA(false),A2:()=>drawA(1),A3:()=>drawA(2),B:drawB,C:drawC,D:drawD};
function frame(ctx,v){g=ctx;g.imageSmoothingEnabled=false;hot=[];g.drawImage(v==='simdi'?IM.simdi:S.drawer?IM.seviye:IM.taban,0,0);if(V[v])V[v]();if(v==='B'||v==='C'||v==='A'){}return hot}
function cast(i){if(S.cd[i]>0)return;S.cd[i]=S.cdMax[i];S.swing[i]=1}
let nextHit=.6;
function tick(dt){S.t+=dt;S.shop=(S.shop-dt+180)%180;
  for(let i=0;i<4;i++){if(S.cd[i]>0){S.cd[i]-=dt;if(S.cd[i]<=0){S.cd[i]=0;S.flash[i]=.4;S.swing[i]=.5}}S.flash[i]=Math.max(0,S.flash[i]-dt*1.6);S.swing[i]=Math.max(0,S.swing[i]-dt*1.8)}
  if(S.war){nextHit-=dt;if(nextHit<=0){nextHit=.5+Math.random()*1.1;let d=6+Math.random()*16;if(S.tab){const q=Math.min(S.sh,d);S.sh-=q;d-=q}S.hp-=d;const fl=S.low?14:S.hpMax*.28;if(S.hp<fl){S.hp=S.low?26:S.hpMax*.8;if(!S.low)S.sh=S.shMax}}if(Math.random()<dt*.55)cast(Math.floor(Math.random()*4));S.xp+=dt*.012;if(S.xp>=1){S.xp=0;S.level++}}
  S.sh=Math.min(S.shMax,S.sh+dt*(S.tab?5:1.5));S.hp=Math.min(S.low?30:S.hpMax,S.hp+dt*2.2);
  const L=(a,b)=>a>b?Math.max(b,a-dt*Math.max(22,(a-b)*2.2)):b;S.hpLag=L(S.hpLag,S.hp);S.shLag=L(S.shLag,S.sh)}
function kadro(ctx){g=ctx;g.imageSmoothingEnabled=false;g.fillStyle='#24493f';g.fillRect(0,0,g.canvas.width,g.canvas.height);const W=KAR.map((_,i)=>silMask(i,S.on?1:0).w*2),gap=(g.canvas.width-W.reduce((a,b)=>a+b,0))/(W.length+1);let x=gap;KAR.forEach((n,i)=>{const r=.92-.055*i;siluet(i,x+W[i]/2,186,r,'#c3222e',2);txt('m',n,x+W[i]/2,200,1,C.text,'c');x+=W[i]+gap})}
