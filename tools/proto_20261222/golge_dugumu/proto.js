const S=2,VW=730,VH=411,MW=1920,MH=1080,BG=4/3,TEXEL=1.212,GUC=20,YURU=86;
const cv=document.getElementById('c'),g=cv.getContext('2d');g.imageSmoothingEnabled=false;
const tuval=()=>{const c=document.createElement('canvas');c.width=VW+2;c.height=VH+2;return c};
const ipT=tuval(),ig=ipT.getContext('2d'),alT=tuval(),ag=alT.getContext('2d'),boya=document.createElement('canvas');boya.width=boya.height=128;
const RENK={siyah:'#0a0412',koyu:'#220e38',orta:'#44206c',mor:'#7644b2',acik:'#bc96f0',beyaz:'#f7edff'};
const AYAR={sure:['Süre',3,10,.5,' sn'],hiz:['Ultide hız artışı',0,60,5,'%'],hasar:['Kendin kapatınca hasar',200,1200,50,'%'],oto:['Otomatik birleşince hasar',0,1200,50,'%'],hapis:['Hapis süresi',.4,3,.1,' sn'],pay:['Halka kapanma kolaylığı',0,30,2,' px'],sayi:['Yaratık sayısı',40,300,10,'']};
const ILK={sure:6,hiz:30,hasar:600,oto:400,hapis:1.5,pay:12,sayi:160,duvar:false};
let A={...ILK};
const TUR={slime:{f:64,n:8,o:.766,oy:-4.9,hiz:38,r:7,can:60},goblin:{f:64,n:6,o:.946,oy:-12,hiz:49,r:7,can:80},
 iskelet:{f:64,n:6,o:1.041,oy:-6.6,hiz:41,r:8,can:100},ork:{f:64,n:6,o:1.183,oy:-7.5,hiz:45,r:10,can:190},agac:{f:128,n:6,o:1.088,oy:-13.8,hiz:31,r:14,can:420}};
const R={};let kalan=0;
function yukle(ad){kalan++;const i=new Image();i.onload=()=>{R[ad]=i;if(!--kalan)hazir()};i.src='sprites/'+ad+'.png'}
['zemin','felix_run','felix_idle','duman',...Object.keys(TUR)].forEach(yukle);

const rnd=(a,b)=>a+Math.random()*(b-a),cl=(v,a,b)=>Math.max(a,Math.min(b,v)),mes=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y);
function engel(x,y){if(x>937&&x<1100&&y>335&&y<400)return true;const r=ENGEL[y/8|0];return !r||r[x/8|0]!=='0'}
let F,Y,IP,DUGUM,FX,HAYALET,YAZI,COZ,BIRLES,zaman,dogum,sayac,sars,tus={},zorla=null;

function sifirla(){F={x:800,y:520,vx:0,vy:0,yon:'down',bas:Math.PI/2,kare:0,ulti:0,dash:0,yuk:2,yukT:0,hay:0,aday:-1};
 Y=[];IP=[];DUGUM=[];FX=[];HAYALET=[];YAZI=[];COZ=null;BIRLES=null;zaman=0;dogum=0;sars=0;sayac={halka:0,yaratik:0,hasar:0,olum:0};
 for(let i=0;i<A.sayi;i++)dogur(true)}
function dogur(ilk){for(let k=0;k<40;k++){const x=rnd(420,1700),y=rnd(40,730),d=Math.hypot(x-F.x,y-F.y);
  if(engel(x,y)||d<(ilk?100:300)||(ilk?d>560:d>620))continue;
  const z=Math.random(),t=z<.36?'slime':z<.64?'goblin':z<.87?'iskelet':z<.975?'ork':'agac',T=TUR[t];
  Y.push({t,T,x,y,vx:0,vy:0,can:T.can,d:'serbest',vur:0,kare:rnd(0,6),satir:0,hiz:T.hiz*rnd(.85,1.15)});return}}
