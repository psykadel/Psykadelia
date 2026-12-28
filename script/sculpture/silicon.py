"""Silicon. A 32-lead carrier and the 64 islands of a clock tree.

Modelled from the bond side, normal +Z. The six bits of an address
alternate between X and Y on the die. The shader can lift the same
address into three dimensions without breaking the connections.
"""
from math import pi

from studio import X, Y, Z, ENAMEL, GOLD, SILVER, INK, OPAL, LAPIS, block, polar


def octagon(r,cut,z):
    return [u*r+v*(r-cut)+Z*z for i in range(4)
            for u,v in [(polar(i*pi/2),polar((i+1)*pi/2)),
                        (polar((i+1)*pi/2),polar(i*pi/2))]]


def package(s):
    def frame(name,profile,finish):
        rows = [octagon(*row) for row in profile]
        s.loft(name,rows,finish,closed=True)

    s.tag(1)
    s.loft("Ceramic carrier",[octagon(*row) for row in [
        (1.317,.171,-.317),(1.353,.193,-.281),
        (1.353,.193,-.183),(1.341,.179,-.153),
    ]],INK)
    frame("Fired wall",[
        (1.339,.179,-.171),(1.339,.179,-.073),(1.291,.155,-.037),
        (1.209,.153,-.037),(1.176,.147,-.071),(1.176,.147,-.169),
    ],ENAMEL)
    frame("Lid seal",[
        (1.301,.157,-.041),(1.291,.153,-.021),
        (1.233,.151,-.021),(1.221,.151,-.041),
    ],GOLD)
    frame("Oxide",[
        (.963,.043,-.147),(.947,.039,-.091),
        (.841,.019,-.091),(.841,.019,-.159),
    ],LAPIS)
    s.tag(2)
    block(s,"Ceramic bed",-.117*Z,(X,Y,Z),(.85,.85,.047),INK)
    s.tag(1)
    for i in range(4):
        center = .833*(polar(i*pi/2)+polar((i+1)*pi/2))
        s.gem("Fiducial",center-.073*Z,Z,X,(.033,.021,.033),OPAL)
    # Index corner of the package.
    s.gem("Pin one",1.179*X+1.179*Y-.033*Z,Z,X,(.037,.017,.037),SILVER)


def terminals(s):
    for i in range(32):
        bank, lane = divmod(i,8)
        u = polar(bank*pi/2)
        v = Z.cross(u)
        row = lane-3.5
        s.tag(3,i)
        foot = row*.283*v
        block(s,"Lead",1.293*u+foot-.137*Z,(v,u,Z),(.063,.207,.023),GOLD)
        block(s,"Lead elbow",1.483*u+foot-.267*Z,(v,u,Z),(.063,.017,.133),GOLD)
        block(s,"Foot",1.571*u+foot-.387*Z,(v,u,Z),(.063,.113,.017),GOLD)
        s.tag(4,i)
        pad = .891*u+row*.203*v-.077*Z
        block(s,"Bond pad",pad,(v,u,Z),(.057,.053,.019),GOLD)
        lead = 1.109*u+foot-.117*Z
        block(s,"Landing",lead,(v,u,Z),(.077,.147,.029),GOLD)
        s.tag(5,i)
        wire = [pad+(.131*u+.063*row*v)*t+Z*z for t,z in [
            (0.,.009),(.027,.073),(.073,.117),(.257,.157),
            (.651,.169),(1.071,.121),(1.413,.043),
        ]]
        wire.append(lead+.021*Z)
        s.wire("Ball bond",wire,.0083,GOLD,6,axis=v)
        s.gem("Weld",pad+.021*Z,Z,X,(.036,.033,.036),GOLD,6)


def die(s):
    for i in range(64):
        x = 4*((i>>5)&1)+2*((i>>3)&1)+((i>>1)&1)
        y = 4*((i>>4)&1)+2*((i>>2)&1)+(i&1)
        at = ((x-3.5)*X+(y-3.5)*Y)*.2
        s.tag(6,i)
        s.loft("Silicon island",[
            [at+a*r+b*r+z*Z for a,b in [(X,Y),(-X,Y),(-X,-Y),(X,-Y)]]
            for r,z in [(.091,-.061),(.098,-.054),(.098,-.009),(.094,0.)]
        ],ENAMEL)
        s.tag(7,i)
        block(s,"Metal mask",at+.001*Z,(X,Y,Z),(.091,.091,.002),LAPIS)
        s.tag(8,i)
        s.gem("Sink",at+.009*Z,Z,X,(.024,.021,.024),GOLD,6)


def create(s):
    package(s)
    terminals(s)
    die(s)
