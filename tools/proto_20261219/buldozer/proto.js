const S=2,VW=730,VH=411,MW=1920,MH=1080,BG=4/3;
const cv=document.getElementById('c'),g=cv.getContext('2d');g.imageSmoothingEnabled=false;
const AYAR={ // ad, en az, en çok, adım, birim
 hiz:['Hız',120,300,5,''],donus:['Dönüş hızı',60,360,5,'°/sn'],tutus:['Yol tutuşu (az = çok kayar)',0.8,10,0.2,''],
 direksiyon:['Direksiyon tepkisi',1,14,0.5,''],savrulma:['Yığının savrulması',0.3,2.5,0.1,''],sure:['Süre',1.5,7,0.5,' sn'],kapasite:['Yığın kapasitesi',6,30,1,'']};
const HAZIR={kivrak:{hiz:200,donus:210,tutus:6,direksiyon:10,savrulma:.8,sure:3.5,kapasite:16},
 araba:{hiz:200,donus:135,tutus:2.6,direksiyon:5,savrulma:1.2,sure:4,kapasite:16},
 kamyon:{hiz:180,donus:95,tutus:1.8,direksiyon:3,savrulma:1.8,sure:5,kapasite:24}};
let A={...HAZIR.araba};
const TUR={slime:{f:64,n:8,o:.766,oy:-4.9,hiz:38,r:7,can:60,kg:1},goblin:{f:64,n:6,o:.946,oy:-12,hiz:49,r:7,can:80,kg:1},
 iskelet:{f:64,n:6,o:1.041,oy:-6.6,hiz:41,r:8,can:100,kg:1},ork:{f:64,n:6,o:1.183,oy:-7.5,hiz:45,r:10,can:190,kg:2},agac:{f:128,n:6,o:1.088,oy:-13.8,hiz:31,r:14,can:420,kg:4}};
const R={};let kalan=0;
function yukle(ad){kalan++;const i=new Image();i.onload=()=>{R[ad]=i;if(!--kalan)hazir()};i.src='sprites/'+ad+'.png?2'}
['zemin','bram_run','bram_idle','bram_strike','bram_power',...Object.keys(TUR)].forEach(yukle);

const rnd=(a,b)=>a+Math.random()*(b-a),sar=a=>Math.atan2(Math.sin(a),Math.cos(a)),cl=(v,a,b)=>Math.max(a,Math.min(b,v));
function engel(x,y){if(x>937&&x<1100&&y>335&&y<400)return true;const r=ENGEL[y/8|0];return !r||r[x/8|0]!=='0'}
let B,Y,P,IZ,HALKA,YAZI,sars,don,zaman,dogum,tus={},beyaz=document.createElement('canvas');
beyaz.width=beyaz.height=128;

function sifirla(){
 B={x:800,y:520,vx:0,vy:0,bas:0,w:0,yon:'right',mod:'yuru',t:0,yigin:[],psi:0,psiv:0,bek:0,kare:0,savT:0};
 Y=[];P=[];IZ=[];HALKA=[];YAZI=[];sars=0;don=0;zaman=0;dogum=0;for(let i=0;i<110;i++)dogur(true)}
function dogur(ilk){for(let k=0;k<40;k++){const x=rnd(420,1700),y=rnd(40,730);
  const d=Math.hypot(x-B.x,y-B.y);if(engel(x,y)||d<(ilk?110:330))continue;
  const z=Math.random(),t=z<.34?'slime':z<.62?'goblin':z<.85?'iskelet':z<.965?'ork':'agac',T=TUR[t];
  Y.push({t,T,x,y,vx:0,vy:0,z:0,vz:0,can:T.can,d:'serbest',s:0,vur:0,kare:rnd(0,6),satir:0,hiz:T.hiz*rnd(.85,1.15),slot:null});return}}
function hasar(e,h,buyuk){e.can-=h;e.vur=.12;if(buyuk||h>=20&&h<40)YAZI.push({x:e.x+rnd(-6,6),y:e.y-26-e.z,t:0,s:String(Math.round(h)),b:buyuk})}
function topak(x,y,n,vx,vy,renk){for(let i=0;i<n;i++)P.push({x:x+rnd(-5,5),y:y+rnd(-3,3),z:rnd(0,4),vx:vx+rnd(-45,45),vy:vy+rnd(-30,30),vz:rnd(30,110),t:0,o:rnd(.3,.65),c:renk[Math.random()*renk.length|0],b:Math.random()<.3?2:1})}
const TOPRAK=['#5b3d28','#7a5435','#3f7d4a','#2f6a3d','#a67c4e'];