function vurHasar(e,h,buyuk,sessiz){e.can-=h;e.vur=.12;sayac.hasar+=h;if(!sessiz)YAZI.push({x:e.x+rnd(-6,6),y:e.y-26,t:0,s:String(Math.round(h)),b:buyuk})}

function girdi(){if(zorla)return zorla();let x=0,y=0;if(tus.KeyA||tus.ArrowLeft)x--;if(tus.KeyD||tus.ArrowRight)x++;if(tus.KeyW||tus.ArrowUp)y--;if(tus.KeyS||tus.ArrowDown)y++;return x||y?Math.atan2(y,x):null}
const yonAd=a=>{const c=Math.cos(a),s=Math.sin(a);return Math.abs(c)>=Math.abs(s)*.9?(c>0?'right':'left'):(s>0?'down':'up')};
const SAT={down:0,left:1,right:2,up:3};

function rBas(){if(F.ulti>0||BIRLES)return;F.ulti=A.sure;IP=[{x:F.x,y:F.y,s:0}];COZ=null;F.aday=-1;sayac={halka:0,yaratik:0,hasar:0,olum:0};FX.push({ad:'duman',w:66,h:52,n:9,ilk:1,x:F.x,y:F.y-12,t:0});sonucYaz()}
function eBas(){if(F.dash>0||F.yuk<1)return;const i=girdi();if(i!==null)F.bas=i;F.yuk--;F.dash=.24;F.dashVur=new Set();F.yon=yonAd(F.bas)}
const T_BIRLES=.2;
function ultiBit(){const son=IP[IP.length-1],ip=[...IP,{x:F.x,y:F.y,s:son.s+mes(son,F)}];IP=[];F.aday=-1;
 if(ip[ip.length-1].s-ip[0].s>=60)BIRLES={ip,t:0};else COZ={ip,t:0};sonucYaz()}
function birlesGuncelle(dt){if(!BIRLES)return;BIRLES.t+=dt;if(BIRLES.t<T_BIRLES)return;
 const p=BIRLES.ip.map(q=>({x:q.x,y:q.y})),a=p[p.length-1],b=p[0],n=Math.floor(mes(a,b)/4);for(let i=1;i<n;i++)p.push({x:a.x+(b.x-a.x)*i/n,y:a.y+(b.y-a.y)*i/n});
 BIRLES=null;halkaKur(p,true)}

const alan=p=>{let a=0;for(let i=0,j=p.length-1;i<p.length;j=i++)a+=p[j].x*p[i].y-p[i].x*p[j].y;return Math.abs(a/2)};
function icinde(p,x,y){let c=false;for(let i=0,j=p.length-1;i<p.length;j=i++)if(p[i].y>y!==p[j].y>y&&x<(p[j].x-p[i].x)*(y-p[i].y)/(p[j].y-p[i].y)+p[i].x)c=!c;return c}
function kesis(a,b,c,d){const rx=b.x-a.x,ry=b.y-a.y,sx=d.x-c.x,sy=d.y-c.y,k=rx*sy-ry*sx;if(Math.abs(k)<1e-6)return null;
 const t=((c.x-a.x)*sy-(c.y-a.y)*sx)/k,u=((c.x-a.x)*ry-(c.y-a.y)*rx)/k;return t>=0&&t<=1&&u>=0&&u<=1?{x:a.x+rx*t,y:a.y+ry*t}:null}
function ipUzat(){const son=IP[IP.length-1],d=Math.hypot(F.x-son.x,F.y-son.y);if(d<4)return;
 const yeni={x:F.x,y:F.y,s:son.s+d};
 for(let i=0;i<IP.length-2;i++){const k=kesis(son,yeni,IP[i],IP[i+1]);if(!k)continue;kapat(i,k,yeni);return}
 IP.push(yeni);F.aday=-1;
 for(let i=0;i<IP.length;i++){const yol=yeni.s-IP[i].s;if(yol<90)break;const m=mes(IP[i],yeni);
  if(m<44&&alan(IP.slice(i))>1600){if(F.aday<0)F.aday=i;
   if(m<=A.pay){let en=i;for(let j=i+1;j<IP.length&&yeni.s-IP[j].s>=90;j++){if(mes(IP[j],yeni)<mes(IP[en],yeni))en=j;else break}
    kapat(en,{x:IP[en].x,y:IP[en].y},yeni);return}}}}
