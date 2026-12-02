import cv2, numpy as np, sys
big = cv2.imread('out/tam/tam.png')
IMG = 'C:/Users/perva/AppData/Local/Temp/claude/4dfe20011120f243/d128df04-e662-4d28-93b4-1bc680842662/images/'
rect = open('out/tam/parcalar.txt').readline().split()
ox, oy = int(rect[1]), int(rect[2])
def prep(a):
    g = cv2.cvtColor(a, cv2.COLOR_BGR2HSV)[:,:,0].astype(np.float32)  # hue: atmosfer parlakligindan az etkilenir
    return g
bg = prep(big)
for n in sys.argv[1:]:
    im = cv2.imread(IMG + n + '.png')
    best = None
    for s in np.arange(0.28, 0.40, 0.005):
        t = cv2.resize(im, None, fx=s, fy=s, interpolation=cv2.INTER_AREA)
        r = cv2.matchTemplate(bg, prep(t), cv2.TM_CCOEFF_NORMED)
        _, mv, _, ml = cv2.minMaxLoc(r)
        if best is None or mv > best[0]:
            best = (mv, s, ml, t.shape)
    mv, s, ml, sh = best
    wx, wy = ml[0] + ox, ml[1] + oy
    print(n, 'skor %.3f olcek %.3f dunya %d,%d boyut %dx%d hucre %d,%d' % (mv, s, wx, wy, sh[1], sh[0], (wx+2)//16, (wy-21)//16))
    cv2.imwrite('out/bul_%s.png' % n, np.hstack([cv2.resize(big[ml[1]-ml[1]+ml[1]:ml[1]+sh[0], ml[0]:ml[0]+sh[1]], (sh[1]*2, sh[0]*2), interpolation=cv2.INTER_NEAREST), cv2.resize(im, (sh[1]*2, sh[0]*2))]))
