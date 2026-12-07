#!/usr/bin/env python3
"""Rasterises the dsh-pro launcher icons from the brand masters in assets/brand/.

Run from app/:

    python3 tool/make_launcher_icons.py [--preview /tmp/logo.png]

Everything else that shows the mark (the drawer lockup, the welcome page, the
update sheet) draws `lib/ui/shell/brand_glyph.g.dart`, which
`tool/make_brand_mark.py` generates from the same SVG. This script is the raster
side of that pair: it reads `glyph-light.svg` and `tile.svg`, draws them with an
analytic scanline rasteriser (anti-aliased, 4 sub-rows per pixel) and writes

    mipmap-<density>/ic_launcher.png             legacy square icon
    mipmap-<density>/ic_launcher_round.png       legacy round icon
    mipmap-<density>/ic_launcher_foreground.png  adaptive foreground (108 grid)
    mipmap-<density>/ic_launcher_{frost,ink,night}[_round].png

Pure Python: no Pillow, no cairosvg. The PNG encoder is zlib + struct.
"""
import math
import os
import re
import struct
import sys
import zlib

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(APP, 'tool'))
import make_brand_mark as mbm  # noqa: E402  (paths/gradients/flatten live there)

RES = os.path.join(APP, 'android', 'app', 'src', 'main', 'res')
GRID = 108
DENSITIES = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
SS = 4  # sub-rows per pixel


# ── colour ───────────────────────────────────────────────────────────────────
def hex_rgb(value):
    return tuple(int(value[i:i + 2], 16) for i in (1, 3, 5))


def gradient_at(g, x, y):
    """Colour of gradient [g] (grid coordinates) at grid point (x, y)."""
    offsets, cols = [o for o, _ in g['stops']], [hex_rgb(c) for _, c in g['stops']]
    if g['kind'] == 'linear':
        (x1, y1), (x2, y2) = g['p1'], g['p2']
        dx, dy = x2 - x1, y2 - y1
        length = dx * dx + dy * dy
        t = 0.0 if length == 0 else ((x - x1) * dx + (y - y1) * dy) / length
    else:
        cx, cy = g['c']
        radius = g['r'] or 1.0
        if 'matrix' in g:
            sa, _, _, sd, e, h = g['matrix']
            cx, cy, radius = cx * sa + e, cy * sd + h, radius * sa
        t = math.hypot(x - cx, y - cy) / radius
    t = min(1.0, max(0.0, t))
    for i in range(len(offsets) - 1):
        t0, c0 = offsets[i], cols[i]
        t1, c1 = offsets[i + 1], cols[i + 1]
        if t <= t1 or i == len(offsets) - 2:
            k = 0.0 if t1 == t0 else (t - t0) / (t1 - t0)
            k = min(1.0, max(0.0, k))
            return tuple(c0[j] + (c1[j] - c0[j]) * k for j in range(3))
    return cols[-1]


def mix(dst, src, alpha):
    return tuple(dst[j] + (src[j] - dst[j]) * alpha for j in range(3))


# ── rasterising ──────────────────────────────────────────────────────────────
def edges(poly):
    return list(zip(poly, poly[1:] + poly[:1]))


def spans_at(edge_list, y):
    xs = []
    for (x0, y0), (x1, y1) in edge_list:
        if (y0 <= y < y1) or (y1 <= y < y0):
            xs.append(x0 + (y - y0) / (y1 - y0) * (x1 - x0))
    xs.sort()
    return [(xs[i], xs[i + 1]) for i in range(0, len(xs) - 1, 2)]


def coverage(polys, size):
    """[size×size] coverage 0..1 of the shape's subpaths (grid coordinates)."""
    scale = size / GRID
    edge_list = []
    for poly in polys:
        edge_list += [((x0 * scale, y0 * scale), (x1 * scale, y1 * scale)) for (x0, y0), (x1, y1) in edges(poly)]
    rows = [[0.0] * size for _ in range(size)]
    for py in range(size):
        acc = [0.0] * (size + 1)
        for s in range(SS):
            y = py + (s + 0.5) / SS
            for a, b in spans_at(edge_list, y):
                pa, pb = max(0.0, a), min(float(size), b)
                if pb <= pa:
                    continue
                ia, ib = int(math.floor(pa)), int(math.floor(pb))
                weight = 1.0 / SS
                if ia == ib:
                    acc[ia] += (pb - pa) * weight
                    continue
                acc[ia] += (ia + 1 - pa) * weight
                for i in range(ia + 1, ib):
                    acc[i] += weight
                if ib < size:
                    acc[ib] += (pb - ib) * weight
        rows[py] = [min(1.0, v) for v in acc[:size]]
    return rows


