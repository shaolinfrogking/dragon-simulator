import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = "/workspace/dragon-simulator/assets/textures"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(42)

def tileable_noise(size, octaves=4, seed=1):
    r = np.random.default_rng(seed)
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 0.5
    freq = 4
    for _ in range(octaves):
        grid = r.random((freq, freq)).astype(np.float32)
        im = Image.fromarray((grid * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
        acc += (np.asarray(im, dtype=np.float32) / 255.0) * amp
        amp *= 0.5
        freq = min(size, freq * 2)
    acc = (acc - acc.min()) / (acc.max() - acc.min() + 1e-6)
    return acc

def save_rgb(arr, name):
    arr = np.clip(arr, 0, 255).astype(np.uint8)
    Image.fromarray(arr, "RGB").save(os.path.join(OUT, name), optimize=True)

def save_rgba(arr, name):
    arr = np.clip(arr, 0, 255).astype(np.uint8)
    Image.fromarray(arr, "RGBA").save(os.path.join(OUT, name), optimize=True)

# ------------------------------------------------------------------
# 1. GLASS CURTAIN-WALL SKYSCRAPER (New York / Canary Wharf / Modern)
# ------------------------------------------------------------------
def make_glass_tower():
    S = 512
    albedo = np.zeros((S, S, 3), dtype=np.float32)
    emit = np.zeros((S, S, 3), dtype=np.float32)
    n_fine = tileable_noise(S, 4, seed=101)
    n_cloud = tileable_noise(S, 3, seed=102)

    # Base steel/glass frame colour
    albedo[:, :, 0] = 34 + n_fine * 14
    albedo[:, :, 1] = 44 + n_fine * 18
    albedo[:, :, 2] = 60 + n_fine * 22

    floors = 16
    cols = 12
    fh = S // floors
    cw = S // cols

    for fl in range(floors):
        y0 = fl * fh
        # Spandrel slab (darker horizontal structural band)
        albedo[y0:y0+7, :] = [24, 30, 40]
        albedo[y0+7:y0+9, :] = [64, 76, 94]  # metallic lip highlight

        # Office floor occupancy pattern (clusters of lit offices!)
        floor_busy = rng.random() < 0.72
        for c in range(cols):
            x0 = c * cw
            # Vertical mullion
            albedo[y0:y0+fh, x0:x0+4] = [20, 26, 36]
            albedo[y0:y0+fh, x0+4:x0+5] = [54, 66, 82]

            wy0, wy1 = y0 + 9, y0 + fh - 2
            wx0, wx1 = x0 + 5, x0 + cw - 1

            # Sky reflection gradient inside glass pane
            yy = np.linspace(0.0, 1.0, wy1 - wy0)[:, None]
            cloud_patch = n_cloud[wy0:wy1, wx0:wx1]
            glass_r = 46 + (1.0 - yy) * 42 + cloud_patch * 34
            glass_g = 62 + (1.0 - yy) * 48 + cloud_patch * 36
            glass_b = 86 + (1.0 - yy) * 62 + cloud_patch * 42
            albedo[wy0:wy1, wx0:wx1, 0] = glass_r
            albedo[wy0:wy1, wx0:wx1, 1] = glass_g
            albedo[wy0:wy1, wx0:wx1, 2] = glass_b

            # Subtle venetian blind / ceiling detail
            if rng.random() < 0.35:
                blind_h = int((wy1 - wy0) * rng.uniform(0.2, 0.55))
                albedo[wy0:wy0+blind_h, wx0:wx1] *= 0.65

            # Realistic office lighting
            lit_prob = 0.55 if floor_busy else 0.16
            if rng.random() < lit_prob:
                warm = rng.random() < 0.62
                bright = rng.uniform(0.55, 1.0)
                if warm:
                    ec = np.array([255, 206, 128], dtype=np.float32) * bright
                else:
                    ec = np.array([185, 224, 255], dtype=np.float32) * bright
                # Ceiling fluorescent / warm interior gradient (brighter top, darker desk bottom)
                grad = np.linspace(1.0, 0.42, wy1 - wy0)[:, None, None]
                emit[wy0:wy1, wx0:wx1] = ec[None, None, :] * grad
                # Silhouette of interior desk/partition
                if rng.random() < 0.45:
                    emit[wy1-6:wy1, wx0:wx1] *= 0.35

    save_rgb(albedo, "glass_tower_albedo.png")
    save_rgb(emit, "glass_tower_emit.png")

# ------------------------------------------------------------------
# 2. CLASSIC LONDON STONE / BRICK MASONRY
# ------------------------------------------------------------------
def make_stone_building():
    S = 512
    albedo = np.zeros((S, S, 3), dtype=np.float32)
    emit = np.zeros((S, S, 3), dtype=np.float32)
    n_stone = tileable_noise(S, 5, seed=201)
    n_grime = tileable_noise(S, 3, seed=202)

    # Warm Portland limestone / heritage brick base
    albedo[:, :, 0] = 138 + n_stone * 34 - n_grime * 24
    albedo[:, :, 1] = 126 + n_stone * 30 - n_grime * 22
    albedo[:, :, 2] = 110 + n_stone * 26 - n_grime * 18

    # Subtle ashlar stone block courses
    for y in range(0, S, 16):
        albedo[y:y+1, :] *= 0.80
    for row, y in enumerate(range(0, S, 16)):
        off = 16 if (row % 2 == 1) else 0
        for x in range(off, S, 32):
            albedo[y:y+16, x:min(S, x+1)] *= 0.84

    floors = 10
    cols = 8
    fh = S // floors
    cw = S // cols

    for fl in range(floors):
        y0 = fl * fh
        # Decorative stone cornice ledge
        albedo[y0:y0+4, :] *= 1.18
        albedo[y0+4:y0+7, :] *= 0.68
        for c in range(cols):
            x0 = c * cw
            # Recessed window frame
            wy0, wy1 = y0 + 11, y0 + fh - 6
            wx0, wx1 = x0 + 10, x0 + cw - 10
            # Stone sill & lintel
            albedo[wy0-3:wy0, wx0-3:wx1+3] *= 1.20
            albedo[wy1:wy1+3, wx0-3:wx1+3] *= 1.14
            # Dark interior glass
            albedo[wy0:wy1, wx0:wx1] = [22, 26, 34]
            # Mullion crossbars
            midx = (wx0 + wx1) // 2
            midy = (wy0 + wy1) // 2
            albedo[wy0:wy1, midx-1:midx+1] = [148, 138, 124]
            albedo[midy-1:midy+1, wx0:wx1] = [148, 138, 124]

            if rng.random() < 0.48:
                bright = rng.uniform(0.55, 1.0)
                ec = np.array([255, 194, 108], dtype=np.float32) * bright
                grad = np.linspace(0.75, 1.0, wy1 - wy0)[:, None, None]
                emit[wy0:wy1, wx0:wx1] = ec[None, None, :] * grad
                emit[wy0:wy1, midx-1:midx+1] = 0
                emit[midy-1:midy+1, wx0:wx1] = 0

    save_rgb(albedo, "stone_building_albedo.png")
    save_rgb(emit, "stone_building_emit.png")

# ------------------------------------------------------------------
# 3. TOKYO URBAN CONCRETE / GLASS / NEON FACADE
# ------------------------------------------------------------------
def make_tokyo_tower():
    S = 512
    albedo = np.zeros((S, S, 3), dtype=np.float32)
    emit = np.zeros((S, S, 3), dtype=np.float32)
    n_conc = tileable_noise(S, 4, seed=301)

    albedo[:, :, 0] = 48 + n_conc * 22
    albedo[:, :, 1] = 52 + n_conc * 24
    albedo[:, :, 2] = 66 + n_conc * 28

    floors = 16
    cols = 10
    fh = S // floors
    cw = S // cols

    neon_palette = [
        np.array([255, 70, 170], dtype=np.float32),
        np.array([70, 235, 255], dtype=np.float32),
        np.array([255, 210, 110], dtype=np.float32),
        np.array([150, 255, 195], dtype=np.float32),
    ]

    for fl in range(floors):
        y0 = fl * fh
        albedo[y0:y0+6, :] = [30, 34, 46]
        albedo[y0+6:y0+8, :] = [74, 82, 98]
        for c in range(cols):
            x0 = c * cw
            albedo[y0:y0+fh, x0:x0+4] = [26, 30, 42]
            wy0, wy1 = y0 + 8, y0 + fh - 3
            wx0, wx1 = x0 + 5, x0 + cw - 2
            albedo[wy0:wy1, wx0:wx1] = [32, 42, 62]
            if rng.random() < 0.60:
                if rng.random() < 0.22:
                    ec = neon_palette[rng.integers(0, len(neon_palette))] * rng.uniform(0.75, 1.0)
                else:
                    ec = np.array([220, 235, 255], dtype=np.float32) * rng.uniform(0.55, 0.95)
                grad = np.linspace(1.0, 0.55, wy1 - wy0)[:, None, None]
                emit[wy0:wy1, wx0:wx1] = ec[None, None, :] * grad

    # Vertical glowing neon signage strips on two edges
    for sx in [14, S - 26]:
        nc = neon_palette[rng.integers(0, 2)]
        albedo[40:S-40, sx:sx+10] = nc * 0.45
        emit[40:S-40, sx:sx+10] = nc * 0.95
        for gy in range(48, S - 48, 22):
            emit[gy:gy+4, sx:sx+10] *= 0.25

    save_rgb(albedo, "tokyo_tower_albedo.png")
    save_rgb(emit, "tokyo_tower_emit.png")

# ------------------------------------------------------------------
# 4. REALISTIC WET-SHEEN ASPHALT CITY ROAD GRID
# ------------------------------------------------------------------
def make_asphalt_road():
    S = 512
    n_grain = tileable_noise(S, 5, seed=401)
    n_puddle = tileable_noise(S, 3, seed=402)
    img = np.zeros((S, S, 3), dtype=np.float32)

    # Concrete urban block interior (pavement / courtyard)
    img[:, :, 0] = 56 + n_grain * 18
    img[:, :, 1] = 58 + n_grain * 18
    img[:, :, 2] = 64 + n_grain * 20

    # Subtle paving slab grid inside block
    for p in range(0, S, 16):
        img[p:p+1, :] *= 0.90
        img[:, p:p+1] *= 0.90

    # Asphalt road bands along edges (forms seamless city blocks when tiled!)
    rw = 74  # half-road width on each side
    kerb = 10
    # Kerb border
    img[rw:rw+kerb, :] = [88, 88, 94]
    img[S-rw-kerb:S-rw, :] = [88, 88, 94]
    img[:, rw:rw+kerb] = [88, 88, 94]
    img[:, S-rw-kerb:S-rw] = [88, 88, 94]

    # Dark textured asphalt
    asphalt = np.stack([
        22 + n_grain * 14 + np.clip(n_puddle - 0.55, 0, 1) * 28,
        24 + n_grain * 14 + np.clip(n_puddle - 0.55, 0, 1) * 30,
        30 + n_grain * 16 + np.clip(n_puddle - 0.55, 0, 1) * 38,
    ], axis=-1)

    road_mask = np.zeros((S, S), dtype=bool)
    road_mask[:rw, :] = True
    road_mask[S-rw:, :] = True
    road_mask[:, :rw] = True
    road_mask[:, S-rw:] = True
    img[road_mask] = asphalt[road_mask]

    # Dashed lane dividers along road centres (edge 0 and edge S-1)
    for d in range(rw + 18, S - rw - 18, 36):
        img[0:3, d:d+18] = [195, 178, 128]
        img[S-3:S, d:d+18] = [195, 178, 128]
        img[d:d+18, 0:3] = [195, 178, 128]
        img[d:d+18, S-3:S] = [195, 178, 128]

    # Zebra crosswalk stripes near intersections
    for s in range(10, rw - 8, 12):
        img[s:s+6, rw+2:rw+14] = [185, 188, 195]
        img[S-s-6:S-s, rw+2:rw+14] = [185, 188, 195]
        img[s:s+6, S-rw-14:S-rw-2] = [185, 188, 195]
        img[S-s-6:S-s, S-rw-14:S-rw-2] = [185, 188, 195]

    save_rgb(img, "asphalt_road.png")

# ------------------------------------------------------------------
# 5. SEAMLESS WATER WAVE NORMAL MAP
# ------------------------------------------------------------------
def make_water_normal():
    S = 256
    h = tileable_noise(S, 5, seed=501) * 0.65 + tileable_noise(S, 4, seed=502) * 0.35
    gx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 6.0
    gy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 6.0
    nz = np.ones_like(h)
    ln = np.sqrt(gx*gx + gy*gy + nz*nz)
    nx = (gx / ln) * 0.5 + 0.5
    ny = (gy / ln) * 0.5 + 0.5
    nz = (nz / ln) * 0.5 + 0.5
    save_rgb(np.stack([nx * 255, ny * 255, nz * 255], axis=-1), "water_normal.png")

# ------------------------------------------------------------------
# 6. OVERLAPPING DARK EMERALD DRAGON SCALES
# ------------------------------------------------------------------
def make_dragon_scale():
    S = 512
    n_var = tileable_noise(S, 4, seed=601)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)

    # Hex-staggered overlapping teardrop reptilian scales
    rows = 18.0
    cols = 14.0
    sy = yy / S * rows
    row_i = np.floor(sy)
    sx = (xx / S * cols) + 0.5 * (row_i % 2.0)
    fx = sx - np.floor(sx) - 0.5
    fy = sy - row_i - 0.5

    # Shield / teardrop scale distance
    d = np.sqrt((fx * 1.15)**2 + (fy * 1.05)**2)
    edge = np.clip((0.52 - d) / 0.14, 0.0, 1.0)
    ridge = np.exp(-((fx * 4.5)**2)) * 0.25 * edge
    bevel = np.clip(1.0 - fy * 0.9, 0.25, 1.25) * edge

    # Deep forest / emerald green palette with dark crevices & jade specular ridges
    r = 10 + bevel * 24 + ridge * 34 + n_var * 12
    g = 36 + bevel * 78 + ridge * 68 + n_var * 24
    b = 20 + bevel * 38 + ridge * 36 + n_var * 14

    # Dark obsidian crevices between scales
    crevice = 0.22 + 0.78 * edge
    img = np.stack([r * crevice, g * crevice, b * crevice], axis=-1)
    save_rgb(img, "dragon_scale.png")

# ------------------------------------------------------------------
# 7. ORGANIC VEINED DARK-EMERALD DRAGON WING MEMBRANE
# ------------------------------------------------------------------
def make_dragon_wing():
    S = 512
    n_skin = tileable_noise(S, 5, seed=701)
    n_vein = tileable_noise(S, 4, seed=702)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S

    # Organic branching vein ridges
    v1 = np.abs(np.sin((xx * 6.0 + n_vein * 1.4) * math.pi))
    v2 = np.abs(np.sin((yy * 9.0 + xx * 3.0 + n_vein * 1.8) * math.pi))
    veins = np.clip(1.0 - np.minimum(v1, v2) * 7.5, 0.0, 1.0)

    # Leathery dark emerald membrane with subtle translucent jade-gold subsurface warmth
    r = 16 + n_skin * 22 + (1.0 - veins) * 18
    g = 46 + n_skin * 48 + (1.0 - veins) * 32 - veins * 22
    b = 24 + n_skin * 26 - veins * 14
    save_rgb(np.stack([r, g, b], axis=-1), "dragon_wing.png")

# ------------------------------------------------------------------
# 8. BILLOWING VOLUMETRIC FLAME PUFF & BLACK SMOKE PUFF
# ------------------------------------------------------------------
def make_billowing_puffs():
    S = 256
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S - 0.5
    dist = np.sqrt(xx*xx + yy*yy) * 2.0
    n1 = tileable_noise(S, 5, seed=801)
    n2 = tileable_noise(S, 4, seed=802)

    # Flame puff (bright incandescent core -> blazing orange -> fiery red edge)
    f_mask = np.clip(1.0 - dist * 1.05 + (n1 - 0.45) * 0.55, 0.0, 1.0)
    f_mask = (f_mask ** 1.45) * np.clip(1.0 - dist * 1.02, 0.0, 1.0)
    core = np.clip(1.0 - dist * 1.7 + (n2 - 0.5) * 0.3, 0.0, 1.0)
    fr = np.clip(255 * (0.85 + 0.15 * core), 0, 255)
    fg = np.clip(255 * (0.28 + 0.72 * (core ** 0.75)), 0, 255)
    fb = np.clip(255 * (0.04 + 0.80 * (core ** 2.2)), 0, 255)
    fa = np.clip(f_mask * 255.0 * 1.35, 0, 255)
    save_rgba(np.stack([fr, fg, fb, fa], axis=-1), "flame_puff.png")

    # Thick billowing dark smoke puff with subtle warm underside shading
    s_mask = np.clip(1.0 - dist * 1.02 + (n2 - 0.46) * 0.52, 0.0, 1.0)
    s_mask = (s_mask ** 1.25) * np.clip(1.0 - dist, 0.0, 1.0)
    shade = 0.55 + 0.45 * n1 - yy * 0.35
    sr = np.clip(38 * shade + 10, 14, 72)
    sg = np.clip(36 * shade + 8, 12, 68)
    sb = np.clip(38 * shade + 9, 14, 72)
    sa = np.clip(s_mask * 235.0, 0, 240)
    save_rgba(np.stack([sr, sg, sb, sa], axis=-1), "smoke_puff.png")

make_glass_tower()
make_stone_building()
make_tokyo_tower()
make_asphalt_road()
make_water_normal()
make_dragon_scale()
make_dragon_wing()
make_billowing_puffs()
print("ALL TEXTURES GENERATED OK")