function kapat(i,k,yeni){const p=[k,...IP.slice(i+1).map(q=>({x:q.x,y:q.y}))];IP=IP.slice(0,i+1);const b=IP[IP.length-1],s=b.s+mes(b,k);IP.push({x:k.x,y:k.y,s},{x:yeni.x,y:yeni.y,s:s+mes(k,yeni)});F.aday=-1;
 if(alan(p)>=500)halkaKur(p)}
function halkaKur(p,oto){
 let cx=0,cy=0;for(const q of p){cx+=q.x;cy+=q.y}cx/=p.length;cy/=p.length;
 const ic=Y.filter(e=>e.d==='serbest'&&e.can>0&&icinde(p,e.x,e.y));for(const e of ic){e.d='tutuk';e.x0=e.x;e.y0=e.y;e.vx=e.vy=0}
 DUGUM.push({p:yumusat(p,true),cx,cy,t:0,ic,oto,say:ic.length,vurdu:false});sayac.halka++;sayac.yaratik+=ic.length;sonucYaz()}
const T_DOL=.16,VURUS=4,KALAN=.45;const daral=(d,sik)=>{const k=cl((d.t-T_DOL)/(sik-T_DOL),0,1);return 1-(1-KALAN)*(k*k*(3-2*k)*.5+k*.5)};
function dugumler(dt){for(const d of DUGUM){d.t+=dt;d.nab=Math.max(0,(d.nab||0)-dt);const sik=d.sik=d.sik||A.hapis,h=GUC*(d.oto?A.oto:A.hasar)/100;
  if(!d.vurdu){const c=1-daral(d,sik);for(const e of d.ic){const x=e.x0+(d.cx-e.x0)*c,y=e.y0+(d.cy-e.y0)*c;if(!engel(x,e.y))e.x=x;if(!engel(e.x,y))e.y=y}
   d.n=d.n||0;while(d.n<VURUS&&d.t>=T_DOL+(sik-T_DOL)*(d.n+1)/(VURUS+1)){d.n++;d.nab=.1;d.ic=d.ic.filter(e=>!e.ol);d.ic.forEach((e,i)=>{vurHasar(e,h*.5/VURUS,false,i>=5);if(e.can<=0)e.d='sersem',e.s=.4})}}
  if(d.t>=sik&&!d.vurdu){d.vurdu=true;d.ic=d.ic.filter(e=>!e.ol&&e.can>0);sars=Math.min(4,1+d.ic.length*.12);
   d.ic.forEach((e,i)=>{vurHasar(e,h*.5,!d.oto,i>=5);e.d='sersem';e.s=.25});
   if(d.say)YAZI.push({x:d.cx,y:d.cy-34,t:-.4,s:d.say+' yaratık',b:true,mor:true})}sonucYaz()}
 DUGUM=DUGUM.filter(d=>d.t<(d.sik||9)+.38)}

