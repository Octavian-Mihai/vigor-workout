"""VIGOR's own movements, built from the closest ones in the library."""
from lib import *
import numpy as np
from gear import FRAME, STEEL, PAD, DARK, RUBBER, STRAP
import sets.a_squat as sq, sets.b_lunge as lu, sets.d_hinge as hg, sets.n_power as pw, sets.i_raise as ir, sets.g_push as gp, sets.c_legs as lg, sets.j_arms as ar

# --- Zercher: the bar sits in the elbow crooks
ZARM = dict(u=(-.02, -1, .50), el=(.2, -1, .2), eb=118, tw=40); ZERCHER = dict(fw=.075, **ZARM)
ZBAR = dict(prop='bar', held=None, af='c', load=.5, bar=(-.19, 0, -.16))
Z = 'q g.9 h.45 ad.4 co.6 ub.5 bi.4'
lu.lunge('Zercher Lunge', Z, {}, lu.fwd(lean=14), ZERCHER, **ZBAR)
lu.lunge('Zercher Reverse Lunge', Z, {}, lu.back(lean=16), ZERCHER, **ZBAR)
lu.split('Zercher Split Squat', Z, ZERCHER, **ZBAR)
lu.stepup('Zercher Step-Up', Z, ZERCHER, h=.36, **ZBAR)
ex('Zercher Deadlift', 'g h.9 lb.7 q.6 ub.5 bi.4', [dict(drop=.235, lean=58, nod=-8), dict(drop=.004, lean=0)], 4.2, REP, {**sq.FEET, **ZARM, 'fw': .115}, **ZBAR)
ex('Zercher Jefferson Curl', 'lb h.8 g.4 co.4 bi.3', [dict(drop=.002, lean=0, bend=0), dict(drop=.006, lean=16, bend=34, nod=30), dict(drop=.012, lean=60, bend=40, nod=24)], 6.4,
   [(0, 0), (.04, 0), (.24, 1), (.50, 2), (.56, 2), (.78, 1), (.97, 0), (1, 0)], {**hg.FT, **ZARM, 'fw': .075}, camera=(1, .22, .5), **{**ZBAR, 'load': .2})
hg.carry('Zercher Carry', 'co q.6 ub.7 bi.5 tp.5', ZARM, **ZBAR)

# --- squats
def ssb(g):
    R = lambda i: g.M[i][g.J.index('chest')][:, :3]
    at = lambda x, y, z: (lambda i: g.at('waist', i) + R(i) @ V(x, .44 + y, -.125 + z))
    g.rod(at(-.27, 0, 0), at(.27, 0, 0), .017, DARK)
    for s in (-1, 1):
        g.rod(at(s * .27, 0, 0), at(s * .40, -.10, .11), .017, DARK)
        g.rod(at(s * .40, -.10, .11), at(s * .98, -.10, .11), .017, STEEL)
        g.move(0, .42, .42, RUBBER, at(s * .58, -.10, .11), at(s * .66, -.10, .11))
        g.rod(at(s * .075, .02, .0), at(s * .11, .085, .12), .045, PAD)
        g.rod(at(s * .11, .085, .12), at(s * .12, -.04, .27), .045, PAD)
        k = 'L' if np.sign(g.at('gripL')[0]) == s else 'R'
        g.rod(at(s * .12, -.04, .27), lambda i, k=k: g.grip(k, i), .014, DARK)
    g.rod(at(-.075, .02, 0), at(.075, .02, 0), .045, PAD)
ex('Safety Bar Squat', 'q g.9 ad.5 lb.4 ub.4', [sq.UP, dict(drop=.240, lean=30)], 4.0, LOWER, {**sq.FEET, 'h': (-.07, -.13, .27), 'th': (0, 1, 0), 'el': (.5, -1, -.1)}, arm='ik', af='c', rig='grip', load=.7, gear=ssb)
PIV = V(0, .06, 1.95)
def long_landmine(g):
    d = lambda i: unit(g.mid(i) - PIV); L = max(np.linalg.norm(g.mid(i) - PIV) for i in range(g.n)) + .12
    g.rod(lambda i: PIV, lambda i: PIV + d(i) * (L - .42), .016)
    g.rod(lambda i: PIV + d(i) * (L - .42), lambda i: PIV + d(i) * L, .025)
    g.move(0, .42, .42, RUBBER, lambda i: PIV + d(i) * (L - .34), lambda i: PIV + d(i) * (L - .29))
    g.box([0, .015, PIV[2]], [.5, .03, .5], DARK); g.tube([0, .02, PIV[2]], [0, .09, PIV[2]], .035, FRAME)
