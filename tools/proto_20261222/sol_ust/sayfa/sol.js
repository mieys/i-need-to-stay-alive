const C={out:'#20150d',rim:'#6a4a30',rimHi:'#86623f',rimLo:'#4b3320',stripe:'#342316',plate:'#3e2b1c',well:'#1a110a',deep:'#140e09',text:'#f3e6cc',dim:'#c4b090',price:'#f6d27e',accent:'#f0c070',accentDk:'#6a4416',shard:'#ff8e2e',soul:'#f2c4ff',evo:'#8a5fd0',tan:'#ad8550',rope:'#c79a5e',ropeLo:'#7d5a34'};
const IM={},IMG=['simdi.webp','taban.webp','seviye.webp','kar_taban.webp','kar_simdi.webp',...['font_m','font_p','altin','parca','ruh','sandik','sandik_elit','hud_icon_bag','terazi','damar','hud_dock_tray_side','hud_console_plate','hud_console_plate_pressed','hud_console_well'].map(n=>n+'.png')];
const load=()=>Promise.all(IMG.map(n=>new Promise((ok,no)=>{const i=new Image();i.onload=()=>{IM[n.split('.')[0]]=i;ok()};i.onerror=()=>no(n);i.src='img/'+n})));
const S={t:0,gold:1240,goldS:1240,shard:3,soul:4,soulS:4,chest:0,elite:0,shop:104,kg:null,pop:null,yil:[],bas:{},canta:0,hop:0,ac:0,kar:false,drawer:false,tam:false,oto:true};
const NEDEN=[[2,'3. dakika'],[2,'4. dakika'],[5,'Kademe 1'],[25,'Başarım']];
let g,ni=0;
const R=Math.round,cl=(v,a=0,b=1)=>Math.max(a,Math.min(b,v)),p3=v=>R(v/3)*3;
function rect(x,y,w,h,c){g.fillStyle=c;g.fillRect(R(x),R(y),R(w),R(h))}
function cut(x,y,w,h,c,p=3){rect(x+p,y,w-2*p,h,c);rect(x,y+p,w,h-2*p,c)}
function mix(a,b,t){const p=h=>[1,3,5].map(i=>parseInt(h.substr(i,2),16)),A=p(a),B=p(b);return'#'+A.map((v,i)=>R(v+(B[i]-v)*t).toString(16).padStart(2,'0')).join('')}
const tint={};
function atlas(f,c){const k=f+c;if(!tint[k]){const s=IM['font_'+f],o=document.createElement('canvas');o.width=s.width;o.height=s.height;const x=o.getContext('2d');x.drawImage(s,0,0);x.globalCompositeOperation='source-in';x.fillStyle=c;x.fillRect(0,0,o.width,o.height);tint[k]=o}return tint[k]}
function tw(f,s,k){let w=0;for(const c of String(s))w+=(FONT[f].g[c]||FONT[f].g[' '])[1];return w*k}
function txt(f,s,x,y,k,c,al='l',ol=C.out){s=String(s);const F=FONT[f],w=tw(f,s,k);x=R(al==='c'?x-(w-k)/2:al==='r'?x-w+k:x);y=R(y-F.cap[0]*k);
  const put=(a,dx,dy)=>{let q=x+dx;for(const ch of s){const m=F.g[ch]||F.g[' '];g.drawImage(a,m[0],0,m[1],F.h,q,y+dy,m[1]*k,F.h*k);q+=m[1]*k}};
  if(ol){const a=atlas(f,ol),e=Math.min(k,3);for(const[dx,dy]of[[-e,0],[e,0],[0,-e],[0,e],[-e,-e],[e,-e],[-e,e],[e,e]])put(a,dx,dy)}put(atlas(f,c),0,0);return w}
