#!/usr/bin/env python3
"""خلية النجمة العشارية: زخرفة خماسية بخط واحد، تتكرر أفقيًا ورأسيًا بلا فاصل.

مضلعات عشرية متلامسة، ومن منتصف كل ضلع خطان يميلان عليه ٥٤°، فتنشأ نجوم
من عشرة رؤوس تحيط بها المخمسات.

الاستعمال: gen.py > tile.svg
ثم يُصوَّر tile.svg بمقاسه بخلفية شفافة إلى assets/images/ornament.png (‏٤ بكسل
لكل بكسل منطقي).
"""
import math

R = 30  # المسافة من مركز المضلع إلى ضلعه، بالبكسل المنطقي
SCALE = 4
STEP = math.pi / 5


def at(c, r, a):
    return c[0] + r * math.cos(a), c[1] + r * math.sin(a)


def path(points, close=False):
    return "M" + "L".join(f"{x:.3f} {y:.3f}" for x, y in points) + "Z" * close


def meet(ray, rays):
    """أقرب نقطة يلتقي عندها الخط بخط آخر على بعد متساوٍ من منبعيهما."""
    (m, a), best = ray, None
    for n, b in rays:
        det = math.sin(b - a)
        if math.dist(m, n) < 1e-6 or abs(det) < 1e-9:
            continue
        dx, dy = n[0] - m[0], n[1] - m[1]
        s = (dx * math.sin(b) - dy * math.cos(b)) / det
        t = (dx * math.sin(a) - dy * math.cos(a)) / det
        if s > 1e-6 and abs(s - t) < 1e-6 and (best is None or s < best):
            best = s
    return at(m, best, a) if best and best < 2 * R else None


def tile():
    w, h = 4 * R * math.sin(STEP), 4 * R * math.cos(STEP)
    centers = [(i * w, j * h) for i in range(-1, 3) for j in range(-1, 3)]
    centers += [((i + 0.5) * w, (j + 0.5) * h) for i in range(-1, 2) for j in range(-1, 2)]
    inner = R * math.cos(0.3 * math.pi) / math.cos(0.2 * math.pi)
    start = math.pi / 2 + STEP
    d, rays = "", []
    for c in centers:
        d += path([at(c, inner if i % 2 else R, start + i * STEP / 2) for i in range(20)], True)
        for i in range(10):
            t = start + i * STEP
            if any(math.dist(at(c, 2 * R, t), e) < 1e-6 for e in centers):
                continue  # الضلع مشترك مع مضلع مجاور
            rays += [(at(c, R, t), t + s * STEP) for s in (1, -1)]
    for ray in rays:
        end = meet(ray, rays)
        if end:
            d += path([ray[0], end])
    return w, h, d


if __name__ == "__main__":
    w, h, d = tile()
    print(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{round(w * SCALE)}" '
        f'height="{round(h * SCALE)}" viewBox="0 0 {w:.4f} {h:.4f}" '
        'preserveAspectRatio="none"><path fill="none" stroke="#FFE08A" '
        f'stroke-width="1" stroke-linejoin="round" d="{d}"/></svg>'
    )