function adim(dt){
 zaman+=dt;sars=Math.max(0,sars-dt*12);
 if(F.yuk<2){F.yukT+=dt;if(F.yukT>=8){F.yukT=0;F.yuk++}}
 const gi=girdi();
 if(F.dash>0){F.dash-=dt;F.vx=Math.cos(F.bas)*520;F.vy=Math.sin(F.bas)*520;F.kare=2;
  for(const e of Y)if(!F.dashVur.has(e)&&mes(e,F)<24+e.T.r){F.dashVur.add(e);vurHasar(e,GUC*1.5,false)}}
 else{const v=gi===null?0:YURU*(F.ulti>0?1+A.hiz/100:1);F.vx=v&&Math.cos(gi)*v;F.vy=v&&Math.sin(gi)*v;if(v){F.yon=yonAd(gi);F.bas=gi}F.kare+=dt*(v?(F.ulti>0?14:11):4)}
 tasi(F,dt,true);
 if(F.ulti>0||F.dash>0){F.hay-=dt;if(F.hay<=0&&(F.vx||F.vy)){F.hay=F.dash>0?.035:.085;HAYALET.push({x:F.x,y:F.y,yon:F.yon,kare:F.kare,t:0})}}
 if(F.ulti>0){ipUzat();F.ulti-=dt;if(F.ulti<=0){F.ulti=0;ultiBit()}}
 if(COZ){COZ.t+=dt;if(COZ.t>.45)COZ=null}
 birlesGuncelle(dt);dugumler(dt);yaratiklar(dt);
 for(const f of FX)f.t+=dt;FX=FX.filter(f=>f.t*30+f.ilk<f.n);
 for(const h of HAYALET)h.t+=dt;HAYALET=HAYALET.filter(h=>h.t<.32);
 for(const y of YAZI){y.t+=dt;y.y-=14*dt}YAZI=YAZI.filter(y=>y.t<.75);
 dogum-=dt;if(Y.length<A.sayi&&dogum<=0){dogur(false);dogum=.05}}

function tasi(o,dt){const nx=o.x+o.vx*dt,ny=o.y+o.vy*dt;if(!engel(nx+Math.sign(o.vx)*6,o.y))o.x=nx;else o.vx=0;if(!engel(o.x,ny+Math.sign(o.vy)*4))o.y=ny;else o.vy=0}
function ipItme(e){let en=null,m=9;for(const q of IP){const dx=e.x-q.x;if(dx>9||dx<-9)continue;const d=Math.hypot(dx,e.y-q.y);if(d<m){m=d;en=q}}
 if(!en||m<.01)return;const nx=(e.x-en.x)/m,ny=(e.y-en.y)/m,ic=e.vx*nx+e.vy*ny;if(ic<0){e.vx-=nx*ic;e.vy-=ny*ic}e.vx+=nx*(9-m)*8;e.vy+=ny*(9-m)*8}
function yaratiklar(dt){
 const G=new Map(),an=(x,y)=>(x/24|0)*1000+(y/24|0);for(const e of Y)if(e.d!=='tutuk'){const k=an(e.x,e.y);(G.get(k)||G.set(k,[]).get(k)).push(e)}
 for(const e of Y){e.vur=Math.max(0,e.vur-dt);
  if(e.ol){}else if(e.d==='serbest'){const dx=F.x-e.x,dy=F.y-e.y,d=Math.hypot(dx,dy)||1;let vx=0,vy=0;if(d>18&&d<460){vx=dx/d*e.hiz;vy=dy/d*e.hiz}
   let ix=0,iy=0;for(let i=-1;i<2;i++)for(let j=-1;j<2;j++){const l=G.get(an(e.x+i*24,e.y+j*24));if(l)for(const o of l){if(o===e)continue;const ax=e.x-o.x,ay=e.y-o.y,m=e.T.r+o.T.r,q=ax*ax+ay*ay;if(q<m*m&&q>.01){const u=Math.sqrt(q);ix+=ax/u*(m-u);iy+=ay/u*(m-u)}}}
   e.vx=vx+ix*7;e.vy=vy+iy*7;if(A.duvar&&IP.length>1)ipItme(e);tasi(e,dt);e.kare+=dt*(vx||vy?8:3);if(vx||vy)e.satir={down:0,up:1,left:2,right:3}[yonAd(Math.atan2(dy,dx))]}
  else if(e.d==='sersem'){e.s-=dt;if(e.s<=0)e.d='serbest'}
  if(e.can<=0&&e.d!=='tutuk'){e.ol=(e.ol||0)+dt;if(e.ol>.26){e.bitti=true;sayac.olum++}}}
 const n=Y.length;Y=Y.filter(e=>!e.bitti);if(Y.length!==n)sonucYaz()}