const boya={};
function sprite(n,koyu=0){if(!koyu)return IM[n];const k=n+koyu;if(!boya[k]){const s=IM[n],o=document.createElement('canvas');o.width=s.width;o.height=s.height;const x=o.getContext('2d');x.drawImage(s,0,0);x.globalCompositeOperation='source-atop';x.fillStyle=`rgba(24,16,10,${koyu})`;x.fillRect(0,0,o.width,o.height);boya[k]=o}return boya[k]}
function pic(n,cx,cy,k=1,koyu=0){const i=sprite(n,koyu);g.drawImage(i,R(cx-i.width*k/2),R(cy-i.height*k/2),i.width*k,i.height*k)}
function grain(x,y,w,h){g.save();g.beginPath();g.rect(x,y,w,h);g.clip();const d=IM.damar;for(let i=x;i<x+w;i+=d.width)for(let j=y;j<y+h;j+=d.height)g.drawImage(d,i,j);g.restore()}
function nine(n,x,y,w,h,l,t=l){const i=IM[n],W=i.width,H=i.height,X=[0,l,W-l,W],Y=[0,t,H-t,H],DX=[x,x+l,x+w-l,x+w],DY=[y,y+t,y+h-t,y+h];for(let a=0;a<3;a++)for(let c=0;c<3;c++){const sw=X[a+1]-X[a],sh=Y[c+1]-Y[c],dw=DX[a+1]-DX[a],dh=DY[c+1]-DY[c];if(sw>0&&sh>0&&dw>0&&dh>0)g.drawImage(i,X[a],Y[c],sw,sh,DX[a],DY[c],dw,dh)}}
function tepsi(x,y,w,h){nine('hud_dock_tray_side',x,y,w,h,18);grain(x+12,y+12,w-24,h-24)}
function plaka(x,y,w,h,on=true){nine(on?'hud_console_plate':'hud_console_plate_pressed',x,y,w,h,9)}
function kuyu(x,y,w,h){nine('hud_console_well',x,y,w,h,9)}
function tus(cx,y,s,on=true,bas=0){const w=Math.max(30,Math.ceil((tw('m',s,2)+15)/3)*3),x=R(cx-w/2),d=bas>0;plaka(x,y,w,30,on&&!d);if(!on){g.fillStyle='rgba(20,13,8,.45)';g.fillRect(x+3,y+3,w-6,24)}txt('m',s,x+w/2+1,y+(on&&!d?7:10),2,on?C.text:C.dim,'c')}
function hucre(x,y,s,edge,draw,fill=C.deep){cut(x,y,s,s,C.out);const hi=mix(edge,'#ffe2b0',.28),lo=mix(edge,'#1a0f08',.38);cut(x+3,y+3,s-6,s-6,edge);rect(x+6,y+3,s-12,3,hi);rect(x+3,y+6,3,s-12,hi);rect(x+6,y+s-6,s-12,3,lo);rect(x+s-6,y+6,3,s-12,lo);rect(x+6,y+6,s-12,s-12,fill);if(draw)draw(x+6,y+6,s-12);g.fillStyle='rgba(0,0,0,.34)';g.fillRect(x+6,y+6,s-12,3);g.fillStyle='rgba(0,0,0,.2)';g.fillRect(x+6,y+9,3,s-15)}
const sure=()=>{const s=Math.ceil(S.shop);return`${Math.floor(s/60)}:${String(s%60).padStart(2,'0')}`},hazir=()=>S.shop<=0,nabiz=()=>Math.sin(S.t*5.6)*.5+.5,zipla=()=>hazir()?p3(Math.max(0,Math.sin(S.t*4.2))*5):0;
const say=(n,v,x,cy,c,k=2,dim=true)=>{const i=IM[n],o=dim&&!v;pic(n,x+i.width/2,cy,1,o?.5:0);return i.width+6+txt('p',v,x+i.width+6,cy-(k===3?10:7),k,o?C.dim:c)};
function arti(x,y,al='l'){const q=S.pop;if(!q)return;const a=q.t<.9?1:cl(1-(q.t-.9)/.4);g.globalAlpha=a;txt('p','+'+q.n,x,y-p3(cl(q.t/.25)*6),2,C.price,al);g.globalAlpha=1}
let hot=[];
const O=20;

