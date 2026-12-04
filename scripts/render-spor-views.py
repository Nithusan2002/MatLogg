"""Render comparable angles of an existing Spor model without saving changes.

Blender --background MODEL.blend --python scripts/render-spor-views.py --
  --output-dir /tmp/spor-v4-views
"""

import argparse
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector, Matrix


parser = argparse.ArgumentParser()
parser.add_argument('--output-dir', type=Path, required=True)
parser.add_argument('--prefix', default='spor-v4')
args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:])
args.output_dir.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
camera = scene.camera
assert camera is not None
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 3.8
scene.render.resolution_x = scene.render.resolution_y = 640
scene.render.resolution_percentage = 100
scene.cycles.samples = 32
scene.render.image_settings.file_format = 'PNG'
lights = [(obj, obj.location.copy()) for obj in scene.objects if obj.type == 'LIGHT']
target = Vector((0, 0, 1.43))
for name, angle in [('front', 0), ('right', math.pi / 2), ('back', math.pi), ('left', -math.pi / 2)]:
    rotation = Matrix.Rotation(angle, 4, 'Z')
    camera.location = rotation @ Vector((0, -10, 3.0))
    camera.rotation_euler = (target - camera.location).to_track_quat('-Z', 'Y').to_euler()
    # Keep lighting relative to the camera consistent for shape comparison.
    for light, position in lights:
        light.location = rotation @ position
        light.rotation_euler = (target - light.location).to_track_quat('-Z', 'Y').to_euler()
    scene.render.filepath = str(args.output_dir / f'{args.prefix}-{name}.png')
    bpy.ops.render.render(write_still=True)
print('SPOR_VIEWS_OK: front/right/back/left; model file not modified')
