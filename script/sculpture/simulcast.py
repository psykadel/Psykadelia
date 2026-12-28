"""Simulcast. One portable receiver repeated across a concave video wall.

The screen bows forward out of its inset frame. The front face is in
the XY plane. Studio controls and tuning dials are to the viewer's right.
"""

from math import copysign, cos, sin, tau

from studio import EMBER, GOLD, INK, LAPIS, NACRE, SILVER, X, Y, Z, block, polar

SHELL, TRIM, MASK, TUBE, PANEL, DIAL, LIGHT = range(1, 8)


def outline(p, a, b, depth, n, count):
    def bow(t):
        return copysign(abs(t)**n,t)
    row = []
    for i in range(count):
        angle = (i+.5)*tau/count
        row.append(p + a*bow(cos(angle))*X + b*bow(sin(angle))*Y + depth*Z)
    return row


def case(s):
    s.tag(SHELL)
    rows = [
        (.693,.489,-.69,.349),
        (.711,.531,-.43,.341),
        (.931,.663,-.173,.231),
        (.991,.693,-.019,.191),
        (.991,.693,.351,.191),
        (.977,.679,.389,.191),
    ]
    s.loft("Plywood cabinet", [outline(X*0.,*r,16) for r in rows], NACRE)
    s.tag(TRIM)
    s.loft("Brushed aluminium", [outline(X*0.,a,b,z,.193,16)
        for a,b,z in [(.981,.681,.381),(.982,.681,.419),(.947,.647,.431)]],
        SILVER)
    s.tag(MASK)
    block(s,"Front panel", Z*.427, (X,Y,Z), (.927,.63,.013), INK)


def tube(s):
    c = -.137*X
    s.tag(TRIM)
    frame = [
        (.789,.614,.439),
        (.794,.611,.477),
        (.787,.601,.491),
        (.771,.589,.491),
    ]
    s.loft("Screen band", [outline(c,*r,.233,24) for r in frame], GOLD)
    s.tag(MASK)
    s.loft("Tube mask", [outline(c,a,b,z,n,24) for a,b,z,n in [
        (.776,.595,.487,.237),
        (.753,.581,.529,.319),
        (.719,.543,.503,.461),
    ]], INK, smooth=True)
    s.tag(TUBE)
    rings = [
        (.731,.551,.503),
        (.671,.509,.543),
        (.461,.341,.583),
        (.237,.173,.599),
    ]
    s.loft("Convex screen", [outline(c,*r,.461,24) for r in rings]
           + [[c+.603*Z]], LAPIS, smooth=True)


def tuning(s):
    s.tag(PANEL)
    block(s,"Speaker grille", .795*X+.451*Z,(X,Y,Z), (.123,.596,.011), SILVER)
    for j in range(2):
        s.tag(DIAL, j)
        base=.793*X+(.421-.267*j)*Y
        rows = [[base+r*polar(tau*i/16)+z*Z for i in range(16)]
                for r,z in [(.109,.461),(.099,.473),(.093,.561),(.081,.573)]]
        s.loft("Tuning" if j==0 else "Volume", rows, INK)
        block(s,"Pointer",base+.037*Y+.577*Z,(X,Y,Z),(.009,.041,.005),SILVER)
    for j in range(3):
        s.tag(LIGHT,j)
        center = (.727+.067*j)*X-.524*Y+.467*Z
        block(s,"Pilot", center,(X,Y,Z),(.021,.031,.017),EMBER)
    s.tag(TRIM)
    for side in (-1,1):
        block(s,"Foot",side*.71*X-.703*Y+.089*Z,(X,Y,Z),(.089,.039,.207),INK)


def create(s):
    case(s)
    tube(s)
    tuning(s)
