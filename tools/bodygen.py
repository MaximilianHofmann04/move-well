"""Erzeugt app/assets/body/body_front.svg und body_back.svg (eigene Zeichnung, CC0).

Aufruf: python3 tools/bodygen.py app/assets/body   (mit zweitem Argument: Vorschau mit Hintergrund)

Koordinaten: viewBox 0 0 200 440, Mitte x=100. Halbe Formen werden für die
linke Bildhälfte (x < 100) definiert und gespiegelt (x' = 200 - x).
Vorderansicht: linke Bildhälfte = rechte Körperseite der Person.
Rückansicht:   linke Bildhälfte = linke Körperseite der Person.
"""
import re, sys, os

def mirror(d):
    out = []
    for tok in re.findall(r'[MCLZ]|-?\d+(?:\.\d+)?', d):
        out.append(tok)
    res, i, cmd = [], 0, None
    nums = []
    for tok in out:
        if tok in 'MCLZ':
            res.append(tok)
            cmd = tok
            idx = 0
        else:
            v = float(tok)
            if idx % 2 == 0:
                v = 200 - v
            idx += 1
            res.append(('%g' % v))
    return ' '.join(res)

SIL = ("M100 10 C91 10 86 17 86 27 C86 35 88 41 92 45 L92 60 C82 64 70 67 60 70 "
       "C46 74 36 84 34 98 C32 114 28 138 26 158 C22 180 16 202 13 222 "
       "C8 230 5 244 7 256 C9 262 13 262 14 256 L16 246 C18 252 21 253 23 249 "
       "C25 240 26 232 25 224 C30 204 36 182 42 162 C46 146 50 128 53 114 "
       "C58 132 63 152 66 176 C63 188 61 198 61 210 C58 240 60 272 66 300 "
       "C64 310 64 318 66 326 C62 350 66 380 73 400 C69 412 62 424 66 430 "
       "C74 434 86 434 92 428 C94 418 92 408 90 400 C93 380 95 350 93 326 "
       "C93 316 93 308 94 300 C98 272 100 244 100 220")

FRONT = {  # id: halbe Form (linke Bildhälfte)
    'hals_vorne': "M90 46 C92 53 95 60 98 66 L100 66 L100 60 C97 55 95 50 94 46 Z",
    'schulter_vorne': "M60 72 C47 75 37 84 35 98 C34 108 38 116 44 121 C48 108 54 96 62 88 C64 82 63 76 60 72 Z",
    'brust': "M65 76 C75 72 88 72 98 74 L98 110 C90 118 77 120 68 115 C62 110 61 100 63 92 C64 86 64 80 65 76 Z",
    'oberarm_vorne': "M47 122 C40 128 32 142 28 156 C30 162 37 163 42 160 C46 146 50 132 53 117 C51 117 49 119 47 122 Z",
    'unterarm': "M29 164 C24 180 19 200 16 218 C19 222 23 222 25 220 C29 202 35 182 40 166 C37 161 32 160 29 164 Z",
    'bauch_seitlich': "M62 120 C68 121 74 123 79 126 L80 186 C76 189 72 189 68 187 C67 166 65 142 62 120 Z",
    'hueftbeuger': "M63 194 C72 194 80 198 86 204 C90 209 94 214 97 219 C88 220 79 217 72 212 C67 206 64 200 63 194 Z",
    'oberschenkel_vorne': "M63 215 C70 222 77 226 84 228 C85 252 84 276 83 296 C79 300 73 300 69 296 C62 278 60 246 63 215 Z",
    'oberschenkel_innen': "M87 228 C91 226 95 224 99 222 C99 244 97 264 92 284 C88 270 86 250 87 228 Z",
    'schienbein': "M69 330 C67 350 69 374 73 394 C76 396 80 396 82 394 C82 374 81 350 79 330 C76 326 72 326 69 330 Z",
    'fuss': "M68 408 C64 416 65 426 70 429 C78 431 86 430 89 426 C89 418 88 410 87 404 L72 404 C70 405 69 406 68 408 Z",
}
FRONT_CENTER = {
    'bauch': "M82 120 C90 118 110 118 118 120 L118 188 C114 203 106 212 100 214 C94 212 86 203 82 188 Z",
}
FRONT_DECO = ["M86 140 L114 140", "M86 158 L114 158", "M86 176 L114 176", "M100 122 L100 210"]

