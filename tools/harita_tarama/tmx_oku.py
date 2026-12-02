import re, xml.etree.ElementTree as ET
FL = 0x1FFFFFFF
def load(path):
    root = ET.parse(path).getroot()
    tsets = [(int(t.get('firstgid')), t.get('source')) for t in root.findall('tileset')]
    layers = {}
    def walk(el, pre):
        for ch in el:
            if ch.tag == 'group':
                walk(ch, pre + ch.get('name') + '/')
            elif ch.tag == 'layer':
                cells = {}
                data = ch.find('data')
                chunks = data.findall('chunk')
                if not chunks:
                    chunks = [data]
                for c in chunks:
                    x0 = int(c.get('x', 0)); y0 = int(c.get('y', 0)); w = int(c.get('width', ch.get('width')))
                    if c.text is None: continue
                    vals = [int(v) for v in c.text.replace('\n', '').split(',') if v.strip()]
                    for i, v in enumerate(vals):
                        if v:
                            cells[(x0 + i % w, y0 + i // w)] = v
                layers[pre + ch.get('name')] = cells
    walk(root, '')
    return root, tsets, layers
def tsname(tsets, gid):
    g = gid & FL; best = None
    for fg, src in tsets:
        if fg <= g and (best is None or fg >= best[0]):
            best = (fg, src)
    return best[1], g - best[0]
