"""Phase 5D Forge Tempering Stress Test (Lv0, Lv2, Lv3, Lv5) & 6-Archetype Economy Simulation.
Archetypes: casual, manual, auto_train, optimal, minimalist, rebirth_player.
Horizons: 20m, 60m, and multi-Rebirth (R1-R8).
"""
import math

W1_BASE = 1
W2_BASE = 5
W2_UNLOCK_TOTAL_WINS = 150

GLOVES_P = [60, 240, 900, 3200, 11000, 35000, 110000, 340000, 1050000, 3200000]
GLOVES_B = [1, 3, 6, 11, 18, 28, 42, 62, 90, 130]
MULT_P   = [200, 800, 3000, 10500, 35000, 95000, 290000, 880000, 2600000, 7800000]
MULT_V   = [1.4, 1.9, 2.6, 3.6, 5.0, 6.5, 8.5, 11.0, 14.5, 19.0]
AUTO_P   = 500
W2_EQUIP = [(25000, 500, 8), (120000, 2500, 14), (600000, 8000, 24)]
TEMPER_P = [50000, 250000, 1250000, 6000000, 30000000]

TIERS = [(1, 0, 1.0), (2, 35, 2.2), (3, 500, 5.0)]
WALLS = [
    (1, "W1_Wood",          0,     20,    25,   1,  6),
    (1, "W1_Brick",        35,    150,    80,   2,  8),
    (1, "W1_Steel",       150,    850,   250,   5, 10),
    (1, "W1_Emerald",     500,   4500,   850,  15, 12),
    (1, "W1_Obsidian",   2000,  24000,  3000,  40, 15),
    (2, "W2_Basalt",      200,   2500,   450,   8,  8),
    (2, "W2_MagmaBrick",  500,  10000,  1100,  16, 10),
    (2, "W2_Titanium",   1200,  38000,  2800,  30, 12),
    (2, "W2_SolarCrys",  3000, 140000,  7000,  60, 16),
    (2, "W2_CoreReact",  7500, 500000, 18000, 110, 22),
]

def reb_str(r): return math.floor(5000 * (2.2 ** r))
def reb_wins(r): return math.floor(200 * (1.8 ** r))
def reb_mult(r): return 1.65 ** r

