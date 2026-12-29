"""Repartee. A pair of musicians in bent glass over the club entrance.

Coordinates on the bender's pattern are in millimetres. Use separate
electrical runs and leave gaps at the blocked out returns. The distance
attribute follows the tube, including the insides of tight bends.
"""

from math import cos, sin, tau
from mathutils import Vector

from studio import EMBER, GOLD, LAPIS, NACRE, OPAL, SILVER, Z, smooth

MINT = OPAL
ICE = SILVER
ROSE = NACRE
RED = EMBER
AMBER = GOLD
ULTRA = LAPIS


def create(s):
    def bend(name, group, ink, points, z=0, size=10, closed=False, steps=4):
        path = [Vector((x, y, z)) * 0.001 for x, y in points]
        if closed:
            path = list(smooth(path[-1:] + path + path[:2], steps))[steps:-steps - 1]
        elif len(path) > 2:
            path = list(smooth(path, steps))
        total = [0.]
        for a, b in zip(path, path[1:]):
            total.append(total[-1] + (b - a).length)
        seg = 8
        s.tag(group, ink)
        obj = s.wire(name, path, size * 0.001, ink, seg, closed)
        u = obj.data.attributes.new("path_u", "FLOAT", "POINT")
        for item in obj.data.vertices:
            u.data[item.index].value = total[item.index // seg] / total[-1]

    def oval(name, group, ink, x, y, w, h, tilt=0., z=0, size=9):
        c, k = cos(tilt), sin(tilt)
        points = []
        for i in range(12):
            a = tau * i / 12
            u, v = w * cos(a), h * sin(a)
            points.append((x + c * u - k * v, y + k * u + c * v))
        bend(name, group, ink, points, z, size, True, 1 if w < 30 else 2)

    # Alto silhouette. The sweep of the hair continues in the lapel.
    bend("Curl", 0, MINT, [
        (-816, 648), (-939, 746), (-1101, 701), (-1212, 557),
        (-1234, 407), (-1287, 261), (-1388, 208), (-1421, 281),
        (-1384, 319), (-1339, 305)], -33, 14)
    bend("Curl return", 0, MINT, [
        (-1111, 542), (-1138, 371), (-1224, 177), (-1361, 107),
        (-1441, 138)], -59, 9)
    bend("Forelock", 0, ICE, [
        (-1107, 461), (-1042, 609), (-909, 664), (-815, 610),
        (-788, 527), (-861, 511), (-916, 573)], 12, 11)
    bend("Temple", 0, MINT, [
        (-954, 558), (-1007, 479), (-1034, 383), (-1077, 335)], 19)
    bend("Sax profile", 0, ROSE, [
        (-827, 476), (-793, 416), (-781, 368), (-722, 318), (-777, 296),
        (-763, 251), (-735, 243)], 31, 11)
    bend("Cheek", 0, ROSE, [
        (-751, 208), (-784, 181), (-805, 104), (-896, 131),
        (-969, 226)], 27, 11)
    bend("Brow", 0, RED, [(-946, 432), (-893, 454), (-825, 432)], 36, 8)
    bend("Lashes", 0, ICE, [(-956, 403), (-902, 374), (-842, 378)], 37, 10)
    bend("Ear", 0, ROSE, [(-1052, 391), (-1091, 370), (-1079, 294), (-1039, 263)], 32, 10)
    oval("Hoop", 0, AMBER, -1057, 198, 66, 74, z=72)
    bend("Nape", 0, MINT, [(-1109, 139), (-1143, 84), (-1347, 6),
                            (-1432, -147), (-1451, -413)], -17, 14)
    bend("Neck", 0, ROSE, [(-939, 151), (-952, 30), (-884, -61)], 4, 9)
    bend("Jacket", 0, MINT, [(-1158, 39), (-1093, -116), (-923, -286),
                              (-864, -479), (-887, -719)], -17, 12)
    bend("Lapel", 0, ICE, [(-1276, -27), (-1179, -214), (-1219, -263),
                            (-1033, -426), (-979, -657)], -4, 8)
    bend("Lifted arm", 0, MINT, [(-1319, -182), (-1341, -501), (-1243, -642),
                                 (-1077, -665)], 9, 12)
    bend("Bracelet", 0, AMBER, [(-1223, -439), (-1147, -457), (-1047, -562)], 21, 9)
    bend("Cuff return", 0, MINT, [(-1229, -514), (-1062, -611)], 17, 9)
    bend("Palm", 0, ROSE, [(-1183, -409), (-1052, -284), (-913, -190), (-827, -173)], 39, 10)
    bend("Wrist", 0, ROSE, [(-1053, -498), (-937, -361), (-811, -293)], 33, 10)

    # A flared bell and a return bend with a narrow countercurve.
    bend("Reed", 2, AMBER, [(-722, 230), (-603, 196), (-548, 231),
                             (-463, 227), (-445, 154), (-478, 79)], 53, 12)
    bend("Body and bow", 2, AMBER, [
        (-545, 79), (-674, -171), (-771, -416), (-736, -592),
        (-562, -661), (-411, -602), (-312, -461), (-237, -375),
        (-153, -341)], 44, 14)
    bend("Inner crook", 2, AMBER, [
        (-465, 38), (-605, -351), (-607, -469), (-531, -494), (-461, -437),
        (-431, -292), (-471, -191)], 61, 11)
    oval("Mouth of bell", 2, AMBER, -299, -244, 204, 67, -0.49, 98, 13)
    bend("Bell lip", 2, ICE, [(-412, -168), (-312, -206), (-205, -281)], 119, 7)
    bend("Key bar", 2, ICE, [(-504, 41), (-676, -429)], 73, 7)
    bend("Knee inlay", 2, RED, [(-691, -498), (-649, -578), (-528, -599), (-442, -554)], 91, 7)
    for i in range(7):
        x, y = -520 - 24 * i, 27 - i * 71
        oval("Cup", 4 + 2 * i, MINT, x, y, 21, 24, -0.369, 99, 7)
    for i in range(3):
        x, y = -597 - i * 25, -191 - i * 71
        bend("Sax finger", 4 + 2 * (3 + i), ROSE,
             [(-836 + i * 9, -161 - i * 61), (x - 71, y + 41), (x, y + 27), (x + 7, y - 3)],
             149 - 9 * i, 9)

    # Trumpeter facing the sax. A tilted brim, shades, puffed
    # cheek and a sharp jacket are four separate lengths of tube.
    bend("Crown", 1, ULTRA, [
        (746, 579), (839, 759), (973, 726), (1167, 709),
        (1197, 606), (1181, 483)], -27, 15)
    bend("Hat band", 1, MINT, [(827, 625), (989, 597), (1148, 535)], -11, 11)
    bend("Brim", 1, MINT, [(1127, 409), (1329, 385), (1364, 418),
                              (1094, 528), (783, 554), (587, 528), (669, 485)], 8, 12)
    bend("Forehead", 1, AMBER, [(843, 501), (811, 459), (811, 414)], 31, 11)
    bend("Shades", 1, ICE, [(762, 434), (799, 333), (865, 306),
                            (927, 352), (974, 392), (873, 426)], 57, 10, True)
    bend("Bridge", 1, ICE, [(977, 389), (1089, 393), (1123, 364)], 65, 8)
    bend("Reflection", 1, MINT, [(864, 388), (826, 358)], 79, 7)
    bend("Temple curl", 1, ULTRA, [(1132, 390), (1188, 367), (1223, 251),
                                     (1186, 164)], -11, 12)
    bend("Ear fold", 1, AMBER, [(1051, 329), (1119, 326), (1103, 242),
                                  (1049, 219)], 41, 11)
    bend("Nose", 1, AMBER, [(774, 357), (703, 287), (751, 265),
                              (730, 222), (692, 211)], 43, 11)
    bend("Chin", 1, AMBER, [(717, 178), (742, 173), (759, 102), (842, 74),
                              (924, 114), (1001, 181)], 41, 12)
    bend("Cheek", 1, AMBER, [(882, 258), (942, 214), (919, 159)], 68, 9)
    bend("Sideburn", 1, ULTRA, [(1039, 289), (997, 219), (1067, 147)], -37, 12)
    bend("Collar", 1, ICE, [(1029, 162), (1124, 91), (986, -61), (833, -166)], -22, 10)
    bend("Knot", 1, RED, [(857, -24), (929, 3), (905, -107),
                            (836, -63), (772, -134), (752, -17), (813, -29)], 47, 11, True)
    bend("Tails", 1, ULTRA, [(1211, 143), (1287, 37), (1472, -81),
                              (1471, -351), (1403, -693)], -61, 13)
    bend("Jacket fold", 1, MINT, [(1211, 29), (1311, -176), (1193, -203),
                                    (1253, -277), (1051, -691)], -33, 12)
    bend("Jacket seam", 1, MINT, [(1147, 26), (1017, -146), (936, -305)], -27, 8)
    bend("Elbow", 1, ULTRA, [(1308, -416), (1163, -588), (938, -599),
                              (531, -409)], -17, 15)
    bend("Forearm", 1, MINT, [(1137, -436), (943, -371), (614, -236)], 17, 10)
    bend("Shirt", 1, ICE, [(537, -356), (414, -309), (485, -137), (651, -211),
                             (566, -347)], 33, 10)
    oval("Cufflink", 1, AMBER, 553, -262, 21, 21, z=47, size=7)
    bend("Hand", 1, AMBER, [(421, -261), (327, -197), (281, -82),
                              (272, 103)], 79, 11)
    bend("Thumb", 1, AMBER, [(540, -121), (577, -63), (572, 11),
                               (608, 74), (579, 128), (531, 103)], 79, 9)

    # Tuning slide, lead pipe and bell under the three pistons.
    bend("Mouthpiece", 3, ICE, [(695, 247), (683, 210), (695, 157)], 117, 13)
    bend("Leadpipe", 3, RED, [(667, 201), (231, 237), (163, 201), (171, 124),
                                (264, 83), (577, 48), (629, 114), (593, 153)], 61, 12)
    bend("Flare", 3, RED, [(553, 153), (347, 168), (129, 166), (13, 116),
                             (-33, 56)], 92, 11)
    bend("Bell", 3, RED, [(469, 254), (212, 279), (83, 339), (11, 444)], 101, 12)
    oval("Trumpet bell", 3, AMBER, -31, 249, 53, 216, -0.139, 105, 12)
    bend("Bell liner", 3, ICE, [(-31, 395), (-43, 288), (-52, 126)], 113, 7)
    for i in range(3):
        x, y = 329 + 83 * i, 284 - 7 * i
        bend("Barrel", 3, RED, [(x - 26, y - 59), (x - 21, y - 294),
                                (x + 21, y - 294), (x + 26, y - 59)], 139, 9)
        bend("Piston", 5 + 2 * i, ICE, [(x, y - 46), (x, y + 31)], 167, 8)
        bend("Button", 5 + 2 * i, ICE, [(x - 26, y + 31), (x + 26, y + 31)], 178, 9)
        bend("Finger", 5 + 2 * i, AMBER,
             [(x - 33, y - 297), (x - 31, y - 199), (x + 9, y - 169),
              (x + 26, y - 127)], 193, 9)
