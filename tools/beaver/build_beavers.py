"""Generate six Lottie beaver animations (morning/afternoon/night x period/regular).

Art is authored as SVG strings (with named parts), imported with the lottie
Python package's SVG parser, and animated with keyframes set in code.
No Lottie JSON is written by hand.
"""
import os
import re
import sys

from lottie.parsers.svg import parse_svg_file
from lottie.exporters.core import export_lottie
from lottie.nvector import NVector
from lottie.objects.easing import Sigmoid
from lottie.objects.shapes import Group, TransformShape
from lottie.objects.layers import ShapeLayer

HERE = os.path.dirname(os.path.abspath(__file__))
SVG_DIR = os.path.join(HERE, "svg")
JSON_DIR = os.path.join(HERE, "..", "..", "Packages", "PeriodCore", "Sources", "PeriodCore", "Resources", "Beaver")
FPS = 30

FUR = "#8B5A2B"
FUR_DARK = "#6B4420"
FUR_MID = "#7A4D24"
BELLY = "#E8C9A0"
INK = "#2B1A10"
TAIL = "#4A3020"

# ----------------------------------------------------------------- artwork
# Every animated part is a named group (id). Pivots are chosen in code.
BEAVER = f"""
<g id="beaver">
  <g id="tail"><ellipse cx="110" cy="330" rx="50" ry="22" fill="{TAIL}"/></g>
  <g id="body">
    <ellipse cx="200" cy="270" rx="95" ry="80" fill="{FUR}"/>
    <ellipse cx="200" cy="285" rx="62" ry="52" fill="{BELLY}"/>
  </g>
  <g id="feet">
    <ellipse cx="160" cy="352" rx="28" ry="13" fill="{FUR_DARK}"/>
    <ellipse cx="240" cy="352" rx="28" ry="13" fill="{FUR_DARK}"/>
  </g>
  <g id="armL"><ellipse cx="118" cy="265" rx="20" ry="42" fill="{FUR_MID}"/></g>
  <g id="armR">
    <ellipse cx="282" cy="265" rx="20" ry="42" fill="{FUR_MID}"/>
    <g id="mug">
      <rect x="296" y="278" width="34" height="38" rx="6" fill="#FFFFFF" stroke="#D8CBB0" stroke-width="2"/>
      <rect x="300" y="284" width="26" height="8" fill="#8B5A2B"/>
      <path d="M330 290 q12 0 0 16" fill="none" stroke="#D8CBB0" stroke-width="4"/>
    </g>
  </g>
  <g id="head">
    <circle cx="138" cy="95" r="20" fill="{FUR_DARK}"/>
    <circle cx="262" cy="95" r="20" fill="{FUR_DARK}"/>
    <circle cx="200" cy="160" r="78" fill="{FUR}"/>
    <ellipse cx="200" cy="195" rx="44" ry="34" fill="{BELLY}"/>
    <ellipse cx="200" cy="180" rx="13" ry="9" fill="{INK}"/>
    <circle cx="145" cy="180" r="13" fill="#E8957F" opacity="0.7"/>
    <circle cx="255" cy="180" r="13" fill="#E8957F" opacity="0.7"/>
    <g id="eyeL">
      <circle cx="172" cy="148" r="10" fill="{INK}"/>
      <circle cx="175" cy="144" r="3" fill="#FFFFFF"/>
    </g>
    <g id="eyeR">
      <circle cx="228" cy="148" r="10" fill="{INK}"/>
      <circle cx="231" cy="144" r="3" fill="#FFFFFF"/>
    </g>
    <rect id="teeth" x="194" y="210" width="12" height="18" rx="3" fill="#FFFFFF" stroke="#D8CBB0" stroke-width="1.5"/>
  </g>
</g>
"""

