"""Pursuit. A gallop with both extended and gathered suspension.

Construct in the sagittal plane (+x is travel; y is height above
the ground). Pin each paw during stance, solve the two proximal bones,
then bind hand-built sections of the body to those moving landmarks.
"""
from cmath import phase, rect
from math import cos, pi, radians, sin, sqrt, tau
import struct

FRAMES = 32
SLOTS = 128
GROUND = .046
PACE = 5.35
PLANT = .148

# Paw tracks outside stance, relative to the first contact.
# Phase, x, y, metapodial angle, digit angle.
FORE = [
    (.000, .751, .046, -61, 0),
    (.148, -.041, .046, -142, -29),
    (.213, -.226, .137, -164, -104),
    (.283, -.242, .206, -166, -139),
    (.367, -.089, .191, -166, -147),
    (.435, .123, .171, -150, -121),
    (.527, .497, .193, -131, -98),
    (.637, .863, .281, -79, -57),
    (.753, 1.037, .456, -23, -31),
    (.846, 1.053, .417, -21, -19),
    (.918, .987, .197, -43, -17),
    (.968, .879, .071, -51, -8),
]
HIND = [
    (.000, .167, .046, -44, 0),
    (.148, -.625, .046, -121, -47),
    (.202, -.861, .116, -144, -91),
    (.273, -1.067, .264, -157, -143),
    (.343, -1.093, .391, -169, -167),
    (.441, -1.009, .489, -169, -177),
    (.529, -.813, .427, -157, -166),
    (.636, -.596, .267, -92, -122),
    (.738, -.237, .223, -43, -56),
    (.824, .173, .223, -29, -24),
    (.907, .269, .154, -31, -14),
    (.965, .251, .07, -34, -7),
]


def knot(path, i):
    n = len(path)
    at, *values = path[i % n]
    return at+i//n, values


def paw(path, p):
    i = max(k for k, row in enumerate(path) if row[0] <= p)
    (a, prev), (b, lo), (c, hi), (d, after) = [knot(path,j) for j in range(i-1,i+3)]
    t = (p-b)/(c-b)
    def cubic(r,s,u,v):
        l = (u-r)*(c-b)/(c-a)
        h = (v-s)*(c-b)/(d-b)
        return s + t*(l+t*(3*(u-s)-2*l-h+t*(l+h+2*(s-u))))
    x, y, angle, digit = [cubic(*values) for values in zip(prev,lo,hi,after)]
    if p <= PLANT:
        x = path[0][1] - PACE*p
        y = GROUND
    return complex(x, max(GROUND,y)), radians(angle), radians(digit)


def joints(t):
    a = tau*t
    lift = cos(2*a)
    hip = complex(-.331-.081*cos(a),.569+.049*lift+.061*sin(a))
    scapula = complex(.349+.069*cos(a),.577+.034*lift-.069*sin(a))
    head = complex(.668+.049*cos(a),.667+.031*lift-.031*sin(a))
    return hip, scapula, head


def leg(t, fore, near):
    hip, shoulder, _ = joints(t)
    base = shoulder if fore else hip
    gap = .034 if near else -.034
    begin = (.139 if fore else .622) + gap
    p = (t-begin)%1.
    target, angle, digit = paw(FORE if fore else HIND,p)
    a,b,c = (.241,.273,.139) if fore else (.263,.287,.189)
    ankle = target - rect(c,angle)
    axis = ankle-base
    length = abs(axis)
    direction = axis/length
    if length > a+b-.002:
        ankle = base + direction*(a+b-.002)
        target = ankle + rect(c,angle)
    reach = abs(ankle-base)
    along = (a*a-b*b+reach*reach)/(2.*reach)
    across = sqrt(max(0.,a*a-along*along))
    middle = base + direction*complex(along, -across if fore else across)
    tip = target+rect(.059,digit)
    if tip.imag < .031:
        tip = complex(tip.real,.031)
    return [base,middle,ankle,target,tip]


def tail(t):
    hip, _, _ = joints(t)
    start = hip + complex(-.071,.042)
    curve = [start]
    for i in range(15):
        u = (i+.5)/15
        a = pi+.217-.279*u+.37*sin(t*tau-3.53*u+.57)-.21*sin(6.*u)
        curve.append(curve[-1]+rect(.053,a))
    return curve