/* A: yetenek kutusu dili */
function drawA(){const x=O,y=O;tepsi(x,y,429,126);
  const a=x+18,b=x+102,cy=y+15;
  hucre(a,cy,78,S.canta>0?C.soul:C.tan,(i,j,n)=>pic('hud_icon_bag',i+n/2,j+n/2-3,2));tus(a+39,cy+63,'I',true,S.bas.I);
  const h=hazir();hucre(b,cy,78,h?mix(C.tan,'#ffe9b0',.35+.4*nabiz()):C.rimLo,(i,j,n)=>{g.save();g.beginPath();g.rect(i,j,n,n);g.clip();pic('terazi',i+n/2,j+n/2-6-zipla(),3);if(!h){g.fillStyle='rgba(16,10,6,.42)';g.fillRect(i,j,n,n);const q=p3(n*S.shop/180);g.fillStyle='rgba(16,10,6,.42)';g.fillRect(i,j,n,q);if(q>0&&q<n)rect(i,j+q-3,n,3,'rgba(243,230,204,.5)');}g.restore()});if(h)tus(b+39,cy+63,'B',true,S.bas.B);else{plaka(b+9,cy+63,60,30);txt('p',sure(),b+39,cy+71,2,C.text,'c')}
  hot.push(['I',a,cy,78,93],['B',b,cy,78,93]);
  rect(x+189,y+21,3,84,C.out);g.fillStyle='rgba(134,98,63,.6)';g.fillRect(x+192,y+21,3,84);
  const w=x+204;kuyu(w,cy,207,51);pic('altin',w+27,cy+25,2);txt('p',R(S.goldS),w+51,cy+15,3,C.price);arti(w+198,cy+18,'r');
  const r=cy+54;kuyu(w,r,75,39);say('parca',S.shard,w+6,r+19,C.shard);kuyu(w+78,r,63,39);say('sandik',S.chest,w+84,r+19,C.price);kuyu(w+144,r,63,39);say('sandik_elit',S.elite,w+150,r+19,C.soul)}

/* B: cercevesiz */
function drawB(){const x=O+3,y=O;
  g.save();g.scale(1,.3);const gr=g.createRadialGradient(0,0,0,0,0,560);gr.addColorStop(0,'rgba(20,13,8,.6)');gr.addColorStop(.45,'rgba(20,13,8,.42)');gr.addColorStop(1,'rgba(20,13,8,0)');g.fillStyle=gr;g.fillRect(0,0,560,560);g.restore();
  pic('altin',x+16,y+18,2);const w=txt('p',R(S.goldS),x+42,y+8,3,C.price);arti(x+48+w,y+11);
  let q=x+Math.max(189,w+72);q+=say('parca',S.shard,q,y+18,C.shard)+12;q+=say('sandik',S.chest,q,y+18,C.price)+12;say('sandik_elit',S.elite,q,y+18,C.soul);
  const r=y+60,h=hazir();pic('hud_icon_bag',x+16,r,1);tus(x+57,r-15,'I',true,S.bas.I);
  const s=x+99;pic('terazi',s+16,r-zipla(),2,h?0:.35);
  if(h){txt('m','Dükkan',s+42,r-10,2,mix(C.accent,'#fff4d8',nabiz()*.7));tus(s+42+tw('m','Dükkan',2)+24,r-15,'B',true,S.bas.B)}
  else{const bw=132,f=p3((bw-6)*(1-S.shop/180));cut(s+42,r-6,bw,12,C.out);rect(s+45,r-3,bw-6,6,C.deep);rect(s+45,r-3,f,6,C.accent);rect(s+45,r-3,f,3,'#ffe2a0');txt('p',sure(),s+42+bw+12,r-7,2,C.dim)}
  if(S.canta>0){g.globalAlpha=cl(S.canta);pic('ruh',x+16,r-3,1);g.globalAlpha=1}
  hot.push(['I',x,r-18,78,36],['B',s,r-18,200,36])}

