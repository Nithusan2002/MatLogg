"""Refine V6 shoulder weights and save a separate V7 walk/greeting study.

Blender --background docs/assets/brand/3d/spor-mascot-v6.blend
  --python scripts/animate-spor-walk.py -- --output-dir docs/assets/brand/3d
  --preview-dir /tmp/spor-v7 [--render-animation]
"""

import argparse
import math
from pathlib import Path
import runpy
import sys

import bpy
from mathutils import Vector, Quaternion


def smooth(low, high, value):
    t = max(0, min(1, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)


def rotate_world(bone, axis, angle):
    bone.rotation_mode = 'QUATERNION'
    bone.rotation_quaternion = Quaternion(bone.bone.matrix_local.to_3x3().inverted() @ Vector(axis), angle)


def move_world(bone, offset):
    bone.location = bone.bone.matrix_local.to_3x3().inverted() @ Vector(offset)


parser = argparse.ArgumentParser()
parser.add_argument('--output-dir', type=Path, required=True)
parser.add_argument('--preview-dir', type=Path, required=True)
parser.add_argument('--render-animation', action='store_true')
parser.add_argument('--skip-stills', action='store_true')
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:])
args.output_dir.mkdir(parents=True, exist_ok=True)
args.preview_dir.mkdir(parents=True, exist_ok=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
skin = bpy.data.objects['SPOR • sammenhengende formstudie']
rig = bpy.data.objects['SPOR • animasjonsrigg V6']
rig.name = 'SPOR • animasjonsrigg V7'
shape = runpy.run_path(str(Path(__file__).with_name('create-spor-mascot.py')))
groups = {name: skin.vertex_groups[name] for name in ['Kropp', 'Arm.L', 'Arm.R', 'Fot.L', 'Fot.R']}
for group in groups.values():
    group.remove(list(range(len(skin.data.vertices))))
for vertex in skin.data.vertices:
    x, y, z = vertex.co
    body = smooth(0.48, 1.06, z)
    radius = shape['body_radius'](z)
    ratio = math.hypot((x - shape['body_center_x'](z)) / radius, y / (0.71 * radius)) if radius > 0.01 else 0
    # Weight the protruding flipper, rather than pulling the side of the belly.
    arm = smooth(0.99, 1.14, ratio) * smooth(1.12, 1.42, z) * (1 - smooth(1.80, 2.06, z))
    arm *= 1 - smooth(0.19, 0.32, abs(y + 0.04))
    side = 'L' if x < 0 else 'R'
    for name, weight in {'Kropp': body * (1 - arm), f'Arm.{side}': body * arm, f'Fot.{side}': 1 - body}.items():
        if weight > 0:
            groups[name].add([vertex.index], weight, 'REPLACE')

# Retain the greeting as a separate selectable action with stationary root.
greeting = rig.animation_data.action.copy()
greeting.name = 'Spor • Hilsen V7'
greeting.use_fake_user = True
rig.animation_data.action = greeting
for frame in [1, 145]:
    for pose in rig.pose.bones:
        pose.location = (0, 0, 0)
        pose.keyframe_insert('location', frame=frame)
        if pose.name != 'Kropp':
            pose.scale = (1, 1, 1)
            pose.keyframe_insert('scale', frame=frame)
        if pose.name not in ['Kropp', 'Arm.R']:
            pose.rotation_mode = 'QUATERNION'
            pose.rotation_quaternion = (1, 0, 0, 0)
            pose.keyframe_insert('rotation_quaternion', frame=frame)
scene.frame_set(64)
scene.render.filepath = str(args.preview_dir / 'spor-v7-shoulder.png')
if not args.skip_stills:
    bpy.ops.render.render(write_still=True)

# A forward gait: stance feet cancel root travel; the camera follows the root.
# Three two-second cycles give a six-second preview without a visible reset.
rig.animation_data.action = None
stride = 0.38
speed = stride / 24
for frame in range(1, 146):
    time = frame - 1
    phase = math.tau * time / 48
    for pose in rig.pose.bones:
        pose.location = (0, 0, 0)
        pose.rotation_mode = 'QUATERNION'
        pose.rotation_quaternion = (1, 0, 0, 0)
        pose.scale = (1, 1, 1)
    root = rig.pose.bones['Root']
    move_world(root, (0, -speed * time, 0))
    torso = rig.pose.bones['Kropp']
    move_world(torso, (-0.045 * math.sin(phase), 0, 0.018 * (1 - math.cos(2 * phase))))
    rotate_world(torso, (0, 1, 0), -0.012 * math.sin(phase))
    for name, shift, sign in [('L', 0, -1), ('R', 0.5, 1)]:
        cycle = (time / 48 + shift) % 1
        foot = rig.pose.bones[f'Fot.{name}']
        if cycle < 0.5:
            # Stance: linear backward movement relative to the moving body.
            y = -stride / 2 + 2 * stride * cycle
            z = 0
        else:
            swing = (cycle - 0.5) * 2
            # Match stance velocity at lift-off and landing (C1 continuity).
            y = stride * (0.5 + swing - 6 * swing ** 2 + 4 * swing ** 3)
            z = 0.13 * math.sin(math.pi * swing) ** 2
        move_world(foot, (0, y, z))
        arm = rig.pose.bones[f'Arm.{name}']
        rotate_world(arm, (1, 0, 0), sign * 0.12 * math.sin(phase))
    for pose in rig.pose.bones:
        pose.keyframe_insert('location', frame=frame)
        pose.keyframe_insert('rotation_quaternion', frame=frame)
        pose.keyframe_insert('scale', frame=frame)
walk = rig.animation_data.action
walk.name = 'Spor • Gange V7'
walk.use_fake_user = True
for obj in [scene.camera] + [o for o in scene.objects if o.type == 'LIGHT']:
    follow = obj.constraints.new('COPY_LOCATION')
    follow.name = 'Følg Spor under gangtesten'
    follow.target, follow.subtarget = rig, 'Root'
    follow.use_offset = True
scene.frame_start, scene.frame_end = 1, 144
scene.frame_set(1)
scene.render.use_persistent_data = True
scene['Om prototypen'] = 'Spor V7: forbedrede skuldervekter, Hilsen V7 og en første Gange V7-action. Kamera og lys følger Root. Gange er aktiv ved åpning. Fremovergang med plantet standfot, uten fotrulling. Krever videre kunstnerisk finpuss.'
scene.render.filepath = str(args.preview_dir / 'spor-v7-walk.png')
bpy.ops.wm.save_as_mainfile(filepath=str(args.output_dir / 'spor-mascot-v7.blend'), compress=True)
if not args.skip_stills:
    bpy.ops.render.render(write_still=True)
if args.render_animation:
    scene.render.resolution_percentage = 50
    scene.cycles.samples = 8
    scene.frame_step = 2
    (args.preview_dir / 'frames').mkdir(exist_ok=True)
    scene.render.filepath = str(args.preview_dir / 'frames' / 'spor-')
    bpy.ops.render.render(animation=True)
print('SPOR_V7_WALK_OK')