BACK = {
    'nacken': "M91 52 C91 58 90 62 86 64 C77 67 68 69 61 72 C70 77 80 80 90 81 C94 76 97 71 100 69 L100 52 Z",
    'schulter_hinten': "M60 74 C47 77 37 86 35 100 C34 109 38 116 44 121 C48 109 54 98 61 91 C63 85 62 78 60 74 Z",
    'seitlicher_ruecken': "M62 95 C65 90 68 88 72 87 C80 106 89 123 95 140 C93 160 89 176 85 188 C78 186 72 182 68 178 C66 150 64 120 62 95 Z",
    'oberarm_hinten': "M47 122 C40 128 32 142 28 156 C30 162 37 163 42 160 C46 146 50 132 53 117 C51 117 49 119 47 122 Z",
    'unterarm': "M29 164 C24 180 19 200 16 218 C19 222 23 222 25 220 C29 202 35 182 40 166 C37 161 32 160 29 164 Z",
    'gesaess': "M64 196 C74 191 90 191 98 196 C99 211 99 226 96 238 C88 243 75 243 68 236 C63 224 62 208 64 196 Z",
    'oberschenkel_hinten': "M65 244 C74 249 88 249 96 244 C96 264 94 283 90 297 C84 301 76 301 70 297 C63 280 62 262 65 244 Z",
    'wade': "M68 328 C63 342 65 358 70 370 C74 374 83 374 88 370 C93 358 95 342 90 328 C84 323 74 323 68 328 Z",
}
BACK_CENTER = {
    'oberer_ruecken': "M74 84 C86 82 114 82 126 84 C119 102 110 120 100 136 C90 120 81 102 74 84 Z",
    'unterer_ruecken': "M88 152 C92 147 96 143 100 141 C104 143 108 147 112 152 C114 166 116 179 117 191 C111 195 105 196 100 196 C95 196 89 195 83 191 C84 179 86 166 88 152 Z",
}
BACK_DECO = []

PAIRED = {'hals_vorne', 'nacken', 'brust', 'schulter_vorne', 'schulter_hinten', 'seitlicher_ruecken', 'oberarm_vorne',
          'oberarm_hinten', 'unterarm', 'bauch_seitlich', 'hueftbeuger', 'gesaess', 'oberschenkel_vorne',
          'oberschenkel_innen', 'oberschenkel_hinten', 'wade', 'schienbein', 'fuss'}

def svg(view, halves, centers, deco, left_side, preview):
    right_side = 'rechts' if left_side == 'links' else 'links'
    bg = '<rect width="200" height="440" fill="#111111"/>' if preview else ''
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 440" data-ansicht="{view}">',
             f'<!-- Move Well Körpermodell ({view}). Eigene Zeichnung, Lizenz: CC0 (Projektteam). -->',
             f'<!-- Seiten: linke Bildhälfte = Körperseite "{left_side}" -->', bg,
             '<g id="silhouette" fill="#1c1c1c" stroke="#ffffff" stroke-width="1.6" stroke-linejoin="round">',
             f'<path d="{SIL}"/>', f'<path d="{mirror(SIL)}"/>', '</g>',
             '<g id="muskeln" fill="#6b6b6b" stroke="#ffffff" stroke-width="1.4" stroke-linejoin="round">']
    for mid, d in halves.items():
        assert mid in PAIRED, mid
        parts.append(f'<path id="{mid}_{left_side}" d="{d}"/>')
        parts.append(f'<path id="{mid}_{right_side}" d="{mirror(d)}"/>')
    for mid, d in centers.items():
        parts.append(f'<path id="{mid}" d="{d}"/>')
    parts.append('</g>')
    parts.append('<g id="deko" fill="none" stroke="#ffffff" stroke-width="1.2" stroke-linecap="round">')
    for d in deco:
        parts.append(f'<path d="{d}"/>')
    parts.append('</g></svg>')
    return '\n'.join(p for p in parts if p)

if __name__ == '__main__':
    outdir, preview = sys.argv[1], len(sys.argv) > 2
    os.makedirs(outdir, exist_ok=True)
    open(os.path.join(outdir, 'body_front.svg'), 'w').write(svg('vorne', FRONT, FRONT_CENTER, FRONT_DECO, 'rechts', preview))
    open(os.path.join(outdir, 'body_back.svg'), 'w').write(svg('hinten', BACK, BACK_CENTER, BACK_DECO, 'links', preview))