function girdi(){let x=0,y=0;if(tus.KeyA||tus.ArrowLeft)x--;if(tus.KeyD||tus.ArrowRight)x++;if(tus.KeyW||tus.ArrowUp)y--;if(tus.KeyS||tus.ArrowDown)y++;return x||y?Math.atan2(y,x):null}
const yonAd=a=>{const c=Math.cos(a),s=Math.sin(a);return Math.abs(c)>=Math.abs(s)*.9?(c>0?'right':'left'):(s>0?'down':'up')};
const SAT={down:0,left:1,right:2,up:3},ACI={down:Math.PI/2,up:-Math.PI/2,left:Math.PI,right:0};
const yiginKg=()=>B.yigin.reduce((a,e)=>a+e.T.kg,0);

function eBas(){if(B.mod==='kos'){if(B.t>.25)cak(false);return}
 if(B.mod!=='yuru'||B.bek>0)return;
 const i=girdi();B.bas=i===null?ACI[B.yon]:i;B.psi=B.bas;B.psiv=0;B.w=0;B.mod='kos';B.t=0;B.vx=Math.cos(B.bas)*90;B.vy=Math.sin(B.bas)*90;
 topak(B.x,B.y,12,-B.vx*.4,-B.vy*.4,TOPRAK)}
function birak(e,vx,vy,vz){B.yigin.splice(B.yigin.indexOf(e),1);e.d='hava';e.vx=vx;e.vy=vy;e.vz=vz;e.capt=0;e.vuranlar=new Set()}
function cak(duvar){B.mod='cak';B.t=0;B.duvar=duvar;B.vurdu=false;B.yon=yonAd(B.bas)}
function cakVur(){const n=B.yigin.length,k=yiginKg(),yc=52+Math.min(k,24)*2.6,h=(45+k*14)*(B.duvar?1.5:1);
 const cx=B.x+Math.cos(B.bas)*24,cy=B.y+Math.sin(B.bas)*18;
 let say=0;for(const e of [...B.yigin]){hasar(e,h,say++<4);const a=B.bas+rnd(-.9,.9)+(B.duvar?Math.PI:0),v=rnd(40,130)*(B.duvar?.5:1);birak(e,Math.cos(a)*v,Math.sin(a)*v,rnd(110,190));e.sersem=B.duvar?2:.7}
 for(const e of Y)if(e.d==='serbest'&&Math.hypot(e.x-cx,e.y-cy)<yc){const a=Math.atan2(e.y-cy,e.x-cx);hasar(e,h,true);e.d='hava';e.vx=Math.cos(a)*90;e.vy=Math.sin(a)*90;e.vz=rnd(70,130);e.sersem=.6;e.vuranlar=new Set()}
 HALKA.push({x:cx,y:cy,t:0,r:yc});topak(cx,cy,24+k*2,0,0,TOPRAK);sars=3+Math.min(k,20)*.3;don=.05+Math.min(k,20)*.003;
 if(n)YAZI.push({x:B.x,y:B.y-62,t:-.35,s:(B.duvar?'DUVARA ÇARPTI! ':'')+n+' yaratık',b:true,sari:true})}

function slotlar(){ // yığın: öndeki yarım daire, ağırlar ortada
 const s=[...B.yigin];let i=0,sira=0;while(i<s.length){const f=19+sira*11,kap=3+sira,bu=s.slice(i,i+kap);
  bu.forEach((e,j)=>{e.sf=f-Math.abs(j-(bu.length-1)/2)*2.6;e.ss=(j-(bu.length-1)/2)*13});i+=kap;sira++}}