# Heating pad drawn on the belly, inside the beaver group so it moves with it.
PAD = f"""
<g id="pad">
  <rect x="160" y="250" width="80" height="46" rx="18" fill="#E4577A"/>
  <ellipse cx="180" cy="262" rx="14" ry="5" fill="#FFB3C6"/>
</g>
"""


def svg_doc(bg_elems, beaver_inner):
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="400" height="400" viewBox="0 0 400 400">
{bg_elems}
{beaver_inner}
</svg>
"""


def sun_elems(cx, cy):
    return f"""
<g id="sun">
  <circle cx="{cx}" cy="{cy}" r="50" fill="#FFF3C4" opacity="0.6"/>
  <circle cx="{cx}" cy="{cy}" r="36" fill="#FFC93C"/>
</g>"""


def cloud_elems():
    return """
<g id="cloud">
  <circle cx="70" cy="90" r="22" fill="#FFFFFF"/>
  <circle cx="95" cy="80" r="28" fill="#FFFFFF"/>
  <circle cx="120" cy="92" r="20" fill="#FFFFFF"/>
</g>"""


def stars_elems():
    pts = [(60, 60), (120, 40), (250, 40), (40, 150), (370, 170)]
    return "".join(
        f'<g id="star{i + 1}"><circle cx="{x}" cy="{y}" r="2.5" fill="#FFFFFF"/></g>'
        for i, (x, y) in enumerate(pts)
    )


def moon_elems():
    return '<circle cx="325" cy="85" r="30" fill="#F6E7B5"/>'


def zzz_elems():
    return """
<g id="zzz">
  <path d="M292 168 h12 l-12 12 h12" fill="none" stroke="#FFFFFF" stroke-width="3"/>
  <path d="M306 146 h9 l-9 9 h9" fill="none" stroke="#FFFFFF" stroke-width="2.5"/>
</g>"""


def steam_elems():
    return """
<g id="steam">
  <path d="M312 268 q-6 -8 0 -16 q6 -8 0 -16" fill="none" stroke="#C9B9A5" stroke-width="3"/>
  <path d="M324 268 q-6 -8 0 -16 q6 -8 0 -16" fill="none" stroke="#C9B9A5" stroke-width="3"/>
</g>"""


def build_svg(time_of_day, period):
    if time_of_day == "morning":
        bg = '<rect width="400" height="400" fill="#FFE9C7"/>'
        ground = '<ellipse cx="200" cy="420" rx="300" ry="90" fill="#BFE3A6"/>'
        scene = sun_elems(325, 95) + ground
    elif time_of_day == "afternoon":
        bg = '<rect width="400" height="400" fill="#BFE9FF"/>'
        ground = '<ellipse cx="200" cy="420" rx="300" ry="90" fill="#9BD98A"/>'
        scene = sun_elems(320, 80) + cloud_elems() + ground
    else:  # night
        bg = '<rect width="400" height="400" fill="#1B2747"/>'
        ground = '<ellipse cx="200" cy="420" rx="300" ry="90" fill="#10203A"/>'
        scene = moon_elems() + stars_elems() + ground + zzz_elems()

    tint = ""
    extras = ""
    if period:
        tint = '<rect width="400" height="400" fill="#FF5C7A" opacity="0.12"/>'
        extras = PAD
    if time_of_day == "morning":
        scene += steam_elems()

    beaver_inner = BEAVER
    if time_of_day != "morning":
        # The mug belongs to the morning scene only.
        beaver_inner = re.sub(r'<g id="mug">.*?</g>\s*', "", beaver_inner, flags=re.S)
    # Insert the pad just after the body group so it sits on the belly.
    if extras:
        beaver_inner = beaver_inner.replace(
            '<g id="feet">', extras + '  <g id="feet">', 1
        )
    return svg_doc(bg + tint + scene, beaver_inner)


# ---------------------------------------------------------- animation tools
class GroupHandle:
    """Exposes a named Group's TransformShape as `.transform`."""

    def __init__(self, group):
        self.group = group
        tr = [s for s in group.shapes if isinstance(s, TransformShape)]
        self.transform = tr[0]