def arc(y): return (.055, y, float(PIV[2] - np.sqrt(1.14 ** 2 + 1.65 ** 2 - (y - PIV[1]) ** 2)))
ex('Landmine Squat', 'q g.85 ad.5 co.4', [dict(drop=.004, lean=2, h=arc(1.20)), dict(drop=.11, lean=16, h=arc(1.05)), dict(drop=.225, lean=26, h=arc(.88))], 4.0,
   [(0, 0), (.04, 0), (.24, 1), (.44, 2), (.54, 2), (.74, 1), (.95, 0), (1, 0)], {**sq.FEET, 'th': (.1, 1, .15), 'el': (.55, -1, -.1)}, arm='ik', hand='w', rig='grip', gear=long_landmine, camera=(1, .22, .45))
def knee_cable(g):
    p = g.tower(1.55, .30, back=1, height=2.0); g.mat(-1.2, .9)
    for k in 'LR': g.cable(p, lambda i, k=k: g.at('ankle' + k, i))
ex('Reverse Squat', 'hf co.7 q.5', [dict(hfL=112, hfR=112, kbL=30, kbR=30), dict(hfL=196, hfR=196, kbL=118, kbR=118)], 3.6, REP, dict(hip=(0, .15, 0), lean=-90, nod=8, ha=3, u=(.3, -.02, -1), el=(1, 0, -.1), eb=8, tw=175),
   root='fix', leg='fk', lf='w', rig='palm', gear=knee_cable, camera=(1, .35, .5))

# --- posterior chain
def ghd(g):
    a = g.limb('R', .92, -.05, 0)
    g.tube([-.32, .46, .06], [.32, .46, .06], .10, PAD)
    g.tube([-.3, a[1] + .05, a[2]], [.3, a[1] + .05, a[2]], .04, PAD)
    g.box([0, a[1] - .02, a[2] - .10], [.55, .30, .04], FRAME)
    for z in (.06, a[2] - .10): g.beam([0, 0, z], [0, .45 if z > 0 else a[1], z], .08)
    g.box([0, .02, -.2], [.12, .04, 1.1], FRAME)
ex('Glute-Ham Raise', 'h g.5 ca.5 lb.3', [{**lg.nordic(2), **CHEST}, {**lg.nordic(84), **CHEST}], 4.6, (.05, .48, .54, .94), {**lg.NOR, 'pin': (0, .62, 0)}, root='pin', at='knees', leg='fk', af='c', gear=ghd, camera=(1, .2, .55))
ex('Seated Good Morning', 'lb h.6 g.7 ub.4', [dict(lean=-2), dict(lean=58, nod=-8)], 4.0, LOWER, {**SITTING, 'fw': .16, 'fo': 20, **back_bar()}, prop='bar', arm='bar', barf='back', load=.3, root='fix', gear=ir.bench_seat, camera=(1, .22, .6))

# --- Olympic and kettlebell
P = pw
P.seq('Clean', P.CM, [(0, P.FLOOR_), (.13, P.KNEE), (.22, P.POWER), (.28, P.EXT), (.335, P.HIGH), (.45, P.catch(.27, 16)), (.51, P.catch(.28, 16)), (.66, P.RACK), (.73, P.RACK), (.82, P.LOWR), (.88, P.TALL), (.94, P.KNEE)], 5.8, P.CB, **P.OL, quick=[(0.22, 0.45)])
BELL = {**P.OA, 'prop': 'kettlebell'}; RBELL = {**P.OA, 'prop': 'kettlebell-rack'}
LOWD = dict(drop=.06, lean=22, h=(-.04, -.56, .20))
P.seq('Kettlebell Snatch', 'g sd.8 tp.8 h.7 q.7 fd.6 co.4', P.onearm([(0, P.D0), (.18, P.D1), (.26, P.D2), (.335, P.D3), (.42, P.D4), (.54, P.D5), (.66, P.D5), (.77, P.DRS), (.88, LOWD)]), 4.0, P.DS, **BELL, quick=[(0.18, 0.42)])
P.seq('Kettlebell Clean', 'g h.8 q.6 tp.6 fa.5 co.5', P.onearm([(0, P.D0), (.20, P.D1), (.31, P.D2), (.43, P.DR), (.55, P.DRS), (.70, P.DRS), (.86, LOWD)]), 3.4, P.DS, **RBELL, quick=[(0.2, 0.43)])
DIPK = {**P.DRS, 'drop': .055}
P.seq('Kettlebell Clean and Jerk', 'g h.7 q.8 sd.7 tr.7 co.5', P.onearm([(0, P.D0), (.12, P.D1), (.18, P.D2), (.26, P.DR), (.34, P.DRS), (.42, P.DRS), (.48, DIPK), (.55, {**P.D4, 'drop': .06}), (.64, P.D5), (.73, P.D5), (.82, P.DRS), (.91, LOWD)]), 5.6, P.DS, **RBELL, quick=[(0.12, 0.26), (0.48, 0.55)])
ex('Kettlebell High Pull', 'g h.9 tp.8 rd.6 sd.5', [dict(drop=.075, lean=66, h=(-.145, -.40, -.46), nod=-16), dict(drop=.010, lean=10, h=(-.145, -.58, .22)), dict(drop=.002, lean=-3, h=(-.145, -.14, .22), el=(1, .5, -.1)), dict(drop=.010, lean=10, h=(-.145, -.58, .22))], 2.2, [0, .24, .5, .76],
   {'fw': .125, 'fo': 18, 'kn': (.4, 0, 1), 'th': (-1, 0, 0), 'el': (.8, -.6, -.2)}, prop='swing-bell-R', held='R', arm='ik', load=.2, flow=True, root='bal', camera=(1, .2, .6))

