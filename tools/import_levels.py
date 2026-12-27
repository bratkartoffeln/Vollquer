"""Convert local Ignition LEVELS archives to Vollquer's free-drive format."""
import argparse
import math
from pathlib import Path
import struct
import tarfile
import tempfile

TRACKS = ("canada", "usa", "carib", "brazil", "austria", "iceland", "japan")
# LEVELS-only archives lack the Windows animation clock, in 36 Hz ticks.
DEFAULT_INTERVALS = (6, 20, 2, 4, 12, 9, 12)
EXTRA = {"srf", "pos", "shd"}
PARTS = {"plc", "msh", "tri", "col", "tex"}
OUTPUT = Path(__file__).resolve().parents[1] / "build" / "strecken"
PAGE = 256 * 256
XZ, Y = 0.045, 0.021


def read_levels(path):
    levels = {}
    conversions = []
    with tarfile.open(path, "r:gz") as archive:
        for member in archive:
            file = Path(member.name)
            if file.name.lower().endswith("conv.tab") and member.isfile() and member.size == 64**3:
                if len(conversions) >= 16:
                    raise ValueError("Zu viele Palettentabellen")
                conversions.append(archive.extractfile(member).read())
                continue
            name, part = file.stem.lower(), file.suffix[1:].lower()
            if name not in TRACKS or part not in PARTS | EXTRA or file.parent.name.lower() != name:
                continue
            if not member.isfile() or not 0 < member.size <= 2 * 1024**2:
                raise ValueError(f"Ungültiger Eintrag {file}")
            level = levels.setdefault(name, {})
            if part in level:
                raise ValueError(f"Doppelter Eintrag {file}")
            level[part] = archive.extractfile(member).read()
    if not levels:
        raise ValueError("Keine Strecken gefunden")
    for name, files in levels.items():
        missing = PARTS - files.keys()
        if missing:
            raise ValueError(f"{name} fehlt {sorted(missing)}")
        if "shd" in files:
            files["conv"] = resolve_palette(files["col"], conversions)
    return levels


def palette_cube(col):
    """Map 6-bit RGB to the closest palette entry when the CD lacks the cache."""
    if len(col) != 776:
        raise ValueError("Ungültige Farbpalette")
    colors = sorted((b, i, r, g) for i, (r, g, b) in enumerate(struct.iter_unpack("BBB", col[8:])))
    cube = bytearray()
    for red in range(0, 256, 4):
        for green in range(0, 256, 4):
            # For fixed red and green, squared distance at blue=4*x is
            # 16*x*x - 8*b*x + cost. Keep only the winning intervals.
            spans = []
            for b, i, r, g in colors:
                cost = (red-r)**2 + (green-g)**2 + b*b
                while spans:
                    start, old_b, old_i, old_cost = spans[-1]
                    if b == old_b:
                        if cost >= old_cost:
                            break
                    else:
                        # On equal distances the lower palette index wins.
                        first = (cost-old_cost-(i < old_i)) // (8*(b-old_b)) + 1
                        if first > start:
                            if first < 64:
                                spans.append((first, b, i, cost))
                            break
                    spans.pop()
                else:
                    spans.append((0, b, i, cost))
            for j, (start, _, i, _) in enumerate(spans):
                end = spans[j+1][0] if j+1 < len(spans) else 64
                cube.extend(bytes([i]) * (end-start))
    return bytes(cube)


def resolve_palette(col, candidates):
    if candidates:
        try:
            return match_palette(col, candidates)
        except ValueError:
            pass  # An installation can have caches for only some courses.
    return palette_cube(col)