/* C: raf */
const RX=O+3,RY=93,RW=462,YER=[48,120,192,264,336,408];
function ip(x,y,h){rect(x-3,y,9,h,C.out);for(let i=0;i<h;i+=3)rect(x,y+i,3,3,(i/3)%2?C.rope:C.ropeLo)}
function tahta(x,y,w){cut(x,y,w,18,C.out);rect(x+3,y+3,w-6,12,C.rim);rect(x+3,y+3,w-6,3,C.rimHi);rect(x+3,y+12,w-6,3,C.rimLo);grain(x+3,y+6,w-6,6)}
function etiket(cx,s,c,o={}){const f=o.f||'p',w=Math.max(39,Math.ceil((tw(f,s,2)+18)/6)*6),x=R(cx-w/2),y=RY+24;ip(cx-1,RY+15,12);if(o.altin){cut(x,y,w,30,C.out);rect(x+3,y+3,w-6,24,mix(C.accent,'#fff0c4',nabiz()*.6));rect(x+3,y+24,w-6,3,'#b07a34');txt(f,s,cx,y+(f==='m'?7:8),2,C.accentDk,'c',null)}else{plaka(x,y,w,30);txt(f,s,cx,y+(f==='m'?7:8),2,c,'c')}}
function dik(n,cx,k,koyu=0,dy=0,oran=1){const i=IM[n],w=i.width*k,h=i.height*k,x=R(cx-w/2),y=RY+3-h-dy;g.fillStyle='rgba(20,13,8,.35)';g.fillRect(x+6,RY,w-12,3);if(oran<1){g.drawImage(sprite(n,.62),x,y,w,h);const c=Math.floor(i.height*oran);if(c>0)g.drawImage(i,0,i.height-c,i.width,c,x,y+(i.height-c)*k,w,c*k)}else g.drawImage(sprite(n,koyu),x,y,w,h)}
function drawC(){const h=hazir(),X=i=>RX+YER[i];
  ip(RX+9,0,RY);ip(RX+RW-12,0,RY);tahta(RX,RY,RW);
  dik('hud_icon_bag',X(0),2);etiket(X(0),'I',C.text,{f:'m'});
  dik('terazi',X(1),4,0,zipla()-6,h?1:1-S.shop/180);h?etiket(X(1),'B',C.text,{f:'m',altin:1}):etiket(X(1),sure(),C.dim);
  const n=S.goldS<300?1:S.goldS<1000?2:3;[[0,0],[-15,0],[12,0]].slice(0,n).reverse().forEach(([d],i)=>{dik('altin',X(2)+d+(n===3?0:0),2,0,0)});if(n===3)dik('altin',X(2)-1,2,0,24);
  etiket(X(2),R(S.goldS),C.price);
  dik('parca',X(3),2,S.shard?0:.55,-9);etiket(X(3),S.shard,C.shard);
  dik('sandik',X(4),2,S.chest?0:.55,h&&S.chest?zipla():0);etiket(X(4),S.chest,S.chest?C.price:C.dim);
  dik('sandik_elit',X(5),2,S.elite?0:.55,h&&S.elite?zipla():0);etiket(X(5),S.elite,S.elite?C.soul:C.dim);
  if(S.pop)arti(X(2),RY-72,'c');
  hot.push(['I',X(0)-34,24,68,126],['B',X(1)-34,24,68,126])}

/* D: madalyon */
const MX=O+60,MY=O+60,MN=40;
function rows(n){const r=n/2,o=[];for(let i=0;i<n;i++){const d=i+.5-r;o.push(Math.max(1,R(Math.sqrt(r*r-d*d))))}return o}
function disk(cx,cy,n,c){const Q=rows(n),y0=cy-n*1.5;g.fillStyle=c;Q.forEach((h,i)=>g.fillRect(R(cx-h*3),R(y0+i*3),h*6,3))}
function halka(cx,cy,n1,n2,oran,c,hi){for(let j=0;j<n1;j++)for(let i=0;i<n1;i++){const dx=i+.5-n1/2,dy=j+.5-n1/2,d=Math.hypot(dx,dy);if(d>n1/2||d<=n2/2)continue;let a=Math.atan2(dx,-dy)/(Math.PI*2);if(a<0)a+=1;if(a<oran)rect(cx+(i-n1/2)*3,cy+(j-n1/2)*3,3,3,d>n1/2-1.2?hi:c)}}
function drawD(){const h=hazir();
  tepsi(MX-6,O+54,312,66);tepsi(MX-6,O+3,351,66);
  const w=MX+69;pic('altin',w+18,O+36,2);const gw=txt('p',R(S.goldS),w+42,O+26,3,C.price);arti(w+48+gw,O+29);
  const cx=MX+246;plaka(cx,O+15,84,42,!(S.bas.I>0));pic('hud_icon_bag',cx+24,O+35,1);txt('m','I',cx+61,O+26,2,C.text,'c');if(S.canta>0){g.globalAlpha=cl(S.canta);pic('ruh',cx+24,O+35,1);g.globalAlpha=1}
  let q=w+3;const r=O+90;q+=say('parca',S.shard,q,r,C.shard)+12;q+=say('sandik',S.chest,q,r,C.price)+12;say('sandik_elit',S.elite,q,r,C.soul);
  if(h){g.globalAlpha=.25+.35*nabiz();disk(MX,MY,MN+4,C.accent);g.globalAlpha=1}
  disk(MX,MY,MN,C.out);disk(MX,MY,MN-2,C.rim);halka(MX,MY,MN-2,MN-4,.5,C.rimHi,C.rimHi);disk(MX,MY,MN-4,C.out);disk(MX,MY,MN-5,C.deep);
  halka(MX,MY,MN-5,MN-10,h?1:1-S.shop/180,h?mix(C.accent,'#fff0c4',nabiz()*.6):C.accent,h?'#fff0c4':'#ffe2a0');
  disk(MX,MY,MN-10,C.out);disk(MX,MY,MN-12,h?'#5a3b22':C.stripe);pic('terazi',MX,MY-3-zipla(),3,h?0:.35);
  if(h)tus(MX,MY+42,'B',true,S.bas.B);else{plaka(MX-33,MY+42,66,30);txt('p',sure(),MX,MY+50,2,C.text,'c')}
  hot.push(['B',O,O,120,132],['I',cx,O+15,84,42])}