let kx=0,ky=0;
function doldur(c,p){let a=1e9,b=-1e9;for(const q of p){a=Math.min(a,q.y);b=Math.max(b,q.y)}a=Math.max(0,Math.floor(a));b=Math.min(VH+1,Math.ceil(b));
 for(let y=a;y<=b;y++){const X=[];for(let i=0,j=p.length-1;i<p.length;j=i++)if(p[i].y>y+.5!==p[j].y>y+.5)X.push((p[j].x-p[i].x)*(y+.5-p[i].y)/(p[j].y-p[i].y)+p[i].x);X.sort((m,n)=>m-n);
  for(let i=0;i+1<X.length;i+=2){const x=Math.round(X[i]);c.fillRect(x,y,Math.round(X[i+1])-x,1)}}}
function cizgi(c,p,fn){let s=0;for(let i=1;i<p.length;i++){const a=p[i-1],b=p[i],l=Math.hypot(b.x-a.x,b.y-a.y),n=Math.max(1,Math.ceil(l*1.3)),nx=-(b.y-a.y)/(l||1),ny=(b.x-a.x)/(l||1);
  for(let k=0;k<n;k++){const u=k/n;fn(a.x+(b.x-a.x)*u,a.y+(b.y-a.y)*u,s+l*u,nx,ny)}s+=l}}
function yumusat(p,kapali){const n=p.length,o=[];for(let i=0;i<n;i++){let x=0,y=0,w=0;const r=kapali?4:Math.min(4,i,n-1-i);for(let j=-r;j<=r;j++){const q=p[kapali?(i+j+n)%n:i+j],a=r+1-Math.abs(j);x+=q.x*a;y+=q.y*a;w+=a}o.push({x:x/w,y:y/w,s:p[i].s})}return o}
function ipCiz(p,bas,parlak,soluk){const N=yumusat(p,false).map(q=>({x:q.x-kx,y:q.y-ky})),top=p[p.length-1].s-p[0].s,parS=parlak>=0?p[parlak].s-p[0].s:1e9,px=[];
 cizgi(ig,N,(x,y,s,nx,ny)=>{if(s<bas)return;const uc=Math.min(s-bas,top-s),w=Math.sin(zaman*5+s*.09)*1.4*cl(uc/20,0,1);px.push([Math.round(x+nx*w),Math.round(y+ny*w),s,uc])});
 ig.globalAlpha=soluk;
 ig.fillStyle=RENK.siyah;for(const[x,y,,u]of px){const k=u<10?1:2;ig.fillRect(x-k,y-1,k*2+1,3);ig.fillRect(x-1,y-k,3,k*2+1)}
 for(const[x,y,s,u]of px){const pr=s>=parS;ig.fillStyle=pr?RENK.acik:RENK.mor;if(u<10)ig.fillRect(x,y,1,1);else{ig.fillRect(x-1,y,3,1);ig.fillRect(x,y-1,1,3)}}
 for(const[x,y,s]of px){const d=Math.sin(s*.055-zaman*9);if(s>=parS?d>-.2:d>.72){ig.fillStyle=s>=parS?RENK.beyaz:RENK.acik;ig.fillRect(x,y,1,1)}}
 ig.globalAlpha=1}
