"""Rig V5 and save a separate six-second V6 greeting study.

Blender --background docs/assets/brand/3d/spor-mascot-v5.blend
  --python scripts/rig-spor-mascot.py -- --output-dir docs/assets/brand/3d
  --preview-dir /tmp/spor-v6 [--render-animation]
"""

import argparse
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector, Quaternion


def smooth(low, high, value):
    t = max(0, min(1, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)


def rotate_world(bone, axis, angle):
    local_axis = bone.bone.matrix_local.to_3x3().inverted() @ Vector(axis)
    bone.rotation_mode = 'QUATERNION'
    bone.rotation_quaternion = Quaternion(local_axis, angle)


parser = argparse.ArgumentParser()
parser.add_argument('--output-dir', type=Path, required=True)
parser.add_argument('--preview-dir', type=Path, required=True)
parser.add_argument('--render-animation', action='store_true')
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:])
args.output_dir.mkdir(parents=True, exist_ok=True)
args.preview_dir.mkdir(parents=True, exist_ok=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
skin = bpy.data.objects['SPOR • sammenhengende formstudie']
face = list(skin.children)
assert len(face) == 3 and skin.animation_data is None
assert not any(mod.type == 'ARMATURE' for mod in skin.modifiers)

# Bake the small face objects into the same coordinate space as the skin.
for obj in face:
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

data = bpy.data.armatures.new('Spor • deformskjelett')
rig = bpy.data.objects.new('SPOR • animasjonsrigg V6', data)
scene.collection.objects.link(rig)
rig.show_in_front = True
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')


def bone(name, head, tail, parent=None):
    result = data.edit_bones.new(name)
    result.head, result.tail = head, tail
    if parent:
        result.parent = data.edit_bones[parent]
    return result


bone('Root', (0, 0, 0), (0, 0, 0.30))
bone('Kropp', (0, 0, 0.65), (0, 0, 2.45), 'Root')
for name, sign in [('L', -1), ('R', 1)]:
    bone(f'Arm.{name}', (sign * 1.04, 0, 1.95), (sign * 1.27, -0.04, 1.32), 'Kropp')
    # Feet inherit only the stationary root, not breathing or shoulder motion.
    bone(f'Fot.{name}', (sign * 0.60, 0, 0.52), (sign * 0.69, -0.60, 0.26), 'Root')
bpy.ops.object.mode_set(mode='OBJECT')
data.bones['Root'].use_deform = False

groups = {name: skin.vertex_groups.new(name=name) for name in ['Kropp', 'Arm.L', 'Arm.R', 'Fot.L', 'Fot.R']}
for vertex in skin.data.vertices:
    x, y, z = vertex.co
    body = smooth(0.48, 1.06, z)
    arm = smooth(1.00, 1.30, abs(x)) * smooth(1.12, 1.40, z) * (1 - smooth(1.85, 2.08, z))
    arm *= 1 - smooth(0.16, 0.30, abs(y + 0.04))
    side = 'L' if x < 0 else 'R'
    weights = {'Kropp': body * (1 - arm), f'Arm.{side}': body * arm, f'Fot.{side}': 1 - body}
    for name, weight in weights.items():
        if weight > 0:
            groups[name].add([vertex.index], weight, 'REPLACE')

for obj in [skin] + face:
    if obj != skin:
        group = obj.vertex_groups.new(name='Kropp')
        group.add(list(range(len(obj.data.vertices))), 1.0, 'REPLACE')
    mod = obj.modifiers.new('Spor • myk deformasjon', 'ARMATURE')
    mod.object = rig
    mod.use_deform_preserve_volume = True
    bpy.context.view_layer.objects.active = obj
    # Deform the base mesh first, then smooth its final shape.
    bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)

eyes = [obj for obj in face if 'øye' in obj.name]
assert len(eyes) == 2
bpy.context.view_layer.update()
surface = skin.evaluated_get(bpy.context.evaluated_depsgraph_get())
for eye in eyes:
    eye.shape_key_add(name='Basis')
    blink = eye.shape_key_add(name='Blunk')
    center_z = sum(v.co.z for v in eye.data.vertices) / len(eye.data.vertices)
    for original, target in zip(eye.data.vertices, blink.data):
        p = original.co
        z = center_z + (p.z - center_z) * 0.10
        hit_a, a, _, _ = surface.ray_cast(Vector((p.x, -5, p.z)), Vector((0, 1, 0)))
        hit_b, b, _, _ = surface.ray_cast(Vector((p.x, -5, z)), Vector((0, 1, 0)))
        assert hit_a and hit_b
        target.co = (p.x, b.y + (p.y - a.y), z)

scene.frame_start, scene.frame_end = 1, 144
scene.render.fps = 24
for frame in range(1, 146):
    phase = math.tau * (frame - 1) / 144
    breathing = math.sin(phase * 2)
    envelope = smooth(20, 44, frame) * (1 - smooth(100, 124, frame))
    wrist = 0.11 * math.sin(math.tau * (frame - 44) / 24) * smooth(44, 50, frame) * (1 - smooth(94, 100, frame))
    body = rig.pose.bones['Kropp']
    body.scale = (1 - 0.0025 * breathing, 1 + 0.005 * breathing, 1 - 0.0025 * breathing)
    rotate_world(body, (0, 1, 0), 0.006 * math.sin(phase) - 0.012 * envelope)
    body.keyframe_insert('scale', frame=frame)
    body.keyframe_insert('rotation_quaternion', frame=frame)
    arm = rig.pose.bones['Arm.R']
    rotate_world(arm, (0, 1, 0), (-1.00 + wrist) * envelope)
    arm.keyframe_insert('rotation_quaternion', frame=frame)
    for eye in eyes:
        blink = max(1 - smooth(0, 4, abs(frame - 36)), 1 - smooth(0, 4, abs(frame - 112)))
        eye.data.shape_keys.key_blocks['Blunk'].value = blink
        eye.data.shape_keys.key_blocks['Blunk'].keyframe_insert('value', frame=frame)

scene['Om prototypen'] = 'Spor V6: seks sekunder med pust, to blunk og et lite vink. Plantede føtter. Armature/vekter og blunk-shape keys er redigerbare. Dette er en deformasjonstest, ikke ferdig produksjonsrigg eller gange.'
scene.frame_set(1)
bpy.context.view_layer.objects.active = skin
bpy.ops.object.select_all(action='DESELECT')
skin.select_set(True)
scene.render.filepath = str(args.preview_dir / 'spor-v6-neutral.png')
bpy.ops.wm.save_as_mainfile(filepath=str(args.output_dir / 'spor-mascot-v6.blend'), compress=True)
for frame, name in [(1, 'neutral'), (36, 'blink'), (64, 'wave')]:
    scene.frame_set(frame)
    scene.render.filepath = str(args.preview_dir / f'spor-v6-{name}.png')
    bpy.ops.render.render(write_still=True)
if args.render_animation:
    scene.cycles.samples = 12
    scene.render.resolution_percentage = 60
    scene.frame_step = 2
    scene.render.filepath = str(args.preview_dir / 'frames' / 'spor-')
    (args.preview_dir / 'frames').mkdir(exist_ok=True)
    bpy.ops.render.render(animation=True)
print('SPOR_RIG_V6_OK')