function adim(dt){
 zaman+=dt;if(don>0){don-=dt;return}
 sars=Math.max(0,sars-dt*14);B.bek=Math.max(0,B.bek-dt);B.t+=dt;
 const gi=girdi();
 if(B.mod==='yuru'){const v=gi===null?0:86;B.vx=v&&Math.cos(gi)*v;B.vy=v&&Math.sin(gi)*v;if(v){B.yon=yonAd(gi);B.bas=gi}
  B.kare+=dt*(v?11:4);tasi(B,dt)}
 else if(B.mod==='kos'){
  const kg=yiginKg(),wm=A.donus*Math.PI/180/(1+kg*.018),fark=gi===null?0:sar(gi-B.bas);
  let hedef=0;if(gi!==null){let f=fark;if(Math.abs(Math.abs(f)-Math.PI)<.12)f=(B.w<0?-1:1)*Math.PI;hedef=cl(f*5,-wm,wm)}
  B.w+=(hedef-B.w)*(1-Math.exp(-A.direksiyon*dt));B.bas=sar(B.bas+B.w*dt);
  const c=Math.cos(B.bas),s=Math.sin(B.bas);let ileri=B.vx*c+B.vy*s,yan=-B.vx*s+B.vy*c;
  const vm=A.hiz*(1-Math.min(.25,kg*.008));ileri+=(vm-ileri)*(1-Math.exp(-3.2*dt));yan*=Math.exp(-A.tutus*dt);B.yan=yan;
  B.vx=c*ileri-s*yan;B.vy=s*ileri+c*yan;B.yon=yonAd(B.bas);B.kare+=dt*(9+ileri*.035);
  const kp=46/A.savrulma,kc=2*Math.sqrt(kp)*.5;B.psiv+=(kp*sar(B.bas-B.psi)-kc*B.psiv)*dt;B.psi=sar(B.psi+B.psiv*dt);
  if(Math.abs(yan)>26){IZ.push({x:B.x-s*5-c*3,y:B.y+c*4-s*2,t:0},{x:B.x+s*5-c*3,y:B.y-c*4-s*2,t:0});if(Math.random()<.6)topak(B.x,B.y,1,-s*yan*.9,c*yan*.9,TOPRAK)}
  if(Math.random()<.35)topak(B.x+c*12,B.y+s*9,1,B.vx*.3-s*rnd(-60,60),B.vy*.3+c*rnd(-60,60),TOPRAK);
  const ox=B.vx,oy=B.vy,cr=tasi(B,dt);
  if(cr){const v0=Math.hypot(ox,oy),v1=Math.hypot(B.vx,B.vy);if(v1<v0*.55&&B.t>.2){sars=5;cak(true)}}
  yiginGuncelle(dt);if(B.mod==='kos'&&B.t>=A.sure)cak(false)}
 else if(B.mod==='cak'){B.vx*=Math.exp(-9*dt);B.vy*=Math.exp(-9*dt);tasi(B,dt);if(!B.vurdu){yiginGuncelle(dt);if(B.t>.2){B.vurdu=true;cakVur()}}
  if(B.t>.52){B.mod='yuru';B.bek=.6}}
 yaratiklar(dt);
 for(const p of P){p.t+=dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt;p.vz-=420*dt;if(p.z<0){p.z=0;p.vz=0;p.vx*=.8;p.vy*=.8}}P=P.filter(p=>p.t<p.o);
 for(const i of IZ)i.t+=dt;IZ=IZ.filter(i=>i.t<2.2);for(const h of HALKA)h.t+=dt;HALKA=HALKA.filter(h=>h.t<.38);
 for(const y of YAZI){y.t+=dt;y.y-=14*dt}YAZI=YAZI.filter(y=>y.t<.75);
 dogum-=dt;if(Y.length<110&&dogum<=0){dogur(false);dogum=.07}}

function tasi(o,dt){let c=false;const nx=o.x+o.vx*dt,ny=o.y+o.vy*dt;if(!engel(nx+Math.sign(o.vx)*6,o.y))o.x=nx;else{o.vx=0;c=true}if(!engel(o.x,ny+Math.sign(o.vy)*4))o.y=ny;else{o.vy=0;c=true}return c}