function dugumCiz(d){const T_SIK=d.sik||A.hapis,T_SON=T_SIK+.38,k=cl((d.t-T_DOL)/(T_SIK-T_DOL),0,1),dol=cl(d.t/T_DOL,0,1),o=daral(d,T_SIK);
 const P=q=>d.p.map(v=>({x:d.cx+(v.x-d.cx)*q-kx,y:d.cy+(v.y-d.cy)*q-ky}));
 ag.globalCompositeOperation='source-over';ag.globalAlpha=1;ag.clearRect(0,0,VW+2,VH+2);
 if(d.t>=T_SIK){const u=(d.t-T_SIK)/(T_SON-T_SIK),dis=KALAN+(.85-KALAN)*(1-(1-cl(u/.35,0,1))**3),bos=cl((u-.18)/.82,0,1)**.8;
  ag.fillStyle=RENK.siyah;doldur(ag,P(dis));ag.globalCompositeOperation='source-atop';ag.fillStyle=u<.22&&!d.oto?RENK.acik:RENK.mor;doldur(ag,P(dis*.965));ag.fillStyle=u<.22&&!d.oto?RENK.mor:RENK.orta;doldur(ag,P(dis*(.84-.1*u)));
  ag.globalCompositeOperation='destination-out';ag.fillStyle='#000';if(bos>0)doldur(ag,P(dis*bos));ig.globalAlpha=u<.22?.85:.8-Math.floor(u*4)*.12;ig.drawImage(alT,0,0);ig.globalAlpha=1;return}
 ag.fillStyle=RENK.orta;doldur(ag,P(o));
 ag.globalCompositeOperation='source-atop';ag.fillStyle=RENK.koyu;doldur(ag,P(o*(.86+.02*Math.sin(zaman*20))));ag.fillStyle=RENK.siyah;doldur(ag,P(o*.62));
 if(dol<1){ag.globalCompositeOperation='destination-out';ag.fillStyle='#000';doldur(ag,P(1-dol))}
 ig.globalAlpha=.62+.2*k;ig.drawImage(alT,0,0);ig.globalAlpha=1;
 const E=P(o);E.push(E[0]);const px=[];cizgi(ig,E,(x,y)=>px.push([Math.round(x),Math.round(y)]));
 const kal=d.nab>0?1:0;ig.fillStyle=RENK.siyah;for(const[x,y]of px)ig.fillRect(x-2-kal,y-2-kal,5+kal*2,5+kal*2);ig.fillStyle=d.oto?RENK.mor:RENK.acik;for(const[x,y]of px)ig.fillRect(x-1-kal,y-1-kal,3+kal*2,3+kal*2);ig.fillStyle=d.oto?RENK.acik:RENK.beyaz;for(const[x,y]of px)ig.fillRect(x,y,1,1)}

function ciz(){
 const cx=cl(F.x-VW/2,0,MW-VW),cy=cl(F.y-12-VH/2,0,MH-VH),sx=sars?rnd(-sars,sars)*.5:0,sy=sars?rnd(-sars,sars)*.5:0;
 kx=Math.round((cx+sx)*S)/S;ky=Math.round((cy+sy)*S)/S;const tx=kx,ty=ky;
 g.setTransform(1,0,0,1,0,0);g.drawImage(R.zemin,kx*BG,ky*BG,VW*BG,VH*BG,0,0,cv.width,cv.height);
 ig.clearRect(0,0,VW+2,VH+2);kx=Math.floor(tx);ky=Math.floor(ty);
 for(const d of DUGUM)dugumCiz(d);
 if(COZ&&COZ.ip.length>1){const u=COZ.ip[COZ.ip.length-1].s;ipCiz(COZ.ip,u*COZ.t/.45,-1,1-Math.floor(COZ.t/.45*4)/5)}
 if(BIRLES){const q=BIRLES.ip,a=q[q.length-1],b=q[0],u=cl(BIRLES.t/T_BIRLES,0,1),l=mes(a,b)*u*u/2,m=mes(a,b)||1,vx=(b.x-a.x)/m,vy=(b.y-a.y)/m,uz=(o,yon,s0)=>{const r=[],n=Math.floor(l/4);for(let i=1;i<=n;i++)r.push({x:o.x+vx*yon*i*4,y:o.y+vy*yon*i*4,s:s0+yon*i*4});return r};
  ipCiz([...uz(b,-1,b.s).reverse(),...q,...uz(a,1,a.s)],0,0,1)}
 if(IP.length>1)ipCiz([...IP,{x:F.x,y:F.y,s:IP[IP.length-1].s+mes(IP[IP.length-1],F)}],0,F.aday,1);
 g.drawImage(ipT,(kx-tx)*S,(ky-ty)*S,ipT.width*S,ipT.height*S);const ipX=(kx-tx),ipY=(ky-ty);kx=tx;ky=ty;
 g.setTransform(S,0,0,S,-kx*S,-ky*S);
 for(const h of HAYALET){g.globalAlpha=[.5,.36,.24,.12][Math.min(3,h.t/.08|0)];felixKare('felix_run',h.kare,h.yon,h.x,h.y,h.t<.12?RENK.mor:RENK.orta,1)}g.globalAlpha=1;
 const L=[...Y,{felix:1,y:F.y}].sort((a,b)=>a.y-b.y);for(const e of L)e.felix?felixCiz():yaratikCiz(e);
 g.globalAlpha=DUGUM.some(q=>q.vurdu)?.7:.5;g.drawImage(ipT,kx+ipX,ky+ipY,ipT.width,ipT.height);g.globalAlpha=1;felixKare(F.vx||F.vy?'felix_run':'felix_idle',F.kare,F.yon,F.x,F.y,null);
 for(const f of FX){if(f.t<0)continue;const k=f.ilk+(f.t*30|0),o=TEXEL*(f.o||1);if(k>=f.n)continue;g.save();g.translate(Math.round(f.x*2)/2,Math.round(f.y*2)/2);if(f.ters)g.scale(-1,1);g.drawImage(R[f.ad],k*f.w,0,f.w,f.h,-f.w*o/2,-f.h*o/2,f.w*o,f.h*o);g.restore()}
 if(F.ulti>0){const w=34;g.fillStyle='#120a1c';g.fillRect(Math.round(F.x)-w/2-1,Math.round(F.y)-48,w+2,5);g.fillStyle=RENK.acik;g.fillRect(Math.round(F.x)-w/2,Math.round(F.y)-47,w*F.ulti/A.sure|0,3)}
 for(const y of YAZI)yaz(y.s,y.x,y.y,y.mor?'#d9bcff':y.b?'#ffffff':'#e8dcc0',Math.min(1,(.75-y.t)*3));
 g.setTransform(S,0,0,S,0,0);yaz('E yükü: '+F.yuk,46,VH-10,F.yuk?'#ffe3a0':'#a08d74',1)}