# --- machines
def assist_dip(g):
    gp.bars(g); knee = lambda i: (g.at('kneeL', i) + g.at('kneeR', i)) / 2
    z = float(np.mean([knee(i)[2] for i in range(g.n)])) - .08
    k = lambda i: V(0, knee(i)[1] - .075, z)
    g.move(1, .42, .34, PAD, lambda i: k(i) + V(0, -.07, 0), k)
    g.move(1, .07, .07, FRAME, lambda i: k(i) + V(0, -.09, 0), lambda i: V(0, k(i)[1] - .09, -.70))
    g.beam([0, 0, -.72], [0, 2.0, -.72], .09); g.box([0, .03, -.45], [.62, .06, .9])
ex('Assisted Dip', 'ch tr.9 fd.6', [dict(hip=(0, 1.295, -.01), lean=6, hf=6), dict(hip=(0, 1.05, -.09), lean=20, hf=20)], 3.4, LOWER, {**gp.DIP, 'kb': 92, 'ap': 45}, **{**gp.DK, 'gear': assist_dip})

# --- rotation, grip, core
def high_seat(g): c = g.pad(('pelvis', 'thigh'), sq.UP_, (.40, .34, .08), centre=g.at('hips') * V(0, 1, 1)); g.feet(c, c[2] - .14, c[2] + .14)
HIPR = {'hip': (0, .74, -.20), 'hf': 90, 'kb': 90, 'ha': 5, 'lean': 0, 'fw': .12}
def ankle_cable(side):
    def g_(g):
        high_seat(g); p = g.side_tower(side * 1.05, .14, float(g.at('ankleR')[2]))
        g.cable(p, lambda i: g.at('ankleR', i))
        g.move(0, .115, .115, STRAP, lambda i: g.limb('R', .86, 0, i), lambda i: g.limb('R', .97, 0, i))
    return g_
outer = -1.0      # which side of the room the working (right) foot is on
# turning inwards moves the foot out, so the cable comes from across the body, in front of the other leg drawn back
ex('Hip Internal Rotation', 'ab g.5 hf.4', [dict(hrR=0), dict(hrR=-34)], 3.4, REP, {**HIPR, **HIPS, 'kbL': 125}, root='fix', leg='fk', lf='w', rig='palm', gear=ankle_cable(outer), camera=(.35, .2, 1))
ex('Hip External Rotation', 'g ab.6 ad.4', [dict(hrR=0), dict(hrR=36)], 3.4, REP, {**HIPR, **HIPS}, root='fix', leg='fk', lf='w', rig='palm', gear=ankle_cable(-outer), camera=(.35, .2, 1))
ex('Shoulder Internal Rotation', 'fd ch.6 la.5', [dict(elL=(-.7, 0, -.8)), dict(elL=(.88, 0, -.6))], 2.8, REP, {**ir.SW, **ir.REST, 'uL': ir.RO['u'], 'ebL': 90, 'twL': 92}, rig='grip',
   gear=lambda g: (lambda p: g.cable(p, g.d_handle('L', p)))(g.side_tower(-.95, 1.06, .22)), camera=(.5, .26, 1))