def sim(archetype, max_sec=1200, fixed_temper=None):
    s, c, w, tw, r = 0, 0, 0, 0, 0
    g, m, eq = 0, 0, 0
    temp = fixed_temper if fixed_temper is not None else 0
    auto, auto_on = False, False
    cur_world, w2_unlocked = 1, False
    earned, spent = 0, 0
    t, dt = 0.0, 0.1
    next_train, next_wall = 0.0, 0.0
    respawn = [0.0] * len(WALLS)
    hp = [wl[3] for wl in WALLS]
    reb_times = {}

    def str_per_punch(gl, ml, eql):
        base = W1_BASE if cur_world == 1 else (W2_EQUIP[eql - 1][2] if eql > 0 else W2_BASE)
        gb = GLOVES_B[gl - 1] if gl > 0 else 0
        mv = MULT_V[ml - 1] if ml > 0 else 1.0
        return max(1, int(round((base + gb) * mv * reb_mult(r))))

    def wall_dmg():
        tier = TIERS[0]
        for tr in TIERS:
            if s >= tr[1]: tier = tr
        return max(1, int(round((2 + s * 0.5 * tier[2]) * (1.0 + 0.08 * temp))))

    def try_buy():
        nonlocal c, g, m, eq, temp, auto, auto_on, spent
        if archetype == "minimalist":
            # Buys only cheap Gloves up to Lv4 & Mult up to Lv3, skips expensive sinks
            if g < 4 and c >= GLOVES_P[g]:
                c -= GLOVES_P[g]; spent += GLOVES_P[g]; g += 1
            elif m < 3 and c >= MULT_P[m]:
                c -= MULT_P[m]; spent += MULT_P[m]; m += 1
            return
        max_g = 10 if w2_unlocked else 5
        max_m = 10 if w2_unlocked else 5
        if archetype == "auto_train" and not auto and c >= AUTO_P:
            c -= AUTO_P; spent += AUTO_P; auto = True; auto_on = True; return
        cands = []
        cur_gain = str_per_punch(g, m, eq)
        if g < max_g and c >= GLOVES_P[g]:
            cands.append(((str_per_punch(g + 1, m, eq) - cur_gain) / GLOVES_P[g], "g", GLOVES_P[g]))
        if m < max_m and c >= MULT_P[m]:
            cands.append(((str_per_punch(g, m + 1, eq) - cur_gain) / MULT_P[m], "m", MULT_P[m]))
        if w2_unlocked and eq < len(W2_EQUIP):
            cost, req_s, _ = W2_EQUIP[eq]
            if c >= cost and s >= req_s:
                cands.append(((str_per_punch(g, m, eq + 1) - cur_gain) / cost, "eq", cost))
        if fixed_temper is None and w2_unlocked and temp < len(TEMPER_P) and c >= TEMPER_P[temp]:
            cands.append((0.00018, "temp", TEMPER_P[temp]))
        if not auto and c >= AUTO_P and archetype in ("optimal", "auto_train", "rebirth_player"):
            cands.append((0.004, "a", AUTO_P))
        if cands:
            cands.sort(reverse=True)
            _, k, cost = cands[0]
            c -= cost; spent += cost
            if k == "g": g += 1
            elif k == "m": m += 1
            elif k == "eq": eq += 1
            elif k == "temp": temp += 1
            elif k == "a": auto = True; auto_on = True

    while t <= max_sec:
        t = round(t + dt, 2)
        for i, wl in enumerate(WALLS):
            if hp[i] <= 0 and t >= respawn[i]:
                hp[i] = wl[3]

        if not w2_unlocked and tw >= W2_UNLOCK_TOTAL_WINS:
            w2_unlocked = True; cur_world = 2

        if archetype == "rebirth_player" and s >= reb_str(r) and w >= reb_wins(r):
            w -= reb_wins(r); r += 1
            s, c, g, m, eq = 0, 0, 0, 0, 0
            auto_on = auto
            reb_times[f"R{r}"] = t
            continue

        bw = -1
        for i, wl in enumerate(WALLS):
            if wl[0] == cur_world and s >= wl[2] and t >= respawn[i]:
                bw = i

        want_wall = bw >= 0 and (
            (archetype in ("optimal", "rebirth_player") and (not w2_unlocked or w < reb_wins(r) or c < 600000))
            or (int(t) % 24 < 9)
        )
        if want_wall and t >= next_wall:
            next_wall = t + (0.65 if archetype == "casual" else 0.45)
            hp[bw] -= wall_dmg()
            if hp[bw] <= 0:
                cash_gain = int(round(WALLS[bw][4] * (1.0 + 0.05 * temp)))
                c += cash_gain; earned += cash_gain
                w += WALLS[bw][5]; tw += WALLS[bw][5]
                respawn[bw] = t + WALLS[bw][6]
                try_buy()
        elif t >= next_train:
            if archetype == "casual": cd = 0.68
            elif archetype == "auto_train" and auto_on: cd = 0.75
            elif archetype == "manual": cd = 0.46
            elif archetype == "minimalist": cd = 0.50
            else: cd = 0.40
            next_train = t + cd
            s += str_per_punch(g, m, eq)
            try_buy()

    return {
        "s": s, "c": c, "earned": earned, "spent": spent,
        "util": (spent / max(1, earned)) * 100.0,
        "w": w, "tw": tw, "r": r, "g": g, "m": m, "eq": eq, "temp": temp,
        "reb_times": reb_times,
    }

print("=== 1. FORGE TEMPERING STRESS TEST (60m Multi-Rebirth R1-R8: Lv0 vs Lv2 vs Lv3 vs MAX Lv5) ===")
for lvl in (0, 2, 3, 5):
    d = sim("rebirth_player", max_sec=3600, fixed_temper=lvl)
    rt = ", ".join(f"{k}={v/60:.1f}m" for k, v in d["reb_times"].items())
    print(f"Temper Lv{lvl} (+{lvl*8:2d}% dmg, +{lvl*5:2d}% cash) | R={d['r']} | Earned=${d['earned']:10,d} Rem=${d['c']:9,d} | STR={d['s']:10,d} | {rt}")

print("\n=== 2. 6-ARCHETYPE SIMULATION @ 20 MINUTES ===")
for arch in ("casual", "manual", "auto_train", "optimal", "minimalist", "rebirth_player"):
    d = sim(arch, max_sec=1200)
    print(f"{arch:15s} | Earned=${d['earned']:9,d} Spent=${d['spent']:9,d} Rem=${d['c']:8,d} ({d['util']:5.1f}%) | STR={d['s']:9,d} | R={d['r']} G={d['g']:2d} M={d['m']:2d} Eq={d['eq']} Tmp={d['temp']}")

print("\n=== 3. 6-ARCHETYPE SIMULATION @ 60 MINUTES ===")
for arch in ("casual", "manual", "auto_train", "optimal", "minimalist", "rebirth_player"):
    d = sim(arch, max_sec=3600)
    print(f"{arch:15s} | Earned=${d['earned']:10,d} Spent=${d['spent']:10,d} Rem=${d['c']:9,d} ({d['util']:5.1f}%) | STR={d['s']:10,d} | R={d['r']} G={d['g']:2d} M={d['m']:2d} Eq={d['eq']} Tmp={d['temp']}")