def paint(canvas, cov, color):
    """Composite [color](x, y) → rgb onto [canvas] through coverage [cov]."""
    size = len(canvas)
    scale = size / GRID
    for py in range(size):
        row, c_row = canvas[py], cov[py]
        for px in range(size):
            a = c_row[px]
            if a <= 0.002:
                continue
            x, y = (px + 0.5) / scale, (py + 0.5) / scale
            row[px] = mix(row[px], color(x, y), a)
    return canvas


def sheen(canvas, cov, strength=0.42, top=0.42, bottom=0.92):
    """The glass highlight: brighter near the top edge of the shape."""
    size = len(canvas)
    for py in range(size):
        row, c_row = canvas[py], cov[py]
        v = py / max(1, size - 1)
        if v > bottom:
            continue
        k = (1.0 - (v - top) / (bottom - top)) if v > top else 1.0
        k = min(1.0, max(0.0, k)) ** 1.6 * strength
        for px in range(size):
            if c_row[px] > 0.002:
                row[px] = mix(row[px], (255.0, 255.0, 255.0), c_row[px] * k)
    return canvas


def circle_poly(cx, cy, r, n=64):
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def squircle_poly(cx, cy, half, exponent=4.6, n=256):
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        ct, st = math.cos(t), math.sin(t)
        r = (abs(ct) ** exponent + abs(st) ** exponent) ** (-1.0 / exponent)
        pts.append((cx + half * r * ct, cy + half * r * st))
    return pts


# ── PNG ─────────────────────────────────────────────────────────────────────
def write_png(path, rgba):
    height, width = len(rgba), len(rgba[0])
    raw = bytearray()
    for row in rgba:
        raw.append(0)
        for r, g, b, a in row:
            raw += bytes((int(max(0, min(255, round(r)))),
                          int(max(0, min(255, round(g)))),
                          int(max(0, min(255, round(b)))),
                          int(max(0, min(255, round(a))))))

    def chunk(tag, data):
        body = tag + data
        return struct.pack('>I', len(data)) + body + struct.pack('>I', zlib.crc32(body) & 0xFFFFFFFF)

    header = struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0)
    png = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', header) +
           chunk(b'IDAT', zlib.compress(bytes(raw), 9)) + chunk(b'IEND', b''))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as handle:
        handle.write(png)


def flatten_canvas(size, fill=(0, 0, 0, 0)):
    return [[(float(fill[0]), float(fill[1]), float(fill[2])) for _ in range(size)] for _ in range(size)], \
           [[float(fill[3])] * size for _ in range(size)]


def to_rgba(canvas, alpha_rows):
    return [[(*canvas[y][x], alpha_rows[y][x] * 255.0) for x in range(len(canvas))]
            for y in range(len(canvas))]


# ── the icon ────────────────────────────────────────────────────────────────
class Mark:
    """One parsed copy of the brand masters, pre-flattened."""

    def __init__(self, shape_paths, shape_grads, tile_paths, tile_grads):
        self.glyph = {key: mbm.flatten(shape_paths[key]) for key in ('body', 'fin', 'belly', 'bubble')}
        self.grad = {key: shape_grads[key] for key in ('tail', 'fin', 'belly', 'bubble')}
        self.tile = mbm.flatten(tile_paths['tile'])
        self.tile_grad = tile_grads['tile-bg']

    def draw_glyph(self, canvas, alpha, size, tint=None, opacity=1.0):
        for key, gradient in (('body', 'tail'), ('fin', 'fin'), ('belly', 'belly'), ('bubble', 'bubble')):
            cov = coverage(self.glyph[key], size)
            if tint is None:
                g = self.grad[gradient]
                paint(canvas, cov, lambda x, y, g=g: gradient_at(g, x, y))
            else:
                paint(canvas, cov, lambda x, y, t=tint: t)
            for py in range(size):
                a_row = alpha[py]
                c_row = cov[py]
                for px in range(size):
                    if c_row[px] > 0:
                        a_row[px] = min(1.0, a_row[px] + c_row[px] * opacity)
        sheen(canvas, coverage(self.glyph['body'], size), strength=0.30, top=0.30, bottom=0.62)

    def draw_tile(self, canvas, alpha, size, tint=None):
        cov = coverage(self.tile, size)
        if tint is None:
            paint(canvas, cov, lambda x, y: gradient_at(self.tile_grad, x, y))
        else:
            c, c2 = tint
            paint(canvas, cov, lambda x, y: mix(c, c2, min(1.0, max(0.0, (x - 14) / 74.0))))
        for py in range(size):
            for px in range(size):
                if cov[py][px] > 0:
                    alpha[py][px] = max(alpha[py][px], cov[py][px])