def find_groups(owner, found=None):
    """Recursively index named Group objects (ids from the SVG) by name."""
    found = {} if found is None else found
    children = getattr(owner, "layers", None) or getattr(owner, "shapes", None) or []
    for child in children:
        if isinstance(child, Group) and getattr(child, "name", None):
            found.setdefault(child.name, GroupHandle(child))
        if isinstance(child, (Group, ShapeLayer)):
            find_groups(child, found)
    return found


def pivot(group, x, y):
    group.transform.anchor_point.value = NVector(x, y)
    group.transform.position.value = NVector(x, y)


def key_pos(prop, pts, ease=Sigmoid()):
    """pts: list of (frame, (x, y)) offsets from the rest position."""
    for t, (dx, dy) in pts:
        prop.add_keyframe(t, NVector(dx, dy), ease)


def key_scalar(prop, pts, ease=Sigmoid()):
    for t, v in pts:
        prop.add_keyframe(t, v, ease)


def key_vec(prop, pts, ease=Sigmoid()):
    for t, (x, y) in pts:
        prop.add_keyframe(t, NVector(x, y), ease)


def offset_position(group, pts):
    """Keyframes move the group relative to its (pivot) rest position."""
    p = group.transform.position
    base = group.transform.anchor_point.value if hasattr(group.transform.anchor_point, "value") else None
    key_pos(p, pts)


