import cv2, numpy as np, sys
big = cv2.imread('out/col_baked_yalin/tam.png')
IMG = 'C:/Users/perva/AppData/Local/Temp/claude/4dfe20011120f243/d128df04-e662-4d28-93b4-1bc680842662/images/'
ox,oy=686,549
small = cv2.resize(big, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA)
def prep(a):
    hsv=cv2.cvtColor(a, cv2.COLOR_BGR2HSV).astype(np.float32)
    return np.dstack([hsv[:,:,0]*2, hsv[:,:,1]])  # renk tonu + doygunluk
for n in sys.argv[1:]:
    im = cv2.imread(IMG + n + '.png')
    best=None
    for s in np.arange(0.12, 0.32, 0.005):
        t = cv2.resize(im, None, fx=s, fy=s, interpolation=cv2.INTER_AREA)
        r = cv2.matchTemplate(prep(small), prep(t), cv2.TM_CCOEFF_NORMED)
        _, mv, _, ml = cv2.minMaxLoc(r)
        if best is None or mv>best[0]: best=(mv,s,ml,t.shape)
    mv,s,ml,sh=best
    x,y=ml[0]*2,ml[1]*2; w,h=sh[1]*2,sh[0]*2
    print(n,'skor %.3f olcek %.3f dunya %d,%d boyut %dx%d'%(mv,s*2,x+ox,y+oy,w,h))
    crop=big[y:y+h,x:x+w]
    cv2.imwrite('out/bulcol_%s.png'%n, np.hstack([cv2.resize(crop,(im.shape[1],im.shape[0]),interpolation=cv2.INTER_NEAREST), im]))