/* ruh kiymigi: 4 gosterim, hepsi her panele takilir */
const PN={A:{r:[O,O,429,126],kx:O+24,canta:[O+57,O+48],yan:[O+429,O,126],tas:[O+192,O+6]},B:{r:[O,O,400,81],kx:O,canta:[O+19,O+60],yan:[O+402,O-3,84],tas:[O+392,O+60]},C:{r:[O,0,468,150],kx:O+3,canta:[RX+48,64],yan:null,tas:[RX+RW-9,RY+9]},D:{r:[O,O,405,120],kx:MX+72,canta:[MX+270,O+35],yan:[MX+345,O+3,66],tas:[MX+306,O+90]}};
const TUT=3.4,GIR=.24,CIK=.3;
const acik=()=>{const k=S.kg;if(!k)return 0;const e=t=>1-Math.pow(1-cl(t),3);return k.t<GIR?e(k.t/GIR):k.t>TUT?1-e((k.t-TUT)/CIK):1};
function parla(cx,cy,r,a){const q=g.createRadialGradient(cx,cy,2,cx,cy,r);q.addColorStop(0,`rgba(196,120,255,${.75*a})`);q.addColorStop(1,'rgba(150,70,230,0)');g.fillStyle=q;g.fillRect(cx-r,cy-r,2*r,2*r)}
function kulak(v){const k=S.kg,a=acik();if(!a)return;const ay=v==='B'||v==='C',P=PN[v],[,y,,h]=P.r,alt=y+h,s='+'+k.n,w=Math.ceil((51+tw('p',s,2)+12+tw('m',k.neden,2)+21)/6)*6,H=48,yy=alt-(ay?0:12)-p3(H*(1-a))+(ay?6:0);
  g.save();g.beginPath();g.rect(0,ay?alt+3:alt-9,900,H+60);g.clip();
  cut(P.kx,yy,w,H+(ay?-6:6),C.out);cut(P.kx+3,yy+3,w-6,H-(ay?12:0),C.evo);rect(P.kx+6,yy+6,w-12,H-(ay?18:6),'#24162f');
  const cy=yy+(ay?21:33);parla(P.kx+27,cy,27,a*(k.t<1?1:.5));pic('ruh',P.kx+27,cy,1);const q=txt('p',s,P.kx+48,cy-7,2,C.soul);txt('m',k.neden,P.kx+48+q+12,cy-10,2,C.dim);g.restore()}
function suzul(v){const[hx,hy]=PN[v].canta;for(const y of S.yil){const t=cl(y.t/y.s);if(y.t<0||t>=1)continue;const e=t*t*(3-2*t),x=y.x+(hx-y.x)*e+Math.sin(t*Math.PI)*y.d,z=y.y+(hy-y.y)*e-Math.sin(t*Math.PI)*70;for(let i=3;i>0;i--){const te=cl(t-i*.03),ee=te*te*(3-2*te);g.globalAlpha=.28-.06*i;rect(p3(y.x+(hx-y.x)*ee+Math.sin(te*Math.PI)*y.d)-3,p3(y.y+(hy-y.y)*ee-Math.sin(te*Math.PI)*70)-3,6,6,'#c478ff')}g.globalAlpha=1;parla(x,z,24,.8);pic('ruh',x,z,1)}
  if(S.canta>0){const a=cl(S.canta/.4);parla(hx,hy,54,a*.9);g.globalAlpha=a;txt('p','+'+S.kgSon,Math.max(hx,36),hy+(v==='A'||v==='C'?-12:v==='D'?33:24)-p3((1.6-S.canta)*6),v==='A'||v==='C'?3:2,C.soul,'c');g.globalAlpha=1}}