function yaz(s,x,y,c,a){g.globalAlpha=cl(a,0,1);g.font='16px m5';g.textAlign='center';g.fillStyle='#1a100a';x=Math.round(x);y=Math.round(y);for(const[i,j]of[[-1,0],[1,0],[0,1],[0,-1]])g.fillText(s,x+i,y+j);g.fillStyle=c;g.fillText(s,x,y);g.globalAlpha=1}
function golge(x,y,r){g.fillStyle='rgba(10,20,18,.35)';g.beginPath();g.ellipse(x,y,r,r*.36,0,0,7);g.fill()}
function boyali(kay,sx,sy,f,renk){const q=boya.getContext('2d');q.globalCompositeOperation='source-over';q.clearRect(0,0,128,128);q.drawImage(kay,sx,sy,f,f,0,0,f,f);q.globalCompositeOperation='source-atop';q.fillStyle=renk;q.fillRect(0,0,128,128);return boya}
function felixKare(ad,kare,yon,x,y,renk){const o=.903,n=ad==='felix_run'?6:4,sx=((kare|0)%n)*48,sy=SAT[yon]*48,p=[Math.round((x-24*o)*2)/2,Math.round((y-41*o)*2)/2,48*o,48*o];
 if(renk)g.drawImage(boyali(R[ad],sx,sy,48,renk),0,0,48,48,...p);else g.drawImage(R[ad],sx,sy,48,48,...p)}