ar.wrist('Reverse Wrist Curl', 'fa', 176, None, None, keys=[dict(wr=42), dict(wr=-40)], gear=lambda g: (ir.bench_seat(g), (lambda p: (g.bar(), g.cable(p, lambda i: g.mid(i))))(g.tower(1.05, .20, back=1))))
LR_ = lambda x, tw, el: dict(**ir.ring(x, -.10, .34, el), twist=tw, look=tw * .4)
ex('Landmine Rotation', 'ob co.9 sd.5 fd.4', [LR_(-.28, -28, (.7, -.8, .1)), LR_(0, 0, (.7, -.8, .1)), LR_(.28, 28, (.7, -.8, .1)), LR_(0, 0, (.7, -.8, .1))], 3.4, [0, .25, .5, .75],
   {**ir.SW, 'fw': .14, 'fo': 16, 'th': (.2, 1, .3)}, arm='ik', rig='grip', flow=True, gear=ir.landmine('mid', 1.30), camera=(.6, .28, 1))
def wheel(g):
    g.mat(-.6, 1.5); X_ = V(1, 0, 0)
    g.rod(lambda i: g.grip('L', i) - X_ * .03, lambda i: g.grip('R', i) + X_ * .03, .016, STEEL)
    g.move(0, .20, .20, RUBBER, lambda i: g.mid(i) - X_ * .035, lambda i: g.mid(i) + X_ * .035)
ex('Ab Wheel', 'co hf.5 la.5 tr.3', [dict(lean=58, hf=58, kb=90, h=(.11, .12, .46), nod=-10), dict(lean=82, hf=34, kb=40, h=(.11, .12, .94), nod=-14)], 4.2, (.05, .50, .56, .94),
   {'pin': (0, .09, 0), 'fw': .06, 'ap': 66, 'th': (-1, 0, 0), 'el': (.5, 0, -1), 'bend': 6}, root='pin', at='knees', leg='fk', arm='ik', hand='w', rig='grip', gear=wheel, camera=(1, .22, .5))

def behind(el, sh): return dict(h=(-.085, -.40, -.155), el=el, sh=sh)
def elbow_cable(g):
    E = lambda k, i: g.at('elbow' + k, i)
    join = lambda i: V(0, (E('L', i)[1] + E('R', i)[1]) / 2, .58)
    p = g.tower(1.15, 1.12, back=1); g.cable(p, join)
    for k in 'LR':
        g.rod(join, lambda i, k=k: E(k, i), .006, DARK)
        g.move(0, .10, .10, STRAP, lambda i, k=k: E(k, i) + V(0, -.028, 0), lambda i, k=k: E(k, i) + V(0, .028, 0))
# the cable pulls the elbows forwards; they are drawn back and the shoulder blades squeeze
ex('Reverse Wing Spread', 'rd tp.7 ub.7', [behind((1, 0, .25), (-.012, 0, .03)), behind((.4, 0, -1), (0, 0, -.03))], 3.6, REP,
   {**ir.SW, 'th': (-.3, 1, 0)}, arm='ik', rig='palm', gear=elbow_cable, camera=(1, .25, -.35))
def arm_l(el): return {**up_(0), 'uL': (1, -.015, 0), 'ebL': 90, 'elL': el, 'twL': 92}
# elbow out to the side on the floor; the forearm turns from beside the head, past the ceiling, towards the hips
ex('Lying Dumbbell Shoulder Rotation', 'rd ch.4 la.4', [arm_l((0, -.08, 1)), arm_l((0, -1, 0)), arm_l((0, -.08, -1))], 5.0,
   [(0, 0), (.05, 0), (.27, 1), (.45, 2), (.55, 2), (.73, 1), (.95, 0), (1, 0)], {**BRIDGE, 'uR': (.34, -.015, 1), 'elR': (1, 0, -.1), 'ebR': 10, 'twR': 175},
   prop='dumbbell', held='L', rig='grip', load=.1, gear=lambda g: g.mat(-1.45, .15), **{**ONBACK, 'camera': (1, .55, .45)})
ex('Shoulder External Rotation', 'rd ub.4', [dict(elL=(.88, 0, -.6)), dict(elL=(-.7, 0, -.8))], 2.8, REP, {**ir.SW, **ir.REST, 'uL': ir.RO['u'], 'ebL': 90, 'twL': 92}, rig='grip',
   gear=lambda g: (lambda p: g.cable(p, g.d_handle('L', p)))(g.side_tower(.95, 1.06, .22)), camera=(-.5, .26, 1))
