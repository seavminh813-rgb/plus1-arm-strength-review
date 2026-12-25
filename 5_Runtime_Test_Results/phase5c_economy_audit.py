"""Phase 5C World 2 Economy & Long-Term Forge Tempering Inflation Audit.
Simulates 5 archetypes (new_player, manual, auto_train, optimal, rebirth_player)
over 20-minute AND 60-minute multi-Rebirth horizons across 3 configurations:
  1. BASELINE_5A (W1 upgrades only = $65,400 max sink)
  2. HARDENED_NO_TEMPER (W2 Gloves Lv6-10 + Mult Lv6-10 + W2 Equipment, NO permanent Tempering)
  3. HARDENED_WITH_TEMPER (+ Permanent Forge Tempering Lv1-5: +8% wall dmg, +5% cash/lvl)
"""
import math

W1_BASE = 1
W2_BASE = 5
W2_UNLOCK_TOTAL_WINS = 150

GLOVES_P_W1 = [60, 240, 900, 3200, 11000]
GLOVES_B_W1 = [1, 3, 6, 11, 18]
MULT_P_W1   = [200, 800, 3000, 10500, 35000]
MULT_V_W1   = [1.4, 1.9, 2.6, 3.6, 5.0]
AUTO_P      = 500

# Proposed W2 temporary upgrades
GLOVES_P_W2 = GLOVES_P_W1 + [35000, 110000, 340000, 1050000, 3200000]
GLOVES_B_W2 = GLOVES_B_W1 + [28, 42, 62, 90, 130]
MULT_P_W2   = MULT_P_W1   + [95000, 290000, 880000, 2600000, 7800000]
MULT_V_W2   = MULT_V_W1   + [6.5, 8.5, 11.0, 14.5, 19.0]

# Proposed W2 station equipment (temporary per Rebirth): (Cost, ReqStr, BaseStr)
W2_EQUIP = [
    (25000,   500,  8),   # Volcanic Dumbbell
    (120000, 2500, 14),   # Magma Pull-Up Bar
    (600000, 8000, 24),   # Core Press Machine
]

# Proposed Permanent Forge Tempering Lv1-5 (+8% wall dmg, +5% cash/lvl)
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

def sim(archetype, mode="HARDENED_WITH_TEMPER", max_sec=1200):
    use_w2_sinks = (mode != "BASELINE_5A")
    use_temper = (mode == "HARDENED_WITH_TEMPER")

    s, c, w, tw, r = 0, 0, 0, 0, 0
    g, m, eq, temp = 0, 0, 0, 0
    auto, auto_on = False, False
    cur_world, w2_unlocked = 1, False
    earned, spent = 0, 0
    t, dt = 0.0, 0.1
    next_train, next_wall = 0.0, 0.0
    respawn = [0.0] * len(WALLS)
    hp = [wl[3] for wl in WALLS]
    reb_times = {}

    gp = GLOVES_P_W2 if use_w2_sinks else GLOVES_P_W1
    gb_arr = GLOVES_B_W2 if use_w2_sinks else GLOVES_B_W1
    mp = MULT_P_W2 if use_w2_sinks else MULT_P_W1
    mv_arr = MULT_V_W2 if use_w2_sinks else MULT_V_W1

    def str_per_punch(gl, ml, eql):
        base = W1_BASE if cur_world == 1 else (W2_EQUIP[eql - 1][2] if (use_w2_sinks and eql > 0) else W2_BASE)
        gb = gb_arr[gl - 1] if gl > 0 else 0
        mv = mv_arr[ml - 1] if ml > 0 else 1.0
        return max(1, int(round((base + gb) * mv * reb_mult(r))))

    def wall_dmg():
        tier = TIERS[0]
        for tr in TIERS:
            if s >= tr[1]: tier = tr
        dmg_mult = 1.0 + (0.08 * temp if use_temper else 0.0)
        return max(1, int(round((2 + s * 0.5 * tier[2]) * dmg_mult)))

    def try_buy():
        nonlocal c, g, m, eq, temp, auto, auto_on, spent
        max_g = 10 if (use_w2_sinks and w2_unlocked) else 5
        max_m = 10 if (use_w2_sinks and w2_unlocked) else 5
        if archetype == "auto_train" and not auto and c >= AUTO_P:
            c -= AUTO_P; spent += AUTO_P; auto = True; auto_on = True; return
        cands = []
        cur_gain = str_per_punch(g, m, eq)
        if g < max_g and c >= gp[g]:
            cands.append(((str_per_punch(g + 1, m, eq) - cur_gain) / gp[g], "g", gp[g]))
        if m < max_m and c >= mp[m]:
            cands.append(((str_per_punch(g, m + 1, eq) - cur_gain) / mp[m], "m", mp[m]))
        if use_w2_sinks and w2_unlocked and eq < len(W2_EQUIP):
            cost, req_s, _ = W2_EQUIP[eq]
            if c >= cost and s >= req_s:
                cands.append(((str_per_punch(g, m, eq + 1) - cur_gain) / cost, "eq", cost))
        if use_temper and w2_unlocked and temp < len(TEMPER_P) and c >= TEMPER_P[temp]:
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
            next_wall = t + (0.65 if archetype == "new_player" else 0.45)
            hp[bw] -= wall_dmg()
            if hp[bw] <= 0:
                cash_gain = int(round(WALLS[bw][4] * (1.0 + (0.05 * temp if use_temper else 0.0))))
                c += cash_gain; earned += cash_gain
                w += WALLS[bw][5]; tw += WALLS[bw][5]
                respawn[bw] = t + WALLS[bw][6]
                try_buy()
        elif t >= next_train:
            if archetype == "new_player": cd = 0.68
            elif archetype == "auto_train" and auto_on: cd = 0.75
            elif archetype == "manual": cd = 0.46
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

print("=== 20-MINUTE ARCHETYPE BREAKDOWN (HARDENED_WITH_TEMPER) ===")
for arch in ("new_player", "manual", "auto_train", "optimal", "rebirth_player"):
    d = sim(arch, "HARDENED_WITH_TEMPER", 1200)
    print(f"{arch:15s} | Earned=${d['earned']:9,d} Spent=${d['spent']:9,d} Rem=${d['c']:7,d} ({d['util']:5.1f}%) | STR={d['s']:9,d} | R={d['r']} G={d['g']:2d} M={d['m']:2d} Eq={d['eq']} Tmp={d['temp']}")

print("\n=== 60-MINUTE MULTI-REBIRTH INFLATION CHECK (rebirth_player): TEMPERING vs NO TEMPERING ===")
for mode in ("BASELINE_5A", "HARDENED_NO_TEMPER", "HARDENED_WITH_TEMPER"):
    d = sim("rebirth_player", mode, 3600)
    rt = ", ".join(f"{k}={v/60:.1f}m" for k, v in d["reb_times"].items())
    print(f"{mode:21s} | R={d['r']} Tmp={d['temp']} | Earned=${d['earned']:10,d} Spent=${d['spent']:10,d} Rem=${d['c']:9,d} ({d['util']:5.1f}%) | STR={d['s']:10,d} | {rt}")