function felixCiz(){golge(F.x,F.y,8);felixKare(F.vx||F.vy?'felix_run':'felix_idle',F.kare,F.yon,F.x,F.y,null)}
function yaratikCiz(e){const T=e.T,w=T.f*T.o,sx=((e.kare|0)%T.n)*T.f,sy=e.satir*T.f,x=Math.round((e.x-w/2)*2)/2,y=Math.round((e.y-w/2+T.oy*T.o+6)*2)/2;
 if(e.ol){const u=cl(e.ol/.26,0,1),b=1-u*u*.9,ay=y+w*.5-T.oy*T.o+T.r*.4,ust=ay-(ay-y)*b;g.globalAlpha=1-Math.floor(u*4)*.18;g.drawImage(boyali(R[e.t],sx,sy,T.f,e.ol<.05?RENK.acik:RENK.koyu),0,0,T.f,T.f*(ay-y)/w,x,ust,w,(ay-y)*b);g.globalAlpha=1}
 else if(e.vur>.04)g.drawImage(boyali(R[e.t],sx,sy,T.f,'rgba(255,248,232,.75)'),0,0,T.f,T.f,x,y,w,w);
 else if(e.d==='tutuk')g.drawImage(boyali(R[e.t],sx,sy,T.f,'rgba(34,14,56,.6)'),0,0,T.f,T.f,x,y,w,w);
 else g.drawImage(R[e.t],sx,sy,T.f,T.f,x,y,w,w)}

const kutu=document.getElementById('ayar'),sonuc=document.getElementById('sonuc'),duvar=document.getElementById('duvar');
function sonucYaz(){sonuc.textContent=`Bu ulti: ${sayac.halka} halka, ${sayac.yaratik} yaratık yakalandı, ${sayac.olum} öldü, ${Math.round(sayac.hasar)} hasar`}
function arayuz(){kutu.innerHTML='';for(const k in AYAR){const[ad,a,b,s,br]=AYAR[k],l=document.createElement('label');l.innerHTML=`<span>${ad}</span><b>${A[k]}${br}</b><input type="range" min="${a}" max="${b}" step="${s}" value="${A[k]}">`;
  l.querySelector('input').oninput=e=>{A[k]=+e.target.value;l.querySelector('b').textContent=A[k]+br;if(k==='sayi')Y.length=Math.min(Y.length,A.sayi)};kutu.append(l)}duvar.setAttribute('aria-pressed',A.duvar)}
duvar.onclick=e=>{A.duvar=!A.duvar;duvar.setAttribute('aria-pressed',A.duvar);e.currentTarget.blur()};
document.getElementById('sifir').onclick=e=>{sifirla();sonucYaz();e.target.blur()};
document.getElementById('kopya').onclick=e=>{const b=e.target;navigator.clipboard.writeText('Gölge Düğümü: '+Object.keys(A).map(k=>k+'='+A[k]).join(', '));b.textContent='Kopyalandı';setTimeout(()=>b.textContent='Ayarları kopyala',1200);b.blur()};
const OYUN=['KeyW','KeyA','KeyS','KeyD','KeyE','KeyR','ArrowUp','ArrowDown','ArrowLeft','ArrowRight'];
addEventListener('keydown',e=>{if(!OYUN.includes(e.code)||e.ctrlKey||e.metaKey)return;e.preventDefault();if(document.activeElement)document.activeElement.blur();if(dur)devam();if(!e.repeat){if(e.code==='KeyE')eBas();if(e.code==='KeyR')rBas()}tus[e.code]=true});
addEventListener('keyup',e=>{delete tus[e.code]});addEventListener('blur',()=>{tus={}});
let dur=false,son=0,art=0;
function dongu(t){requestAnimationFrame(dongu);const d=Math.min(.1,(t-son)/1000);son=t;if(dur)return;art+=d;while(art>=1/120){adim(1/120);art-=1/120}ciz()}
function devam(){dur=false;zorla=null;tus={}}
window.adimla=(sn,yon)=>{dur=true;zorla=yon||null;const n=Math.round(sn*120);for(let i=0;i<n;i++)adim(1/120);ciz();return{x:F.x|0,y:F.y|0,ulti:+F.ulti.toFixed(2),ip:IP.length,...sayac}};
window.devam=devam;window.test={rBas,eBas,sifirla,ayar:o=>Object.assign(A,o),felix:()=>F,yaratik:()=>Y,ip:()=>IP,dugum:()=>DUGUM};
function hazir(){document.fonts.load('16px m5').finally(()=>{sifirla();arayuz();ciz();requestAnimationFrame(t=>{son=t;dongu(t)})})}