function yiginGuncelle(dt){
 const c=Math.cos(B.psi),s=Math.sin(B.psi);let kg=yiginKg();slotlar();
 const erim=26+Math.sqrt(B.yigin.length)*9,mx=B.x+c*(erim*.62),my=B.y+s*(erim*.62),yr=erim*.62+4;
 if(B.mod==='kos')for(const e of Y){if(e.d!=='serbest')continue;const dx=e.x-mx,dy=(e.y-my)*1.15;if(dx*dx+dy*dy>(yr+e.T.r)**2)continue;
  const on=(e.x-B.x)*Math.cos(B.bas)+(e.y-B.y)*Math.sin(B.bas);if(on<-6)continue;
  hasar(e,14);topak(e.x,e.y-6,3,B.vx*.4,B.vy*.4,['#fff3cf','#ffd27a']);
  if(kg+e.T.kg<=A.kapasite){e.d='yigin';B.yigin.push(e);kg+=e.T.kg;sars=Math.max(sars,.8+e.T.kg*.4)}
  else{const yn=((e.x-B.x)*-s+(e.y-B.y)*c)>=0?1:-1;e.d='hava';e.vx=B.vx*.5-s*yn*150;e.vy=B.vy*.5+c*yn*150;e.vz=rnd(90,130);e.sersem=.5;e.vuranlar=new Set()}}
 slotlar();
 const lag=sar(B.bas-B.psi);B.savT-=dt;
 for(const e of B.yigin){const tx=B.x+c*e.sf-s*e.ss,ty=B.y+(s*e.sf+c*e.ss)*.9,k=1-Math.exp(-16*dt);e.vx=B.vx;e.vy=B.vy;
  const yx=e.x+B.vx*dt+(tx-e.x-B.vx*dt)*k,yy=e.y+B.vy*dt+(ty-e.y-B.vy*dt)*k;if(!engel(yx,e.y))e.x=yx;if(!engel(e.x,yy))e.y=yy;e.z=1.5+Math.abs(Math.sin(zaman*17+e.kare*3))*2.5;e.kare+=dt*14}
 if(Math.abs(lag)>.2&&B.savT<=0&&B.yigin.length&&B.mod==='kos'){ // dönüşün dışındaki yaratık savrulur
  const dis=-Math.sign(lag);let en=null,eb=-1e9;for(const e of B.yigin){const p=e.ss*dis+e.sf*.35-e.T.kg*3;if(p>eb){eb=p;en=e}}
  const g0=150+Math.abs(lag)*170;hasar(en,24);birak(en,B.vx*.65-s*dis*g0,B.vy*.65+c*dis*g0,rnd(95,140));en.sersem=.8;B.savT=cl(.3-Math.abs(lag)*.4,.09,.25)}}

function yaratiklar(dt){
 const G=new Map(),an=(x,y)=>(x/24|0)*1000+(y/24|0);for(const e of Y)if(e.d==='serbest'||e.d==='sersem'){const k=an(e.x,e.y);(G.get(k)||G.set(k,[]).get(k)).push(e)}
 const kom=(x,y,f)=>{for(let i=-1;i<2;i++)for(let j=-1;j<2;j++){const l=G.get(an(x+i*24,y+j*24));if(l)for(const o of l)f(o)}};
 for(const e of Y){e.vur=Math.max(0,e.vur-dt);
  if(e.d==='serbest'){const dx=B.x-e.x,dy=B.y-e.y,d=Math.hypot(dx,dy)||1;let vx=0,vy=0;if(d>20&&d<430){vx=dx/d*e.hiz;vy=dy/d*e.hiz}
   let ix=0,iy=0;kom(e.x,e.y,o=>{if(o===e)return;const ax=e.x-o.x,ay=e.y-o.y,m=e.T.r+o.T.r,q=ax*ax+ay*ay;if(q<m*m&&q>.01){const l=Math.sqrt(q);ix+=ax/l*(m-l);iy+=ay/l*(m-l)}});
   e.vx=vx+ix*7;e.vy=vy+iy*7;tasi(e,dt);e.kare+=dt*(vx||vy?8:3);if(vx||vy)e.satir={down:0,up:1,left:2,right:3}[yonAd(Math.atan2(dy,dx))]}
  else if(e.d==='hava'){e.x+=0;tasi(e,dt);e.z+=e.vz*dt;e.vz-=430*dt;
   if(e.z<16&&Math.hypot(e.vx,e.vy)>70)kom(e.x,e.y,o=>{if(o.d!=='serbest'||e.vuranlar.has(o)||Math.hypot(o.x-e.x,o.y-e.y)>e.T.r+o.T.r)return;e.vuranlar.add(o);hasar(o,20);o.d='hava';o.vx=e.vx*.6;o.vy=e.vy*.6;o.vz=70;o.sersem=.4;o.vuranlar=new Set([e])});
   if(e.z<=0){e.z=0;topak(e.x,e.y,3,0,0,TOPRAK);e.d='sersem';e.s=e.sersem||.5}}
  else if(e.d==='sersem'){e.s-=dt;e.vx*=Math.exp(-7*dt);e.vy*=Math.exp(-7*dt);tasi(e,dt);if(e.s<=0)e.d='serbest'}
  if(e.can<=0&&e.d!=='hava'&&e.d!=='yigin'){e.ol=true;topak(e.x,e.y-6,8,0,0,['#e8e2cf','#b9b09a','#7d7566'])}}
 Y=Y.filter(e=>!e.ol)}