def match_palette(col, candidates):
    """Match each anonymous 6-bit RGB cube to its own level by palette round trip."""
    colors = col[8:]
    if len(colors) != 768 or not candidates or any(len(c) != 64**3 for c in candidates):
        raise ValueError("Ungültige Farbtabelle")

    def error(cube):
        distance = 0
        for r, g, b in struct.iter_unpack("BBB", colors):
            r6, g6, b6 = (min(63, (value+2)//4) for value in (r, g, b))
            i = 3*cube[r6*4096+g6*64+b6]
            distance += abs(colors[i]-r)+abs(colors[i+1]-g)+abs(colors[i+2]-b)
        return distance

    best = min(candidates, key=error)
    if error(best) > 8*256:
        raise ValueError("Keine passende Palettentabelle")
    return best


def indexed_atlas(files, pages):
    palette, pixels = files["col"][8:], files["tex"]
    if len(palette) != 768 or not (pages - 1) * PAGE + 256 <= len(pixels) <= 17 * PAGE:
        raise ValueError("Ungültige Palette oder Textur")
    # Four columns keep even the largest atlas below 2048 pixels per axis.
    rows = (pages + 3) // 4
    pixels = pixels.ljust(rows * 4 * PAGE, b"\0")
    indices = b"".join(pixels[i:i+256] for row in range(rows) for y in range(256)
                       for i in ((row * 4 + col) * PAGE + y * 256 for col in range(4)))
    return rows, indices


def atlas(files, pages):
    palette = files["col"][8:]
    rows, indices = indexed_atlas(files, pages)
    rgba = bytearray(len(indices) * 4)
    for channel in range(3):
        rgba[channel::4] = indices.translate(palette[channel::3])
    rgba[3::4] = indices.translate(b"\0" + b"\xff" * 255)
    return rows, rgba


def sections(files):
    plc, mesh, tri = files["plc"], files["msh"], files.get("tri", b"")
    count, = struct.unpack_from("<I", plc)
    if not 0 < count <= 2048 or len(plc) != 4 + 20 * count:
        raise ValueError("Ungültige Abschnittsliste")
    offset = 0
    for i, (word, flags, px, py, pz) in enumerate(struct.iter_unpack("<5i", plc[4:])):
        if word * 4 != offset:
            raise ValueError("Ungültiger Mesh-Offset")
        nv, nf = struct.unpack_from("<II", mesh, offset)
        offset += 8
        end = offset + nv * 12
        if end + nf * 44 > len(mesh):
            raise ValueError("Mesh abgeschnitten")
        vertices = [((px+x)*XZ, (py-y)*Y, (pz+z)*XZ)
                    for x, y, z in struct.iter_unpack("<iii", mesh[offset:end])]
        offset = end + nf * 44
        kind = flags & 0xfff
        gate = None
        # Some scenery sections have no TRI record. Road entries reference
        # the two edges across the beginning of a section, in driving order.
        if kind <= 8 and 4 + (i+1)*500 <= len(tri):
            a, b = struct.unpack_from("<H20xH", tri, 5 + i*500)
            if max(a, b) < nv and 4 < math.dist(vertices[a], vertices[b]) < 50:
                gate = vertices[a], vertices[b]
        yield kind, gate, vertices, struct.iter_unpack("<10IHH", mesh[end:offset])
    if offset != len(mesh):
        raise ValueError("Unerwartetes Mesh-Ende")


def height_at(x, z, a, b, c):
    ux, uz, vx, vz = b[0]-a[0], b[2]-a[2], c[0]-a[0], c[2]-a[2]
    det = ux*vz - uz*vx
    if abs(det) < 0.0001:
        return None
    u = ((x-a[0])*vz - (z-a[2])*vx) / det
    v = ((z-a[2])*ux - (x-a[0])*uz) / det
    if u >= 0 and v >= 0 and u+v <= 1:
        return a[1] + u*(b[1]-a[1]) + v*(c[1]-a[1])
    return None


def project_gate(marker, triangles):
    # The midpoint of a wide, cambered gate may be above the surface.
    # Sample just inside the section and discard markers over a void.
    x, y, z, yaw = marker
    for distance in (1.8, 3.5, 0.5):
        px, pz = x - distance*math.sin(yaw), z - distance*math.cos(yaw)
        for a, b, c in triangles:
            height = height_at(px, pz, a, b, c)
            if height is not None and abs(height-y) < 3:
                return px, height, pz, yaw
    return None


def jumps(entries, links=None):
    # The track table links both forks in driving order, even when the PLC
    # list has interleaved scenery. Older partial imports can lack that table.
    for i, (kind, gate, triangles) in enumerate(entries):
        if not gate or not triangles:
            continue
        if links:
            if i not in links:
                continue
            j = links[i]
        else:
            j = i+1
            while j < len(entries) and entries[j][0] == 50:
                j += 1
            if j == len(entries):
                break
        next_kind, target, landing = entries[j]
        if not target or not landing:
            continue
        if not links and not (kind == next_kind == 7 or (kind == next_kind == 2 and j > i+1)):
            continue
        dx, dz = target[0]-gate[0], target[2]-gate[2]
        length = math.hypot(dx, dz)
        if length < 25 or length > 80:
            continue
        def forward(p):
            return ((p[0]-gate[0])*dx + (p[2]-gate[2])*dz) / length
        far = max(forward(p) for tri in triangles for p in tri)
        # A long section or a change of deck alone is not a jump.
        if links and min(forward(p) for tri in landing for p in tri)-far < 10:
            continue
        lip = {p for tri in triangles for p in tri if forward(p) > far-3}
        if len(lip) >= 2:
            exit_point = tuple(sum(axis)/len(axis) for axis in zip(*lip))
            destination = project_gate(target, landing)
            if destination:
                yield (*exit_point, *destination)


def surface_refs(files, parts, grid=None, table=None):
    """SRF uses 42-word section indices, omitting scenery, and MSH word offsets."""
    data = files["srf"]
    _, _, width, depth, nx, nz, count, left, right = struct.unpack_from("<9I", data)
    if grid is not None and (width, depth, nx, nz) != (512, 512, 101, 101):
        raise ValueError("Unbekannte SRF-Rastergröße")
    start = 36 + nx*nz*12
    end = start + count*24
    if end + (left+right)*4 != len(data) or not count:
        raise ValueError("Ungültiges SRF-Raster")
    terrain = [i for i, part in enumerate(parts) if part[0] <= 50]
    refs = set()
    strips = bytearray()
    slots = bytearray()
    for x, z, lo, hi, span, face, section in struct.iter_unpack("<4ihHI", data[start:end]):
        idx, rest = divmod(section, 42)
        if rest or idx >= len(terrain):
            raise ValueError("Ungültige SRF-Sektion")
        group = terrain[idx]
        _, _, points, faces = parts[group]
        number, rest = divmod(face - 2 - len(points)*3, 11)
        if rest or not 0 <= number < len(faces):
            raise ValueError("Ungültige SRF-Fläche")
        refs.add((group, number))
        if grid is None:
            continue
        if table and table.slots:
            slots.extend(struct.pack("<i", table.slots.get(group, 10000)))
        flags, a, b, c, *_ = faces[number]
        if max(a, b, c) >= len(points):
            raise ValueError("Ungültiges SRF-Dreieck")
        # Selection uses the integer mean relative to the PLC origin.
        # Evaluate the chosen plane at the unrounded probe afterwards.
        py, = struct.unpack_from("<i", files["plc"], 16+20*group)
        vertices = [(round(px/XZ)+25600, round(height/Y), round(pz/XZ)+25600)
                    for px, height, pz in (points[a], points[b], points[c])]
        avg = py + math.trunc(sum(v[1]-py for v in vertices)/3)
        p, q, r = vertices
        ax, ay, az = (t-u for t, u in zip(q, p))
        bx, by, bz = (t-u for t, u in zip(r, p))
        slopes = ay*bz-az*by, ax*by-ay*bx, ax*bz-az*bx
        strips.extend(struct.pack("<13i", x, z, lo, hi, span, flags >> 16, avg, *p, *slopes))
    if grid is not None:
        # Cells store the two lists in reverse order to the file trailer.
        # Within each list keep the original order, including ties on seams.
        ids = struct.unpack_from(f"<{left+right}I", data, end)
        if any(v % 24 or v >= count*24 for v in ids):
            raise ValueError("Ungültiger SRF-Verweis")
        offsets, entries = [0], []
        for pos, neg, down, up in struct.iter_unpack("<IIHH", data[36:start]):
            for offset, size, base, total in ((pos, up, left, right), (neg, down, 0, left)):
                if not size:
                    continue
                if offset % 4 or offset//4+size > total or len(entries)+size > left+right:
                    raise ValueError("Ungültige SRF-Zelle")
                first = base+offset//4
                entries.extend(v//24 for v in ids[first:first+size])
            offsets.append(len(entries))
        if len(entries) != left+right:
            raise ValueError("Unvollständige SRF-Zellen")
        if slots:
            strips.extend(struct.pack("<I", table.slot_count)+slots)
        grid.append(struct.pack("<4sII", b"VQR1" if slots else b"VQH1", count, len(entries))
                    + struct.pack(f"<{len(offsets)}I", *offsets)
                    + struct.pack(f"<{len(entries)}I", *entries) + strips)
    return refs


def paths(files, count):
    """One relative offset per PLC entry, then XYZ and rotation in tenths of a degree."""
    data = files["pos"]
    result = {}
    cursor = count*4
    for i, offset in enumerate(struct.unpack_from(f"<{count}i", data)):
        if offset == -1:
            continue
        if (offset+i)*4 != cursor:
            raise ValueError("Ungültiger POS-Versatz")
        size, mode = struct.unpack_from("<II", data, cursor)
        cursor += 8
        if not 1 <= size <= 4096 or mode or cursor+size*24 > len(data):
            raise ValueError("Ungültige Bewegungsbahn")
        result[i] = data[cursor:cursor+size*24]
        cursor += size*24
    if cursor != len(data):
        raise ValueError("Ungültiges POS-Ende")
    return result


def dynamic_part(files, i, kind, start, faces, poses):
    px, py, pz = struct.unpack_from("<3i", files["plc"], 12+20*i)
    # Some hazards mark only a few triangles for contact (e.g. the aircraft).
    # In that case put these faces first in the object's private mesh range.
    marked = sum(face[0] >> 16 == kind for face in faces)
    # Distinguish purely decorative traffic from a fully marked solid.
    # Both previously had a zero-length prefix of marked triangles.
    if not marked and kind in (300, 302):
        kind |= 0x80000000
    if marked == len(faces):
        marked = 0
    elif marked:
        faces.sort(key=lambda face: face[0] >> 16 != kind)
    return struct.pack("<5I3f", kind, start, len(faces), len(poses)//24, marked,
                       px*XZ, py*Y, pz*XZ) + poses


def navigation_center(vertices, faces):
    """Integer MSH origin used when linking sections, before the world offset."""
    road = [face for face in faces if face[0] >> 16 < 40]
    preferred = [face for face in road if (face[0] >> 16) % 10 in (0, 1, 2, 3, 4, 6)]
    corners = [vertices[n] for face in (preferred or road) for n in face[1:4]]
    if not corners:
        return None
    return tuple(math.trunc(sum(round(p[i]/scale) for p in corners)/len(corners))
                 for i, scale in enumerate((XZ, Y, XZ)))


def road_order(kinds, centers):
    """Follow the PLC types in the Windows loader, including both arms of forks."""
    if kinds.count(0) != 1 or kinds.count(1) != 1:
        return None
    end, current = kinds.index(0), kinds.index(1)
    unused = {i for i, kind in enumerate(kinds) if kind in (2, 3, 4, 5, 6, 7, 9)}
    main, forks = [end], []
    if any(centers[i] is None for i in unused | {end, current}):
        return None

    def nearest(i, allowed):
        def distance(j):
            x, y, z = (p-q for p, q in zip(centers[i], centers[j]))
            return x*x + 4*y*y + z*z, j
        return min((j for j in unused if kinds[j] in allowed), key=distance, default=None)

    while unused:
        main.append(current)
        current = nearest(current, (2, 3, 7, 9))
        if current is None:
            return None
        unused.remove(current)
        if kinds[current] == 7:
            main.append(current)
            current = nearest(current, (7,))
            if current is None:
                return None
            unused.remove(current)
        elif kinds[current] == 3:
            main.append(current)
            arms = []
            for kind in (4, 5):
                arm = []
                step = current
                while True:
                    step = nearest(step, (kind, 6))
                    if step is None:
                        return None
                    if kinds[step] == 6:
                        break
                    unused.remove(step)
                    arm.append(step)
                arms.append((arm, step))
            (long_arm, merge), (short_arm, join) = arms
            if join != merge or len(short_arm) > len(long_arm):
                return None
            main.extend(long_arm)
            forks.append((short_arm, len(main)))
            current = merge
            unused.remove(merge)
    main.append(current)
    return main, forks


class RoadTable:
    """Godot starts at type 1. Original table slot zero is the preceding type 0."""
    def __init__(self, parts):
        self.centers = [navigation_center(v, f) if kind < 10 else None
                        for kind, _, v, f in parts]
        table = road_order([p[0] for p in parts], self.centers)
        self.targets, self.yaws, self.following = {}, {}, {}
        self.slots, self.slot_count = {}, 0
        self.forks = []
        if table is None or any(parts[i][1] is None for i in table[0]):
            # Keep partial imports and tracks without the original type pairs usable.
            self.route = race_line(parts)
            self.sections = [i for i, _ in self.route]
            return
        main, forks = table
        # Windows 0x41680a counts both arms but skips the shared exit
        # only once, and visits a type-7 pair in one iteration. Padding
        # repeats the final section. Its last occurrence owns the slot.
        pairs = sum(parts[i][0] == 7 for i in main)//2
        self.slot_count = len(main)+max(0, len(forks)+pairs-1)
        self.slots = {section: j for j, section in enumerate(main)}
        self.slots[main[-1]] = self.slot_count-1
        self.sections = main[1:]+main[:1]
        self.route = [(i, tuple((a+b)/2 for a, b in zip(*parts[i][1]))) for i in self.sections]
        for j, i in enumerate(main):
            # 0x4358c3 advances two slots, including the repeated final gate.
            ahead = self.slots[i]+2
            self.targets[i] = main[min(ahead, len(main)-1) if ahead < self.slot_count else 0]
            self.following[i] = main[(j+1) % len(main)]
            self.yaws[i] = self.heading(i, self.following[i])
        for branch, merge in forks:
            fork = next(j for j in reversed(range(merge)) if parts[main[j]][0] == 3)
            self.forks.append((fork-1, merge-1, branch))
            # The second pass through the shared entrance owns its signed slot.
            self.slots[main[fork]] = -fork
            self.sections.extend(branch)
            for j, i in enumerate(branch):
                self.slots[i] = -(fork+1+j)
                following = branch[j+1] if j+1 < len(branch) else main[merge]
                self.following[i] = following
                self.yaws[i] = self.heading(i, following)
                # The short column is padded up to the common exit. Advance
                # through padding, and use the main column after rejoining.
                self.targets[i] = branch[j+2] if j+2 < len(branch) else main[merge]

    def heading(self, i, j):
        a, b = self.centers[i], self.centers[j]
        return math.atan2(a[0]-b[0], a[2]-b[2])


def race_line(parts):
    """Order the main fork, fitting late-added sectors into gaps in PLC order."""
    gates = {}
    for i, (kind, gate, _, _) in enumerate(parts):
        if not gate or kind in (5, 8):
            continue
        if kind == 1:
            start = i
        gates[i] = tuple((a+b)/2 for a, b in zip(*gate))
    order = list(gates)

    def cost(a, b, c):
        return math.dist(gates[a], gates[b])+math.dist(gates[b], gates[c])-math.dist(gates[a], gates[c])

    # Reconnect entire runs first (e.g. the Brazilian river bend).
    for _ in range(16):
        cuts = [i for i, b in enumerate(order) if math.dist(gates[order[i-1]], gates[b]) > 25]
        best, split = 8, None
        for i in cuts:
            for j in cuts:
                if j <= i+1:
                    continue
                a, b, c, d = (gates[order[t]] for t in (i-1, i, j-1, j))
                saving = math.dist(a,b)+math.dist(c,d)-math.dist(a,c)-math.dist(b,d)
                if saving > best:
                    best, split = saving, (i, j)
        if not split:
            break
        i, j = split
        order[i:j] = reversed(order[i:j])

    # The long breaks come from ramps and from later additions. Only move
    # a gate when both ends of a detour get significantly shorter.
    for _ in range(32):
        gain = 5
        move = None
        for i, b in enumerate(order):
            old = cost(order[i-1], b, order[(i+1) % len(order)])
            if old <= gain:
                continue
            for j, c in enumerate(order):
                if b in (order[j-1], c):
                    continue
                saving = old-cost(order[j-1], b, c)
                if saving > gain:
                    move, gain = (b, c), saving
        if not move:
            break
        b, c = move
        order.remove(b)
        order.insert(order.index(c), b)
    pivot = order.index(start)
    a, b = parts[start][1]
    forward = (a[2]-b[2], b[0]-a[0])
    p, q = gates[start], gates[order[(pivot+1) % len(order)]]
    if (p[0]-q[0])*forward[0]+(p[2]-q[2])*forward[1] < 0:
        order.reverse()
        pivot = order.index(start)
    ordered = order[pivot:]+order[:pivot]
    return [(i, gates[i]) for i in ordered]


def restart_center(vertices, faces):
    """Mean of all eligible triangle corners, including repeated vertices.

    The game adds 25600 horizontally before integer division. This matters
    for rounding negative coordinates.
    """
    corners = [vertices[n] for face in faces if face[0] >> 16 < 40 for n in face[1:4]]
    if not corners:
        return None
    result = []
    for axis, scale, shift in ((0, XZ, 25600), (1, Y, 0), (2, XZ, 25600)):
        total = sum(round(p[axis]/scale)+shift for p in corners)
        result.append(round((math.trunc(total/len(corners))-shift)*scale, 3))
    return result


def crosses_route(a, b, route):
    """Exclude a barrier across a driveable segment on the same deck."""
    dx, dz = b[0]-a[0], b[2]-a[2]
    for (_, p), (_, q) in zip(route, route[1:]+route[:1]):
        x, z = q[0]-p[0], q[2]-p[2]
        det = x*dz-z*dx
        if abs(det) < 1e-6:
            continue
        t = ((a[0]-p[0])*dz-(a[2]-p[2])*dx)/det
        u = ((a[0]-p[0])*z-(a[2]-p[2])*x)/det
        if 0 <= t <= 1 and 0 < u < 1 and abs(p[1]+t*(q[1]-p[1])-a[1]-u*(b[1]-a[1])) < 2:
            return True
    return False


def roadside(a, b, inside, faces):
    # SRF scenery often has different tessellation than the road. Look
    # immediately outside the edge, retrying only across narrow voids.
    dx, dz = b[0]-a[0], b[2]-a[2]
    length = math.hypot(dx, dz)
    side = math.copysign(1, dx*(inside[2]-a[2])-dz*(inside[0]-a[0]))
    x1, x2 = sorted((a[0], b[0]))
    z1, z2 = sorted((a[2], b[2]))
    local = [face for left, right, low, high, face in faces
             if left <= x2+1 and right >= x1-1 and low <= z2+1 and high >= z1-1]
    for t in (0.1, 0.25, 0.5, 0.75, 0.9):
        y = a[1]+t*(b[1]-a[1])
        for offset in (0.16, 0.5, 0.9):
            x = a[0]+t*dx+side*offset*dz/length
            z = a[2]+t*dz-side*offset*dx/length
            hits = [(abs(h-y), code) for code, p, q, r in local
                    if (h := height_at(x, z, p, q, r)) is not None]
            if hits:
                gap, code = min(hits)
                if gap >= 1.5 or code not in (80, 90):
                    return False
                break
        else:
            return False
    return True


def contact_edge(a, b, inside, codes, route, faces):
    # 110/131 depend on the active deck. Never infer a new wall there.
    if codes & {110, 131} or math.hypot(a[0]-b[0], a[2]-b[2]) < 0.1:
        return False
    if codes and not codes & {80, 90}:
        return False
    return not crosses_route(a, b, route) and (bool(codes) or roadside(a, b, inside, faces))


def frame_map(parts, rows):
    """Section 250 lists ordered 64px tiles. Repetitions hold a frame longer."""
    clips = []
    cycle = 1
    for kind, _, _, faces in parts:
        if kind != 250:
            continue
        tiles = []
        for flags, _, _, _, u, v, *_, page in faces:
            if flags & 255 < 17 or flags & 255 == 20:
                break
            if u >= 65536 or v >= 65536 or page >= 4*rows:
                raise ValueError("Ungültiges Animationsbild")
            tiles.append((page%4*4+(u >> 14), page//4*4+(v >> 14)))
        if tiles:
            cycle = math.lcm(cycle, len(tiles))
            if cycle > 128:
                raise ValueError("Animationsfolge zu lang")
            clips.append(tiles)
    cells = [(x, y) for y in range(rows*4) for x in range(16)]
    result = bytearray()
    for frame in range(cycle):
        mapped = {}
        for clip in clips:
            for i, tile in enumerate(clip):
                mapped.setdefault(tile, clip[(i+frame) % len(clip)])
        for cell in cells:
            result.extend(mapped.get(cell, cell))
    return cycle, result


def shading(files, pages, parts, selected, faces, actors, interval):
    rows, indices = indexed_atlas(files, pages)
    if (len(files["shd"]), len(files["conv"])) != (65536, 64**3) or not 1 <= interval <= 72:
        raise ValueError("Ungültige Schattierungsdaten")
    cycle, frames = frame_map(parts, rows)
    # Store resulting RGB for every (mask value, background index) pair.
    palette = files["col"][8:]
    colors = bytearray(3*65536)
    for channel in range(3):
        colors[channel::3] = files["shd"].translate(palette[channel::3])
    header = struct.pack("<4s6I", b"VQS2", rows, faces, actors, interval, cycle, len(selected))
    groups = b"".join(struct.pack("<HH", model, triangle) for model, triangle in selected)
    return header + groups + frames + indices + files["conv"] + files["shd"] + colors


def geometry(files, name=None, *, layers=None, interval=1, grid=None):
    positions, texture, road, rails = bytearray(), [], bytearray(), bytearray()
    pages, start, gates = 0, None, []
    sides, borders, entries = set(), {}, []
    pavement, sectors, terrain = {}, [], []
    contacts = []
    selected = []
    elevated = set()
    parts = [(k, g, v, list(f)) for k, g, v, f in sections(files)]
    table = RoadTable(parts) if "srf" in files else None
    refs = surface_refs(files, parts, grid, table) if "srf" in files else None
    motion = paths(files, len(parts)) if "pos" in files else {}
    moving, materials = [], bytearray()
    sources = []
    centers = [a for kind, gate, _, _ in parts if gate for a in gate]
    for section, (kind, gate, points, faces) in enumerate(parts):
        # Windows reads the PLC origin even for visible models such as the
        # Austrian jets. POS-driven sources travel with the actor instead.
        if kind in (351, 353, 354, 358, 359) and section not in motion:
            x, y, z = struct.unpack_from("<3i", files["plc"], 12+20*section)
            # 0x41c045 adds 80 to the lamp origin, independently of the
            # three mesh faces that form the support below its glow.
            if kind == 354:
                y += 80
            sources.append((kind, x*XZ, y*Y, z*XZ))
        # Single triangles at effect and sound origins are invisible markers.
        if len(faces) == 1 and (kind in (351, 358, 359) or 400 <= kind <= 413):
            if section not in motion and not 408 <= kind <= 413:
                continue
            points = [points[0]] * len(points)
        # Some object templates sit in empty space outside the playable map.
        model = 0
        if section in motion or 150 <= kind <= 154 or kind == 305 or 408 <= kind <= 413:
            moving.append(dynamic_part(files, section, kind, len(positions)//36,
                                       faces, motion.get(section, b"")))
            model = len(moving)
        elif kind >= 200 and points and not any(math.dist(points[0], p) < 70 for p in centers):
            continue
        triangles = []
        marker = None
        if gate:
            a, b = gate
            yaw = math.atan2(a[2]-b[2], b[0]-a[0])
            center = tuple((x+y)/2 for x, y in zip(a, b))
            marker = (*center, yaw)
        for number, face in enumerate(faces):
            flags, i, j, k, u, v, s, t, w, h, _, page = face
            if max(i, j, k) >= len(points) or page > 16 or max(u, v, s, t, w, h) > 65536:
                raise ValueError("Ungültiges Dreieck")
            pages = max(pages, page+1)
            surface = flags >> 16
            p, q, r = points[i], points[j], points[k]
            triangle = struct.pack("<9f", *p, *q, *r)
            if flags & 255 in (19, 23):
                selected.append((model, number if model else len(positions)//36))
            positions.extend(triangle)
            # VQT6 indexes the rendered triangles. Only SRF-referenced faces
            # participate, so decorative meshes don't obstruct a jump.
            contact = surface if refs and (section, number) in refs and (
                10 <= surface < 30 or surface in (80, 90, 110, 131)) else 0
            contacts.append((contact, section))
            for x, y in ((u, v), (s, t), (w, h)):
                u_atlas = (page % 4 + x/65536)/4
                # Negative U marks animated water. Retain the original texture detail.
                if surface == 78 and flags & 0xffff == 19:
                    u_atlas -= 2
                texture.append((u_atlas, page//4 + y/65536))
            if refs is not None and (section, number) not in refs:
                continue
            if refs is not None:
                xs, _, zs = zip(p, q, r)
                terrain.append((min(xs), max(xs), min(zs), max(zs), (surface, p, q, r)))
            if kind <= 8 and surface < 78:
                if 10 <= surface < 20:
                    elevated.add(section)
                materials.append(surface)
                sectors.append(section)
                road.extend(triangle)
                triangles.append((p, q, r))
            # Keep jump gaps and shared edges between two road faces open.
            for x, y, inside in ((p, q, r), (q, r, p), (r, p, q)):
                edge = tuple(sorted((x, y)))
                if surface >= 78:
                    borders.setdefault(edge, set()).add(surface)
                elif kind <= 8:
                    pavement[edge] = None if edge in pavement else inside
                    if not gate:
                        continue
                    dx, dz = x[0]-y[0], x[2]-y[2]
                    along = abs(dx*math.sin(yaw) + dz*math.cos(yaw))
                    if along > 0.68 * math.hypot(dx, dz):
                        sides.add(edge)
        entries.append((kind, marker, triangles))
        if marker and kind in (0, 1, 2, 4, 5, 6):
            safe = project_gate(marker, triangles)
            if kind == 1:
                start = safe
            elif safe:
                gates.append(safe)
    if table is None and moving:
        table = RoadTable(parts)
    route = table.route if table else []
    for (a, b), inside in pavement.items():
        if inside is None:
            continue
        codes = borders.get((a, b), set())
        if (codes and (a, b) in sides) or (refs is not None and contact_edge(a, b, inside, codes, route, terrain)):
            c, d = (a[0], a[1]+1.4, a[2]), (b[0], b[1]+1.4, b[2])
            rails.extend(struct.pack("<18f", *a, *b, *c, *b, *d, *c))
    if not start or not road:
        raise ValueError("Start oder Fahrbahn fehlt")
    rows, pixels = atlas(files, pages)
    if layers is not None and "shd" in files and "conv" in files:
        layers.append(shading(files, pages, parts, selected, len(positions)//36, len(moving), interval))
    links = {i: j for i, j in table.following.items() if i in elevated} if table else None
    ramps = list(jumps(entries, links))
    header = struct.pack("<4s6I", b"VQT1", rows, len(positions)//36, len(road)//36,
                         len(rails)//36, len(gates)+1, len(ramps))
    markers = b"".join(struct.pack("<4f", *g) for g in [start, *gates])
    markers += b"".join(struct.pack("<7f", *r) for r in ramps)
    uv = b"".join(struct.pack("<2f", u, v/rows) for u, v in texture)
    data = header + markers + positions + uv + road + rails + pixels
    if refs is None and not moving:
        return data
    if name == "canada":
        # Lightning is spawned relative to the PLC origin of a road sector.
        # Keep the same order as the racing line, including reordered forks.
        for i, _ in route:
            x, y, z = struct.unpack_from("<3i", files["plc"], 12+20*i)
            sources.append((301, x*XZ, y*Y, z*XZ))
    extra = struct.pack("<II", len(route), len(sources))
    extra += b"".join(struct.pack("<3f", *pt) for _, pt in route)
    extra += b"".join(struct.pack("<I3f", *pt) for pt in sources)
    version = b"VQT5" if table.targets else b"VQT4"
    if table.targets:
        extra += struct.pack("<I", len(table.sections))
    for i in table.sections:
        center = restart_center(*parts[i][2:])
        if center is None:
            raise ValueError("Keine Rücksetzfläche im Streckenabschnitt")
        extra += struct.pack("<3f", *center)
    order = {section: i for i, section in enumerate(table.sections)}
    if table.targets:
        extra += b"".join(struct.pack("<Hf", order[table.targets[i]], table.yaws[i]) for i in table.sections)
    extra += struct.pack(f"<{len(sectors)}h", *(order.get(s, -1) for s in sectors))
    if table.targets and refs:
        version = b"VQT7"
        # Low byte = contact type. The upper bits store a one-based
        # recovery section for contacts on the crossing below a ramp.
        extra += struct.pack(f"<{len(contacts)}I", *(
            code | ((order.get(i, -1)+1) << 8) if code in (110, 131) else code
            for code, i in contacts))
        # PLC bits 16..23 select the camera rise for each road section.
        # Keep recovery order so a fork's second column has its own heights.
        extra += camera_codes(files["plc"], table.sections)
    return (version + data[4:] + materials + struct.pack("<I", len(moving))
            + b"".join(moving) + extra)


def camera_codes(plc, sections):
    codes = bytes(plc[10+20*i] for i in sections)
    if any(code > 20 for code in codes):
        raise ValueError("Unbekannte Kamerahöhe")
    return codes


def convert(path, output=OUTPUT):
    levels = read_levels(path)
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output) as temp:
        for name, files in levels.items():
            try:
                layers, grid = [], []
                data = geometry(files, name, layers=layers, grid=grid, interval=DEFAULT_INTERVALS[TRACKS.index(name)])
                if grid:
                    (Path(temp) / (name + ".vqh")).write_bytes(grid[0])
                if layers:
                    (Path(temp) / (name + ".vqs")).write_bytes(layers[0])
            except (struct.error, ValueError) as error:
                raise ValueError(f"{name} – {error}") from error
            (Path(temp) / (name + ".vqt")).write_bytes(data)
            print(name, "Atlaszeilen, Dreiecke, Fahrbahn, Banden, Rücksetzpunkte, Sprünge",
                  struct.unpack_from("<6I", data, 4))
        for file in Path(temp).iterdir():
            file.replace(output / file.name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    convert(args.archive, args.output)