# (Body length at pinned hips and shoulder, vertical displacement,
# half height, half breadth), followed by neck sections from shoulder to skull.
BODY = [
    (-.146, -.018, .025, .024),
    (-.113, .000, .083, .074),
    (-.063, .005, .109, .101),
    (.000, .007, .124, .108),
    (.071, .023, .124, .101),
    (.171, .034, .108, .093),
    (.267, .039, .093, .078),
    (.363, .021, .099, .083),
    (.490, .001, .126, .096),
    (.589, -.018, .154, .116),
    (.714, -.021, .170, .123),
    (.817, -.022, .173, .127),
    (.922, -.009, .162, .123),
    (1.00, .002, .14, .109),
]
NECK = [
    (.16, .003, .126, .096),
    (.38, .003, .107, .091),
    (.71, -.013, .085, .073),
    (.88, -.013, .073, .067),
    (.99, -.008, .057, .051),
]

# Fraction of the path through hip/shoulder, knee/elbow, hock/wrist
# and two paw landmarks. Radius of each leg in millimetres.
SECTIONS = [
    (-.297, 27, 21), (-.193, 77, 51), (.051, 99, 71),
    (.283, 98, 68), (.531, 86, 52), (.773, 64, 42), (.886, 51, 41), (.996, 47, 39),
    (1.105, 51, 42), (1.23, 52, 43), (1.391, 43, 37), (1.673, 31, 28),
    (1.884, 28, 24), (1.993, 29, 26), (2.112, 26, 23), (2.23, 22, 21),
    (2.51, 19, 19), (2.81, 21, 21), (2.99, 28, 26),
    (3.28, 37, 34), (3.72, 34, 33), (4.02, 26, 24),
    (4.29, 9, 8),
]


def tangents(curve):
    for i, point in enumerate(curve):
        before = curve[max(i-1,0)]
        after = curve[min(i+1,len(curve)-1)]
        yield point, phase(after-before)


