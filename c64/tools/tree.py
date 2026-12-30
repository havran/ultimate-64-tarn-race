"""The order of drawing of a complicated shape: a tree of planes (BSP). Seen from the front of a plane one draws what is behind it, then the faces in it, then what
is in front of it; seen from behind, the other way round. So a shape can have any form, not only a stack of convex parts, as long as its faces are flat."""
import hashlib
import math
import os
import pickle
import random

FLAT = 1.6              # points are whole numbers: so far they can be from their plane


def sub(a, b):
    return tuple(p - q for p, q in zip(a, b))


def dot(a, b):
    return sum(p * q for p, q in zip(a, b))


def normal_of(points):
    n = [0, 0, 0]
    for a, b in zip(points, points[1:] + points[:1]):
        for i in range(3):
            j, k = (i + 1) % 3, (i + 2) % 3
            n[i] += a[j] * b[k] - a[k] * b[j]
    size = math.sqrt(dot(n, n))
    return tuple(c / size for c in n)


class Face:
    def __init__(self, points, tone, order, n=None):
        self.points, self.tone, self.order = [tuple(p) for p in points], tone, order
        self.n = n or normal_of(self.points)
        self.d = sum(dot(self.n, p) for p in points) / len(points)
        assert n or max(abs(dot(self.n, p) - self.d) for p in points) < FLAT, ("not flat", points, max(abs(dot(self.n, p) - self.d) for p in points))


class Plane:
    """One without a face that keeps the parts of a shape apart: at the height of a corner and so on"""
    def __init__(self, axis, at):
        self.n, self.d = tuple(float(i == axis) for i in range(3)), at


class Node:
    def __init__(self, face):
        self.n, self.d, self.faces, self.front, self.back = face.n, face.d, [], None, None


def cut(face, n, d):
    """-> what is in front of the plane, what is behind it"""
    out = [], []
    side = [dot(n, p) - d for p in face.points]
    count = len(side)
    for i in range(count):
        j = (i + 1) % count
        a, b = side[i], side[j]
        if a > -FLAT:
            out[0].append(face.points[i])
        if a < FLAT:
            out[1].append(face.points[i])
        if a >= FLAT and b <= -FLAT or a <= -FLAT and b >= FLAT:
            t = a / (a - b)
            p = tuple(round(u + (v - u) * t) for u, v in zip(face.points[i], face.points[j]))
            out[0].append(p)
            out[1].append(p)
    return [Face(q, face.tone, face.order, face.n) if len(q) > 2 else None for q in out]


def build(faces, planes, chance):
    if not faces:
        return None
    best = None
    for one in (faces if len(faces) < 13 else chance.sample(faces, 12)) + chance.sample(planes, min(12, len(planes))) * (len(faces) > 1):
        front, back, own, cuts = [], [], [], 0
        for f in faces:
            side = [dot(one.n, p) - one.d for p in f.points]
            if f is one or max(map(abs, side)) < FLAT:
                (own if dot(f.n, one.n) > .9 else back).append(f)
            elif min(side) > -FLAT:
                front.append(f)
            elif max(side) < FLAT:
                back.append(f)
            else:
                a, b = cut(f, one.n, one.d)
                front += [a] * (a is not None)
                back += [b] * (b is not None)
                cuts += 1
        if not own and (not front or not back):
            continue
        value = cuts * 12 + 4 * (not own) + abs(len(front) - len(back)) * .3 - len(own) + chance.random() * 2
        if best is None or value < best[0]:
            best = value, one, front, own, back
    _, one, front, own, back = best
    node = Node(one)
    node.faces = sorted(own, key=lambda f: f.order)         # what is painted on a wall comes after the wall
    node.front, node.back = build(front, planes, chance), build(back, planes, chance)
    return node


def nodes_of(node):
    return [node] + nodes_of(node.front) + nodes_of(node.back) if node else []


def make(polygons, tries=150):
    """polygons: (points clockwise from outside, tone). -> the best of some trees. That takes seconds, so it is kept in build"""
    with open(os.path.abspath(__file__), "rb") as f:
        key = hashlib.sha1(f.read() + repr((polygons, tries)).encode()).hexdigest()
    kept = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "build", "tree_%s.pickle" % key[:16])
    if os.path.exists(kept):
        with open(kept, "rb") as f:
            return pickle.load(f)
    faces = [Face(p, t, i) for i, (p, t) in enumerate(polygons)]
    planes = [Plane(i, v) for i in range(3) for v in sorted({p[i] for f in faces for p in f.points})]
    best = None
    for seed in range(tries):
        node = build(faces, planes, random.Random(seed))
        all_ = nodes_of(node)
        value = sum(len(n.faces) for n in all_) * 2 + len(all_)
        if best is None or value < best[0]:
            best = value, node
    os.makedirs(os.path.dirname(kept), exist_ok=True)
    with open(kept, "wb") as f:
        pickle.dump(best[1], f)
    return best[1]


def order(node, eye):
    """The faces that can be seen from there, in the order of drawing"""
    if node is None:
        return []
    if dot(node.n, eye) > node.d:
        return order(node.back, eye) + node.faces + order(node.front, eye)
    return order(node.front, eye) + order(node.back, eye)