function ciz(){
 const cx=cl(B.x-VW/2,0,MW-VW),cy=cl(B.y-12-VH/2,0,MH-VH),sx=sars?rnd(-sars,sars)*.5:0,sy=sars?rnd(-sars,sars)*.5:0;
 const kx=Math.round((cx+sx)*S)/S,ky=Math.round((cy+sy)*S)/S;
 g.setTransform(1,0,0,1,0,0);g.drawImage(R.zemin,kx*BG,ky*BG,VW*BG,VH*BG,0,0,cv.width,cv.height);
 g.setTransform(S,0,0,S,-kx*S,-ky*S);
 for(const i of IZ){g.globalAlpha=.5*(1-i.t/2.2);g.fillStyle='#3b2a1d';g.fillRect(Math.round(i.x),Math.round(i.y),2,2)}
 for(const h of HALKA){const k=h.t/.38,r=h.r*(1-(1-k)**3);g.globalAlpha=(1-k)*.9;halka(h.x,h.y,r,k<.5?'#fff0c4':'#e0a35a',k<.4?3:2);g.globalAlpha=(1-k)*.18;g.fillStyle='#ffdf9a';g.beginPath();g.ellipse(h.x,h.y,r,r*.72,0,0,7);g.fill()}
 g.globalAlpha=1;
 const L=[...Y,{bram:1,y:B.y}].sort((a,b)=>a.y-b.y);for(const e of L)e.bram?bramCiz():yaratikCiz(e);
 if(B.mod==='kos'){const n=B.yigin.length,r=30+Math.sqrt(n)*10;g.fillStyle='#fff3d2';for(let q=0;q<3;q++){const a0=B.psi,ak=r+q*4+((zaman*40)%4);g.globalAlpha=.75-q*.22;for(let a=-.62+q*.1;a<=.62-q*.1;a+=1/ak){g.fillRect(Math.round(B.x+Math.cos(a0+a)*ak),Math.round(B.y-8+Math.sin(a0+a)*ak*.85),1,1)}}}
 for(const p of P){g.globalAlpha=1-p.t/p.o*.6;g.fillStyle=p.c;g.fillRect(Math.round(p.x),Math.round(p.y-p.z),p.b,p.b)}g.globalAlpha=1;
 if(B.mod==='kos'){const w=34,k=1-B.t/A.sure;g.fillStyle='#1d130d';g.fillRect(B.x-w/2-1|0,B.y-52|0,w+2,5);g.fillStyle='#e8a544';g.fillRect(B.x-w/2|0,B.y-51|0,Math.max(0,w*k|0),3);if(B.yigin.length)yaz('x'+B.yigin.length,B.x,B.y-55,'#ffe3a0',1,16)}
 for(const y of YAZI)yaz(y.s,y.x,y.y,y.sari?'#ffd36b':y.b?'#ffffff':'#e8dcc0',Math.min(1,(0.75-y.t)*3),16)}
function yaz(s,x,y,c,a,b){g.globalAlpha=cl(a,0,1);g.font=b+'px m5';g.textAlign='center';g.fillStyle='#1a100a';x=Math.round(x);y=Math.round(y);for(const[i,j]of[[-1,0],[1,0],[0,1],[0,-1]])g.fillText(s,x+i,y+j);g.fillStyle=c;g.fillText(s,x,y);g.globalAlpha=1}
function halka(x,y,r,c,k){g.fillStyle=c;for(let a=0;a<6.283;a+=1.2/r)g.fillRect(Math.round(x+Math.cos(a)*r),Math.round(y+Math.sin(a)*r*.72),k,k)}
function golge(x,y,r){g.fillStyle='rgba(10,20,18,.35)';g.beginPath();g.ellipse(x,y,r,r*.36,0,0,7);g.fill()}
function bramCiz(){const o=.903;let ad='bram_idle',k=B.kare%4|0;if(B.mod==='kos'||B.vx||B.vy){ad='bram_run';k=B.kare%6|0}if(B.mod==='cak'){ad='bram_strike';k=B.t<.1?0:B.t<.2?1:B.t<.36?2:3}
 golge(B.x,B.y,9);g.drawImage(R[ad],k*48,SAT[B.yon]*48,48,48,Math.round((B.x-24*o)*2)/2,Math.round((B.y-41*o)*2)/2,48*o,48*o)}
