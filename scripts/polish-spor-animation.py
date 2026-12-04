"""Build V8 from V7: soft foot roll, shoulder smoothing and three actions.

Blender --background docs/assets/brand/3d/spor-mascot-v7.blend
  --python scripts/polish-spor-animation.py -- --output-dir docs/assets/brand/3d
"""
import argparse
import math
from pathlib import Path
import sys
import bpy
from mathutils import Vector, Quaternion


def smooth(a, b, value):
    t = max(0, min(1, (value - a) / (b - a)))
    return t * t * (3 - 2 * t)


def rotate(bone, axis, angle):
    bone.rotation_mode = 'QUATERNION'
    bone.rotation_quaternion = Quaternion(bone.bone.matrix_local.to_3x3().inverted() @ Vector(axis), angle)


def move(bone, offset):
    bone.location = bone.bone.matrix_local.to_3x3().inverted() @ Vector(offset)


parser = argparse.ArgumentParser()
parser.add_argument('--output-dir', type=Path, required=True)
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:])
args.output_dir.mkdir(parents=True, exist_ok=True)
bpy.context.preferences.filepaths.save_version = 0
s = bpy.context.scene
skin = bpy.data.objects['SPOR • sammenhengende formstudie']
rig = bpy.data.objects['SPOR • animasjonsrigg V7']
rig.name = 'SPOR • animasjonsrigg V8'
rig.animation_data.action = None
for pose in rig.pose.bones:
    pose.location, pose.scale = (0, 0, 0), (1, 1, 1)
    pose.rotation_mode = 'QUATERNION'
    pose.rotation_quaternion = (1, 0, 0, 0)
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for side, sign in [('L', -1), ('R', 1)]:
    for name, head_y, tail_y in [('Taa', -0.35, -0.86), ('Hael', 0.05, 0.58)]:
        bone = rig.data.edit_bones.new(f'{name}.{side}')
        bone.head, bone.tail = (sign * 0.69, head_y, 0.24), (sign * 0.69, tail_y, 0.24)
        bone.parent = rig.data.edit_bones[f'Fot.{side}']
bpy.ops.object.mode_set(mode='OBJECT')
for side in ['L', 'R']:
    base = skin.vertex_groups[f'Fot.{side}']
    toe = skin.vertex_groups.new(name=f'Taa.{side}')
    heel = skin.vertex_groups.new(name=f'Hael.{side}')
    for vertex in skin.data.vertices:
        weight = next((g.weight for g in vertex.groups if g.group == base.index), 0)
        if weight <= 0:
            continue
        toe_weight = weight * 0.80 * smooth(0.32, 0.75, -vertex.co.y)
        heel_weight = weight * 0.80 * smooth(0.08, 0.48, vertex.co.y)
        base.add([vertex.index], weight - toe_weight - heel_weight, 'REPLACE')
        if toe_weight:
            toe.add([vertex.index], toe_weight, 'REPLACE')
        if heel_weight:
            heel.add([vertex.index], heel_weight, 'REPLACE')

shoulder = skin.vertex_groups.new(name='Skulder • myk overgang')
for vertex in skin.data.vertices:
    x, y, z = vertex.co
    weight = smooth(0.90, 1.08, abs(x)) * (1 - smooth(1.23, 1.40, abs(x)))
    weight *= smooth(1.28, 1.48, z) * (1 - smooth(1.90, 2.09, z))
    if weight:
        shoulder.add([vertex.index], weight, 'REPLACE')
mod = skin.modifiers.new('Skulder • bevar myk form', 'CORRECTIVE_SMOOTH')
mod.show_viewport = False
mod.factor, mod.iterations = 0.35, 4
mod.vertex_group = shoulder.name
bpy.context.view_layer.objects.active = skin
bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=1)
mod.show_viewport = True

# Keep facial animation on the rig action, so one action switch changes it all.
rig['Blink'], rig['Gaze'] = 0.0, 0.0
eyes = [obj for obj in skin.children if 'øye' in obj.name]
bpy.context.view_layer.update()
surface = skin.evaluated_get(bpy.context.evaluated_depsgraph_get())
for eye in eyes:
    eye.data.shape_keys.animation_data_clear()
    eye.data.shape_keys.key_blocks['Blunk'].value = 0
    for name, shift in [('Blikk.L', -0.022), ('Blikk.R', 0.022)]:
        key = eye.shape_key_add(name=name)
        for original, target in zip(eye.data.vertices, key.data):
            p = original.co
            hit_a, a, _, _ = surface.ray_cast(Vector((p.x, -5, p.z)), Vector((0, 1, 0)))
            hit_b, b, _, _ = surface.ray_cast(Vector((p.x + shift, -5, p.z)), Vector((0, 1, 0)))
            assert hit_a and hit_b
            target.co = (p.x + shift, b.y + p.y - a.y, p.z)
    for name, prop, expression in [('Blunk', 'Blink', 'v'), ('Blikk.L', 'Gaze', 'max(0,-v)'), ('Blikk.R', 'Gaze', 'max(0,v)')]:
        driver = eye.data.shape_keys.key_blocks[name].driver_add('value').driver
        driver.type = 'SCRIPTED'
        variable = driver.variables.new()
        variable.name, variable.type = 'v', 'SINGLE_PROP'
        variable.targets[0].id = rig
        variable.targets[0].data_path = f'["{prop}"]'
        driver.expression = expression

