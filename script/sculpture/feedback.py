"""Feedback. A solid-body, two-pickup, six-string electric.

Scale length 1.92 along +X. Top facing the player is +Z. The stage
sweeps the vibrating part of the strings from the bridge to the nut.
"""

from math import cos, sin, tau

from studio import (
    CRYSTAL, GOLD, INK, LAPIS, NACRE, OPAL, SILVER,
    X, Y, Z, block, polar, smooth,
)

BODY, NECK, FRET, INLAY, PEG, COIL, DIAL = range(1, 8)
BRIDGE = -0.89
SCALE = 1.92
NUT = BRIDGE + SCALE


def plate(s, name, outline, low, high, finish, bevel=0):
    rows = [[x*X+y*Y+z*Z for x, y in outline] for z in (low, high)]
    s.loft(name, rows, finish, bevel=bevel)


def slab(s, name, p, size, finish, bevel=0):
    block(s, name, p, (X, Y, Z), size, finish, bevel)


def pin(s, name, p, r, z1, z2, finish, sides=10):
    row = [r*polar(tau*i/sides)+p for i in range(sides)]
    s.loft(name, [[v+z*Z for v in row] for z in (z1, z2)], finish)


def carve(s):
    s.tag(BODY)
    knots = [
        (-1.423, .07), (-1.37, .263), (-1.271, .413), (-1.123, .478),
        (-.916, .441), (-.66, .319), (-.491, .357), (-.259, .413),
        (-.012, .319), (.021, .247), (-.163, .263), (-.317, .197),
        (-.311, .107), (-.212, .071),
        (-.211, -.071), (-.301, -.097), (-.391, -.163),
        (-.301, -.223), (-.144, -.181), (-.153, -.263), (-.371, -.327),
        (-.683, -.277), (-.947, -.391), (-1.247, -.461), (-1.411, -.319),
        (-1.427, -.111), (-1.423, .07),
    ]
    edge = list(smooth(knots, 3))[:-1]
    plate(s, "Carved solid body", edge, -.067, .061, NACRE, .007)
    for z, r, finish in [(.061, .0083, GOLD), (-.059, .0067, CRYSTAL)]:
        path = [x*X+y*Y+z*Z for x, y in edge]
        s.wire("Raised binding", path, r, finish, 5, True)
    # Routed guard and the back cover of the control cavity.
    guard = [(-.901, -.131), (-.761, -.189), (-.441, -.187), (-.381, -.112),
             (-.437, .103), (-.57, .151), (-.849, .143), (-.901, -.131)]
    plate(s, "Guard", list(smooth(guard, 4))[:-1], .06, .071, INK)
    plate(s, "Control cover", [(-1.233,-.237), (-1.153,-.33), (-.887,-.241),
                               (-.739,-.193), (-.797,-.119), (-1.103,-.131)],
          -.073, -.064, INK)
    slab(s, "Tailpiece", -.991*X+.078*Z, (.023,.127,.017), SILVER, .007)
    slab(s, "Bridge", BRIDGE*X+.083*Z, (.029,.123,.019), GOLD, .006)
    for j in range(6):
        y = (.5-j/5)*.169
        slab(s, "Saddle", BRIDGE*X+y*Y+.101*Z, (.017,.012,.011), SILVER)
        s.wire("String end", [-.991*X+y*Y+.093*Z, BRIDGE*X+y*Y+.113*Z],
               .0027, SILVER, 4)
    for index, x in enumerate((-.758, -.531)):
        s.tag(COIL, index)
        slab(s, "Bucking coil", x*X+.079*Z, (.069,.123,.013), SILVER, .009)
        for k in (-1, 1):
            s.tag(COIL, index)
            c = (x+.033*k)*X
            slab(s, "Bobbin", c+.093*Z, (.031,.109,.006), INK, .004)
            for j in range(6):
                s.tag(COIL, index, j+1)
                pin(s, "Pole", c+(.5-j/5)*.161*Y, .0091, .097, .101, GOLD, 8)
    for i,(x,y) in enumerate([(-1.101,-.266),(-.961,-.221),(-.827,-.167)]):
        s.tag(DIAL, i)
        c = x*X+y*Y
        pin(s, "Knurled wheel", c, .047, .061, .091, GOLD, 16)
        pin(s, "Dial", c, .039, .087, .109, INK, 16)
        slab(s, "Position", c+.027*Y+.109*Z, (.005,.012,.003), OPAL)


def neck(s):
    # Keep the longitudinal sections. The neck bends along its length.
    s.tag(NECK)
    rows = []
    for i in range(41):
        t = i/40
        x = -.429 + (NUT+.429)*t
        w = .103 - .033*t
        row = [x*X+w*cos(tau*k/16)*Y+(.053-.079*sin(tau*k/16))*Z for k in range(9)]
        row.extend([x*X-w*Y+.087*Z, x*X+w*Y+.087*Z])
        rows.append(row)
    s.loft("Fingerboard", rows, LAPIS)
    for side in (-1,1):
        line = [p[-1 if side==1 else -2] for p in rows]
        s.wire("Binding", line, .0051, GOLD, 5)

    last = NUT
    for i in range(25):
        x = BRIDGE + SCALE * 2**(-i/12)
        s.tag(FRET, i)
        width = .071 + (NUT-x)*.022
        thick = .011 if not i else .0041
        slab(s, "Nut" if not i else "Fret", x*X+.092*Z,
             (thick, width, .006), SILVER if i else GOLD)
        if i%12 in (0,3,5,7,9) and i:
            s.tag(INLAY, i)
            mid = (last+x)*.5
            n = 2 if i%12==0 else 1
            span = min(.014,(last-x)*.31)
            for j in range(n):
                y = (j-(n-1)*.5)*.077
                dx = span
                dy = .031 if n==1 else .019
                plate(s, "Kite", [(mid-dx,y), (mid,y+dy),
                                   (mid+dx,y), (mid,y-dy)], .086, .089, OPAL)
        last = x
    s.tag(NECK)
    shape = [(1.021, .067), (1.137, .127), (1.467, .103), (1.583, -.017),
             (1.471, -.103), (1.137, -.127), (1.021, -.067)]
    plate(s, "Crown", shape, -.023, .061, NACRE, .013)
    plate(s, "Crest", [(1.149,0), (1.441,.039), (1.511,0), (1.441,-.039)],
          .06, .067, GOLD)
    for i in range(6):
        s.tag(PEG, i)
        step = min(i,5-i)
        x = 1.141+.143*step
        side = 1 if i<3 else -1
        y = side*(.086-.009*step)
        pin(s, "Eyelet", x*X+y*Y, .029, .061, .079, GOLD, 12)
        pin(s, "Capstan", x*X+y*Y, .017, .067, .129, SILVER)
        slab(s, "Worm", x*X+side*.123*Y, (.009,.051,.009), GOLD)
        slab(s, "Button", x*X+side*.169*Y, (.037,.017,.029), SILVER, .009)
        s.wire("Leader", [NUT*X+(.5-i/5)*.117*Y+.107*Z, x*X+y*Y+.103*Z],
               .0023,SILVER,4)


def create(s):
    carve(s)
    neck(s)