function yaratikCiz(e){const T=e.T,w=T.f*T.o,k=(e.kare|0)%T.n;if(e.z>0)golge(e.x,e.y+4,T.r);const x=e.x-w/2,y=e.y-w/2+T.oy*T.o-e.z+6;
 let kay=R[e.t],sx=k*T.f,sy=e.satir*T.f;if(e.vur>.04){const q=beyaz.getContext('2d');q.globalCompositeOperation='source-over';q.clearRect(0,0,128,128);q.drawImage(kay,sx,sy,T.f,T.f,0,0,T.f,T.f);q.globalCompositeOperation='source-atop';q.fillStyle='rgba(255,248,232,.75)';q.fillRect(0,0,128,128);kay=beyaz;sx=sy=0}
 if(e.d==='hava'){const a=sar(Math.round((e.vx>0?1:-1)*(zaman*9+e.hiz))*Math.PI/4);g.save();g.translate(e.x,e.y-e.z);g.rotate(a);g.drawImage(kay,sx,sy,T.f,T.f,-w/2,-w/2+T.oy*T.o+6,w,w);g.restore()}
 else g.drawImage(kay,sx,sy,T.f,T.f,Math.round(x*2)/2,Math.round(y*2)/2,w,w);
 if(e.d==='sersem'&&e.s>.15){g.fillStyle='#ffe27a';for(let i=0;i<3;i++){const a=zaman*6+i*2.09;g.fillRect(Math.round(e.x+Math.cos(a)*8),Math.round(e.y-T.r*2.4-8+Math.sin(a)*3),2,2)}}}

const kutu=document.getElementById('ayar');
function arayuz(){kutu.innerHTML='';for(const k in AYAR){const[ad,a,b,s,br]=AYAR[k],l=document.createElement('label');l.innerHTML=`<span>${ad}</span><b>${A[k]}${br}</b><input type="range" min="${a}" max="${b}" step="${s}" value="${A[k]}">`;
  l.querySelector('input').oninput=e=>{A[k]=+e.target.value;l.querySelector('b').textContent=A[k]+br;sec()};kutu.append(l)}sec()}
function sec(){document.querySelectorAll('[data-p]').forEach(b=>b.classList.toggle('secili',JSON.stringify(HAZIR[b.dataset.p])===JSON.stringify(A)))}
document.querySelectorAll('[data-p]').forEach(b=>b.onclick=()=>{A={...HAZIR[b.dataset.p]};arayuz();b.blur()});
document.getElementById('sifir').onclick=e=>{sifirla();e.target.blur()};
document.getElementById('kopya').onclick=e=>{navigator.clipboard.writeText('Buldozer: '+Object.keys(A).map(k=>k+'='+A[k]).join(', '));e.target.textContent='Kopyalandı';setTimeout(()=>e.target.textContent='Ayarları kopyala',1200);e.target.blur()};
const OYUN=['KeyW','KeyA','KeyS','KeyD','KeyE','ArrowUp','ArrowDown','ArrowLeft','ArrowRight'];
addEventListener('keydown',e=>{if(!OYUN.includes(e.code)||e.ctrlKey||e.metaKey)return;e.preventDefault();if(document.activeElement)document.activeElement.blur();dur=false;if(e.code==='KeyE'&&!e.repeat)eBas();tus[e.code]=true});
addEventListener('keyup',e=>{delete tus[e.code]});addEventListener('blur',()=>{tus={}});
let dur=false,son=0,art=0;
function dongu(t){requestAnimationFrame(dongu);if(dur)return;art+=Math.min(.1,(t-son)/1000);son=t;while(art>=1/120){adim(1/120);art-=1/120}ciz()}
window.adimla=(sn,t=[])=>{dur=true;tus={};t.forEach(k=>tus[k]=true);const n=Math.round(sn*120);for(let i=0;i<n;i++)adim(1/120);ciz();return{mod:B.mod,x:B.x|0,y:B.y|0,bas:B.bas*57.3|0,hiz:Math.hypot(B.vx,B.vy)|0,yigin:B.yigin.length}};
window.devam=()=>{dur=false;tus={};sifirla()};window.eBas=eBas;
function hazir(){document.fonts.load('16px m5').finally(()=>{sifirla();arayuz();ciz();requestAnimationFrame(t=>{son=t;dongu(t)})})}