actions = {}
for kind in ['Hvile', 'Hilsen', 'Gange']:
    rig.animation_data.action = None
    for frame in range(1, 146):
        time = frame - 1
        phase = math.tau * time / 48
        slow = math.tau * time / 144
        for bone in rig.pose.bones:
            bone.location, bone.scale = (0, 0, 0), (1, 1, 1)
            bone.rotation_quaternion = (1, 0, 0, 0)
        torso = rig.pose.bones['Kropp']
        breath = math.sin(slow * 2)
        torso.scale = (1 - 0.0025 * breath, 1 + 0.005 * breath, 1 - 0.0025 * breath)
        rotate(torso, (0, 1, 0), 0.005 * math.sin(slow))
        rig['Blink'] = max(1 - smooth(0, 4, abs(frame - 36)), 1 - smooth(0, 4, abs(frame - 112)))
        rig['Gaze'] = 0
        if kind == 'Hvile':
            rig['Gaze'] = smooth(45, 61, frame) * (1 - smooth(85, 104, frame))
        elif kind == 'Hilsen':
            envelope = smooth(19, 45, frame) * (1 - smooth(98, 126, frame))
            wave = 0.10 * math.sin(math.tau * (frame - 45) / 28) * smooth(45, 54, frame) * (1 - smooth(88, 98, frame))
            rotate(rig.pose.bones['Arm.R'], (0, 1, 0), (-0.88 + wave) * envelope)
            rotate(torso, (0, 1, 0), -0.008 * envelope)
        else:
            stride = 0.38
            move(rig.pose.bones['Root'], (0, -stride / 24 * time, 0))
            move(torso, (-0.040 * math.sin(phase), 0, 0.014 * (1 - math.cos(2 * phase))))
            torso.scale = (1, 1, 1)
            rotate(torso, (0, 1, 0), -0.010 * math.sin(phase))
            for side, shift, sign in [('L', 0, -1), ('R', 0.5, 1)]:
                cycle = (time / 48 + shift) % 1
                if cycle < 0.5:
                    y, z = -stride / 2 + 2 * stride * cycle, 0
                else:
                    swing = (cycle - 0.5) * 2
                    y = stride * (0.5 + swing - 6 * swing ** 2 + 4 * swing ** 3)
                    z = 0.13 * math.sin(math.pi * swing) ** 2
                move(rig.pose.bones[f'Fot.{side}'], (0, y, z))
                toe = (1 - smooth(0, 0.12, cycle)) if cycle < 0.5 else smooth(0.85, 1, cycle)
                heel = smooth(0.32, 0.5, cycle) if cycle < 0.5 else 1 - smooth(0.5, 0.62, cycle)
                rotate(rig.pose.bones[f'Taa.{side}'], (1, 0, 0), -0.12 * toe)
                rotate(rig.pose.bones[f'Hael.{side}'], (1, 0, 0), 0.10 * heel)
                rotate(rig.pose.bones[f'Arm.{side}'], (1, 0, 0), sign * 0.10 * math.sin(phase))
        for bone in rig.pose.bones:
            bone.keyframe_insert('location', frame=frame)
            bone.keyframe_insert('rotation_quaternion', frame=frame)
            bone.keyframe_insert('scale', frame=frame)
        for prop in ['Blink', 'Gaze']:
            rig.keyframe_insert(f'["{prop}"]', frame=frame)
    action = rig.animation_data.action
    action.name, action.use_fake_user = f'Spor • {kind} V8', True
    actions[kind] = action

rig.animation_data.action = actions['Hvile']
s.frame_start, s.frame_end = 1, 144
s.frame_set(1)
s['Om prototypen'] = 'Spor V8: Hvile, Hilsen og Gange. Samlet ansiktsstyring via riggens Blink/Gaze. Myk tå-/hælbøy, lokal skulderkorrigering. Hvile aktiv ved åpning. Fortsatt prototype; ingen appintegrasjon.'
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
for area in bpy.context.screen.areas:
    if area.type == 'DOPESHEET_EDITOR':
        area.ui_type = 'DOPESHEET'
        area.spaces.active.mode = 'ACTION'
bpy.ops.wm.save_as_mainfile(filepath=str(args.output_dir / 'spor-mascot-v8.blend'), compress=True)
print('SPOR_V8_BUILD_OK')