def rounded_mask(size, round_icon):
    """The legacy icons' own outline: a squircle, or a circle when [round_icon]."""
    poly = circle_poly(54, 54, 54) if round_icon else squircle_poly(54, 54, 54, exponent=4.2)
    return coverage([poly], size)


def build(mark, size, kind, variant='default'):
    canvas, alpha = flatten_canvas(size)
    tints = {
        'frost': ((238.0, 245.0, 255.0), (150.0, 190.0, 245.0)),
        'ink': ((44.0, 48.0, 58.0), (18.0, 22.0, 30.0)),
        'night': ((28.0, 34.0, 52.0), (10.0, 14.0, 26.0)),
    }
    tint = tints.get(variant)
    if kind in ('square', 'round'):
        # Legacy icons are full-bleed: a squircle (or a circle) over the whole 108 grid,
        # filled with the tile's gradient, the glyph inside.
        shape = circle_poly(54, 54, 54) if kind == 'round' else squircle_poly(54, 54, 54, exponent=4.2)
        cov = coverage([shape], size)
        if tint is None:
            paint(canvas, cov, lambda x, y: gradient_at(mark.tile_grad, x, y))
        else:
            c, c2 = tint
            paint(canvas, cov, lambda x, y: mix(c, c2, min(1.0, max(0.0, (x - 14) / 74.0))))
        for py in range(size):
            row = alpha[py]
            for px in range(size):
                row[px] = cov[py][px]
        mark.draw_glyph(canvas, alpha, size,
                        tint=None if variant in ('default', 'night') else (255.0, 255.0, 255.0),
                        opacity=0.92 if variant != 'default' else 1.0)
    else:  # adaptive foreground: the glyph alone, transparent
        mark.draw_glyph(canvas, alpha, size,
                        tint=(255.0, 255.0, 255.0) if variant != 'default' else None,
                        opacity=0.96 if variant != 'default' else 1.0)
    return to_rgba(canvas, alpha)


def main():
    light_svg = mbm.read('glyph-light.svg')
    tile_svg = mbm.read('tile.svg')
    global paths, grads, tile_paths, tile_grads
    paths = {
        'body': mbm.paths(light_svg)['body'],
        'fin': mbm.paths(light_svg)['fin-layer'],
        'belly': mbm.paths(light_svg)['belly-layer'],
        'bubble': mbm.paths(light_svg)['bubble-layer'],
    }
    grads = mbm.gradients(light_svg)
    tile_paths = mbm.paths(tile_svg)
    tile_grads = mbm.gradients(tile_svg)
    mark = Mark(paths, grads, tile_paths, tile_grads)

    preview = None
    if '--preview' in sys.argv:
        preview = sys.argv[sys.argv.index('--preview') + 1]

    for folder, size in DENSITIES.items():
        out = os.path.join(RES, f'mipmap-{folder}')
        write_png(os.path.join(out, 'ic_launcher.png'), build(mark, size, 'square'))
        write_png(os.path.join(out, 'ic_launcher_round.png'), build(mark, size, 'round'))
        write_png(os.path.join(out, 'ic_launcher_foreground.png'), build(mark, size, 'foreground'))
        for variant in ('frost', 'ink', 'night'):
            write_png(os.path.join(out, f'ic_launcher_{variant}.png'), build(mark, size, 'square', variant))
            write_png(os.path.join(out, f'ic_launcher_{variant}_round.png'), build(mark, size, 'round', variant))
            write_png(os.path.join(out, f'ic_launcher_{variant}_foreground.png'),
                      build(mark, size, 'foreground', variant))
        print(f'wrote mipmap-{folder} ({size}px)')

    if preview:
        write_png(preview, build(mark, 384, 'square'))
        print(f'preview: {preview}')


if __name__ == '__main__':
    main()