def pose(t):
    hip, shoulder, head = joints(t)
    arch = .077*(1.-cos(tau*t))
    spine = [
        hip+u*(shoulder-hip) + 1j*(y+arch*max(0.,sin(pi*max(0.,u)**.84))**1.53)
        for u,y,_,_ in BODY
    ]
    spine.extend(shoulder+u*(head-shoulder)+1j*y for u,y,_,_ in NECK)
    yield from tangents(spine)
    yield from tangents(tail(t))
    for k in range(4):
        bones = leg(t,k//2,k%2)
        centers = []
        for u, _, _ in SECTIONS:
            i = min(max(0,int(u)),len(bones)-2)
            centers.append(bones[i]+(u-i)*(bones[i+1]-bones[i]))
        # Soften the hinge without moving stance or toe tip.
        curve = centers.copy()
        for j in range(2,len(centers)-1):
            w = .241 if SECTIONS[j][0]<2.2 else .11
            curve[j] += w*(centers[j-1]+centers[j+1]-2.*centers[j])
        yield from tangents(curve)
    yield head, -.07+.037*cos(tau*t-.37)


def motion(path, verify):
    data = bytearray()
    for frame in range(FRAMES):
        anchors = list(pose(frame/FRAMES))
        assert len(anchors) == SLOTS
        for p,angle in anchors:
            values = (p.real/2,p.imag/2,cos(angle),sin(angle))
            data.extend(struct.pack("<4h",*(round(32767*x) for x in values)))
    if verify:
        if data != path.read_bytes():
            raise ValueError(f"{path.name} differs from its source")
    else:
        path.write_bytes(data)
    print(f"{path.name}: {len(anchors)} anchors x {FRAMES} frames")


def create(s, t=0.):
    from studio import X,Y,Z,GOLD,SILVER,INK,OPAL

    frame = list(pose(t))
    slot = 0

    def sweep(name, widths, z, sides):
        nonlocal slot
        rows = []
        for i, (a,b) in enumerate(widths):
            c,v = frame[slot+i]
            d = -sin(v)*X + cos(v)*Y
            center = c.real*X + c.imag*Y + z*Z
            rows.append([
                center+d*a*cos(tau*j/sides)+Z*b*sin(tau*j/sides)
                for j in range(sides)
            ])
        ob = s.loft(name,rows,GOLD,smooth=True)
        path = ob.data.attributes.new("path_u","FLOAT","POINT")
        for i, value in enumerate(path.data):
            value.value = (slot+i//sides)/255.
        slot += len(rows)

    s.tag(1)
    sweep("Rib cage and neck",[(a,b) for _,_,a,b in BODY+NECK],0.,16)
    s.tag(2)
    radii = [.039-.021*min(1.,i/13.) for i in range(15)]+[.009]
    sweep("Rudder",[(r,r) for r in radii],0.,10)
    for k in range(4):
        s.tag(3,k)
        radii = []
        for row in SECTIONS:
            r = .001*row[1+k//2]
            radii.append((r,r*(.677 if row[0]<1.6 else .921)))
        z = (.091 if k<2 else .069) * (1 if k%2 else -1)
        sweep(["Thigh","Shoulder"][k//2],radii,z,10)
        # All four digits share the last phalanx's direction, so planted
        # toes stay put while the wrist is rolling forward above them.
        i = slot-2
        s.tag(5,k,i)
        c,v = frame[i]
        along = cos(v)*X+sin(v)*Y
        up = -sin(v)*X+cos(v)*Y
        paw = c.real*X+c.imag*Y+z*Z
        for d in (-1.5,-.5,.5,1.5):
            root = paw+(.023-.005*abs(d))*along-.004*up+d*.014*Z
            s.wire("Digit",[root+along*x for x in (-.024,-.009,0.,.006)],
                   [.012,.011,.009,0],SILVER,6)

    # Attach the cranial features as a rigid unit, including the paired
    # dark streaks between the eyes and the corners of the muzzle.
    skull, angle = frame[slot]
    u = cos(angle)*X+sin(angle)*Y
    v = cos(angle)*Y-sin(angle)*X
    def head(x,y,z):
        return skull.real*X + skull.imag*Y + x*u + y*v + z*Z

    def ellipsoid(name,center,a,b,c,turn,finish,sides=10):
        major = a*(u*cos(turn)+v*sin(turn))
        minor = b*(v*cos(turn)-u*sin(turn))
        front = c*Z
        rows = [[center-major]]
        for k in range(1,6):
            shift = center-major*cos(pi*k/6)
            rows.append([shift+sin(pi*k/6)*(
                minor*cos(tau*j/sides)+front*sin(tau*j/sides))
                for j in range(sides)])
        rows.append([center+major])
        s.loft(name,rows,finish,smooth=True)

    s.tag(4,0,slot)
    face = [
        (-.127, .002, .033, .036), (-.104,.003,.077,.066),
        (-.065, .007, .096, .083), (-.027,.005,.102,.089),
        (.008,.007,.098,.091), (.037,.006,.09,.084),
        (.063,-.001,.077,.067), (.082,-.012,.06,.056),
        (.097,-.021,.045,.043), (.123,-.031,.031,.039),
        (.146,-.038,.015,.023),
    ]
    rows = [[head(x,y+a*cos(tau*j/16),b*sin(tau*j/16)) for j in range(16)]
            for x,y,a,b in face]
    s.loft("Crown to bridge",rows,GOLD,smooth=True)
    s.tag(4,1,slot)
    ellipsoid("Chin",head(.051,-.081,0),.079,.019,.043,-.069,SILVER)
    s.tag(4,2,slot)
    ellipsoid("Lower lip",head(.077,-.066,0),.064,.008,.046,-.069,INK)
    ellipsoid("Nose",head(.143,-.034,0),.021,.015,.035,.417,INK)
    for side in (-1,1):
        s.tag(4,1,slot)
        ellipsoid("Whisker pad",head(.093,-.048,side*.026),
                  .046,.026,.029,-.171,SILVER)
        s.tag(4,2,slot)
        ellipsoid("Ear",head(-.064,.073,side*.058),
                  .047,.029,.028,-.63,INK)
        ellipsoid("Eye socket",head(.061,.018,side*.066),
                  .028,.012,.012,-.221,INK)
        stripe = [head(x,y,side*z) for x,y,z in [
            (.067,.018,.067),(.072,.003,.065),(.071,-.011,.065),
            (.059,-.033,.063),(.051,-.054,.052),(.061,-.064,.043)]]
        s.wire("Tear mark",stripe,[.005,.009,.011,.009,.008,.004],INK)
        s.tag(4,1,slot)
        ellipsoid("Ear flash",head(-.073,.079,side*.081),
                  .021,.011,.006,-.531,SILVER,8)
        s.tag(4,3,slot)
        ellipsoid("Iris",head(.066,.018,side*.075),
                  .013,.007,.006,-.221,OPAL,8)
        s.tag(4,2,slot)
        ellipsoid("Pupil",head(.072,.017,side*.079),
                  .005,.006,.003,0,INK,8)
        s.tag(4,1,slot)
        ellipsoid("Eye catchlight",head(.069,.02,side*.082),
                  .0019,.0019,.0019,0,SILVER,6)
        for k in range(3):
            s.tag(4,1,slot)
            whiskers = [head(.111-.021*r,-.039-.009*k-.002*r-.003*r*k,
                             side*(.049+.043*r-.002*r*r)) for r in range(4)]
            s.wire("Vibrissa",whiskers,[.00121,.00097,.00069,0],SILVER,4,axis=Y)