def animate(anim, n, time_of_day, period):
    groups = find_groups(anim)

    def g(name):
        return groups.get(name)

    # Period days move slower and gentler; non-period moves livelier.
    amp = 0.5 if period else 1.0

    # Structure of the beaver: outer wrapper bobs, inner parts pivot.
    beaver = g("beaver")
    tail = g("tail")
    head = g("head")
    armL = g("armL")
    armR = g("armR")
    eyeL = g("eyeL")
    eyeR = g("eyeR")
    pad = g("pad")
    sun = g("sun")
    cloud = g("cloud")
    steam = g("steam")
    zzz = g("zzz")
    mug = g("mug")

    # Head and body pivots (absolute coordinates).
    pivot(head, 200, 240)
    pivot(tail, 160, 330)
    pivot(armL, 118, 235)
    pivot(armR, 282, 235)
    if eyeL:
        pivot(eyeL, 172, 148)
    if eyeR:
        pivot(eyeR, 228, 148)
    if pad:
        pivot(pad, 200, 273)

    # Eyes: period days look a little tired (slightly lower lids).
    eye_open_y = 85 if period else 100
    if time_of_day == "night":
        eye_open_y = 25  # sleepy, mostly closed

    for eye in (eyeL, eyeR):
        if eye:
            eye.transform.scale.value = NVector(100, eye_open_y)

    # Overall bob: a bouncy afternoon, a gentle breath at night.
    if time_of_day == "afternoon":
        bob = [(0, (0, 0)), (n // 2, (0, -7 * amp)), (n, (0, 0))]
    elif time_of_day == "morning":
        bob = [(0, (0, 0)), (n // 2, (0, -4 * amp)), (n, (0, 0))]
    else:
        bob = [(0, (0, 0)), (n // 2, (0, -2 * amp)), (n, (0, 0))]
    key_pos(beaver.transform.position, bob)

    # Head tilts with the bob.
    key_scalar(head.transform.rotation, [(0, 0), (n // 2, 2 * amp), (n, 0)])

    # Tail wag.
    wag = 8 if time_of_day != "afternoon" else 12
    wag_pts = [(0, 0), (n // 4, -wag * amp), (n // 2, 0), (3 * n // 4, wag * amp), (n, 0)]
    key_scalar(tail.transform.rotation, wag_pts)

    # Blink (not at night; eyes already mostly closed).
    if time_of_day != "night":
        b = int(n * 0.8)
        for eye in (eyeL, eyeR):
            key_vec(
                eye.transform.scale,
                [(0, (100, eye_open_y)), (b, (100, eye_open_y)),
                 (b + 2, (100, 10)), (b + 4, (100, eye_open_y)), (n, (100, eye_open_y))],
                ease=Sigmoid(),
            )

    # Arms.
    if time_of_day == "morning":
        # Holding the mug: a slow sip motion.
        key_scalar(armR.transform.rotation, [(0, 0), (n // 2, -14 * amp), (n, 0)])
    elif time_of_day == "afternoon":
        # A friendly wave, alternating arms.
        key_scalar(armL.transform.rotation, [(0, 0), (n // 2, 22 * amp), (n, 0)])
        key_scalar(armR.transform.rotation, [(0, 0), (n // 2, -22 * amp), (n, 0)])

    # Sun gently bobs.
    if sun:
        key_pos(sun.transform.position, [(0, (0, 0)), (n // 2, (0, -5 * amp)), (n, (0, 0))])

    # Afternoon clouds drift.
    if cloud:
        key_pos(cloud.transform.position, [(0, (0, 0)), (n // 2, (30, 0)), (n, (0, 0))])

    # Morning steam rises and fades.
    if steam:
        key_pos(steam.transform.position, [(0, (0, 0)), (n, (0, 0))])
        key_scalar(steam.transform.opacity,
                   [(0, 0), (int(n * 0.2), 100), (int(n * 0.66), 0), (n, 0)])
        key_pos(steam.transform.position,
                [(0, (0, 0)), (int(n * 0.66), (0, -25)), (n, (0, 0))])

    # Night: stars twinkle, zzz floats up.
    if time_of_day == "night":
        for i in range(1, 6):
            star = g(f"star{i}")
            if star:
                shift = (i * n // 5) % n
                pts = [(0, 100), (n // 4, 30), (n // 2, 100), (3 * n // 4, 30), (n, 100)]
                key_scalar(star.transform.opacity,
                           [((t + shift) % n if (t + shift) % n else 0, v) for t, v in pts],
                           ease=Sigmoid())
        if zzz:
            key_pos(zzz.transform.position,
                    [(0, (0, 0)), (int(n * 0.33), (0, -15)), (int(n * 0.66), (0, -30)), (n, (0, 0))])
            key_scalar(zzz.transform.opacity,
                       [(0, 0), (int(n * 0.33), 100), (int(n * 0.66), 0), (n, 0)])

    # Period: a heating pad that gently pulses as it warms.
    if pad:
        key_vec(pad.transform.scale,
                [(0, (100, 100)), (n // 2, (103, 103)), (n, (100, 100))])


def make(time_of_day, period):
    name = f"beaver-{time_of_day}-{'period' if period else 'regular'}"
    svg_path = os.path.join(SVG_DIR, name + ".svg")
    json_path = os.path.join(JSON_DIR, name + ".json")

    svg_text = build_svg(time_of_day, period)
    with open(svg_path, "w") as f:
        f.write(svg_text)

    n = {"morning": 60, "afternoon": 45, "night": 120}[time_of_day]
    if period:
        n = int(n * 1.5)  # slower rhythm on period days

    anim = parse_svg_file(svg_path)
    anim.frame_rate = FPS
    anim.in_point = 0
    anim.out_point = n
    anim.width = 400
    anim.height = 400
    animate(anim, n, time_of_day, period)

    with open(json_path, "w") as f:
        export_lottie(anim, f)
    print("wrote", json_path)


if __name__ == "__main__":
    os.makedirs(SVG_DIR, exist_ok=True)
    os.makedirs(JSON_DIR, exist_ok=True)
    states = [(t, p) for t in ("morning", "afternoon", "night") for p in (False, True)]
    for t, p in states:
        make(t, p)
    sys.exit(0)