function konuk(v){const k=S.kg,a=acik();if(!a)return;const s='+'+k.n;
  if(v==='C'){const x=RX+RW-6,w=81,u=p3(w*a);g.save();g.beginPath();g.rect(x,0,200,300);g.clip();tahta(x-w+u-6,RY,w+6);g.restore();if(a<1&&k.t<GIR)return;const cx=x+39,d=k.t<TUT?cl((k.t-GIR)/.3):1,z=k.t<TUT?(1-d*d)*-95:-p3((k.t-TUT)/CIK*60);g.globalAlpha=k.t>TUT?a:1;parla(cx,RY-21+z,45,.7*a);dik('ruh',cx,2,0,-z);if(d>=1&&k.t<TUT)etiket(cx,s,C.soul);g.globalAlpha=1;return}
  const[x,y,h]=PN[v].yan,w=78,u=p3(w*a);g.save();g.beginPath();g.rect(x-9,0,300,300);g.clip();const X=x-9-w+u;
  if(v!=='B')tepsi(X-18,y,w+27,h);else{cut(X,y,w,h,'rgba(20,13,8,.6)')}
  const cx=X+(v==='B'?w/2:w/2+3),buyuk=h>100,b=k.t<1?p3(Math.abs(Math.sin(k.t*6))*(1-k.t)*12):0;parla(cx,y+(buyuk?48:h*.36),39,.7*a);pic('ruh',cx,y+(buyuk?48:h*.36)-b,buyuk?2:1);txt('p',s,cx,y+(buyuk?84:h-27),2,C.soul,'c');g.restore()}
function tas(v){const k=S.kg,a=acik(),[x,y]=PN[v].tas;if(a){const w=48+tw('p','+'+(k?k.n:0),2);cut(x,y-15,p3(w*a),30,C.out);rect(x,y-12,Math.max(0,p3(w*a)-3),24,'#24162f');if(a>.9)txt('p','+'+k.n,x+30,y-7,2,C.soul)}
  disk(x,y,14,C.out);disk(x,y,12,a?C.evo:C.rim);disk(x,y,10,C.deep);if(a)parla(x,y,45,a*(.6+.4*nabiz()));pic('ruh',x,y,1,a?0:.6)}
const KG={kulak:['Kulak',kulak,0],suzul:['Süzülen',suzul,1],konuk:['Konuk',konuk,0],tas:['Taş',tas,1]};
const V={A:drawA,B:drawB,C:drawC,D:drawD},VK={A:'kulak',B:'suzul',C:'konuk',D:'tas'};
function frame(ctx,v,kg){g=ctx;g.imageSmoothingEnabled=false;hot=[];g.drawImage(v==='simdi'?(S.kar?IM.kar_simdi:IM.simdi):S.kar?IM.kar_taban:S.drawer?IM.seviye:IM.taban,0,0);if(v==='simdi')return hot;const k=KG[kg||VK[v]];if(!k[2])k[1](v);V[v]();if(k[2])k[1](v);return hot}

function kiymik(i){const[n,t]=NEDEN[i==null?ni++%NEDEN.length:i];S.soul+=n;S.kg={n,neden:t,t:0};S.kgSon=n;const c=Math.min(7,2+Math.floor(n/3));S.yil=[];for(let j=0;j<c;j++)S.yil.push({t:-j*.09,s:.95,x:960+(j%3-1)*24,y:520-(j%2)*18,d:(j%2?1:-1)*(30+j*9)});S.cg=.95}
function altin(){const n=15+Math.floor(Math.random()*60);S.gold+=n;S.pop={n,t:0}}
function sandik(){if(Math.random()<.35)S.elite++;else S.chest++}
function dukkan(){if(!hazir())return;S.shop=180;S.chest=S.elite=0;S.gold=Math.max(120,S.gold-600)}
function bas(k){S.bas[k]=.16;if(k==='B')dukkan()}
let ot=1.2,og=2.5;
function tick(dt){S.t+=dt;if(S.shop>0)S.shop=Math.max(0,S.shop-dt*(S.oto?6:1));S.goldS+=(S.gold-S.goldS)*Math.min(1,dt*7);if(Math.abs(S.gold-S.goldS)<1)S.goldS=S.gold;
  if(S.kg){S.kg.t+=dt;if(S.kg.t>TUT+CIK)S.kg=null}if(S.pop){S.pop.t+=dt;if(S.pop.t>1.3)S.pop=null}
  S.canta=Math.max(0,S.canta-dt);let v=false;for(const y of S.yil){const b=y.t<y.s;y.t+=dt;if(b&&y.t>=y.s)v=true}if(v)S.canta=1.6;S.yil=S.yil.filter(y=>y.t<y.s);
  for(const k in S.bas)S.bas[k]=Math.max(0,S.bas[k]-dt);
  if(S.oto){ot-=dt;if(ot<=0){ot=6.5;kiymik()}og-=dt;if(og<=0){og=3.4;altin();if(Math.random()<.3)sandik()}}}
