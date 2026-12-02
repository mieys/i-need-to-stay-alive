import cv2, numpy as np, sys
big = cv2.imread('out/tam/tam.png')
IMG = 'C:/Users/perva/AppData/Local/Temp/claude/4dfe20011120f243/d128df04-e662-4d28-93b4-1bc680842662/images/'
rect = open('out/tam/parcalar.txt').readline().split()
ox, oy = int(rect[1]), int(rect[2])
bg = cv2.cvtColor(big, cv2.COLOR_BGR2GRAY)
bg = cv2.Canny(bg, 50, 150)
for n in sys.argv[1:]:
    im = cv2.imread(IMG + n + '.png')
    best = None
    for s in [0.5, 0.45, 0.55, 0.4, 0.6, 1/3, 2/3, 1.0]:
        t = cv2.resize(im, None, fx=s, fy=s, interpolation=cv2.INTER_AREA)
        tg = cv2.Canny(cv2.cvtColor(t, cv2.COLOR_BGR2GRAY), 50, 150)
        if tg.shape[0] > bg.shape[0]: continue
        r = cv2.matchTemplate(bg, tg, cv2.TM_CCOEFF_NORMED)
        _, mv, _, ml = cv2.minMaxLoc(r)
        if best is None or mv > best[0]:
            best = (mv, s, ml, t.shape)
    mv, s, ml, sh = best
    # world px of template top-left; cell = (world - harita offset(-2,21)) / 16
    wx, wy = ml[0] + ox, ml[1] + oy
    print(n, 'skor %.3f olcek %.3f dunya %d,%d boyut %dx%d hucre %d,%d' % (mv, s, wx, wy, sh[1], sh[0], (wx+2)//16, (wy-21)//16))
