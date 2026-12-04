"""Build the editable Spor study with Blender, without external dependencies.

Run with Blender --background --python scripts/create-spor-mascot.py --
  --output-dir docs/assets/brand/3d --preview-dir /tmp/spor-preview
V5 is a static surface study; the source object rig is kept hidden in the file.
This resets the current scene; run in a fresh/background Blender process.
"""

import argparse
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector


def material(name, color, roughness=0.75):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Roughness'].default_value = roughness
    return mat


def mesh_object(name, vertices, faces, mat):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for poly in mesh.polygons:
        poly.use_smooth = True
    return obj


def rounded_mesh(name, shape, mat, rings=40, segments=64):
    # Unique poles avoid degenerate triangles at the ends of the surface.
    verts = [shape(0, 0)]
    for ring in range(1, rings):
        for segment in range(segments):
            verts.append(shape(math.pi * ring / rings, math.tau * segment / segments))
    bottom = len(verts)
    verts.append(shape(math.pi, 0))
    faces = []
    for s in range(segments):
        n = (s + 1) % segments
        faces.append((0, 1 + s, 1 + n))
    for r in range(rings - 2):
        a, b = 1 + r * segments, 1 + (r + 1) * segments
        for s in range(segments):
            n = (s + 1) % segments
            faces.append((a + s, b + s, b + n, a + n))
    last = 1 + (rings - 2) * segments
    for s in range(segments):
        faces.append((last + s, bottom, last + (s + 1) % segments))
    return mesh_object(name, verts, faces, mat)


def ellipsoid(name, location, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def pivot(name, location, parent=None):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    obj.empty_display_size = 0.2
    if parent:
        attach(obj, parent)
    return obj


def attach(obj, parent):
    bpy.context.view_layer.update()
    world = obj.matrix_world.copy()
    obj.parent = parent
    obj.matrix_world = world


def aim(obj, point):
    obj.rotation_euler = (Vector(point) - obj.location).to_track_quat('-Z', 'Y').to_euler()


def body_radius(z):
    c = max(-1, min(1, (z - 1.73) / 1.10))
    return 1.12 * (max(0, 1 - c * c) ** 0.34) * (1 - 0.25 * c)


def body_center_x(z):
    # A gentle lean in the crown, without rotating the entire character.
    height = max(0, min(1, (z - 0.63) / 2.20))
    return 0.18 * height * height


def face_y(x, z):
    radius = body_radius(z)
    return -0.71 * radius * math.sqrt(max(0, 1 - ((x - body_center_x(z)) / radius) ** 2)) - 0.012


def fuse_character(root, eyes, smile, coral):
    """Preserve the source rig, and make a separate continuous form study."""
    source = bpy.data.collections.new('KILDE • originaldeler og tidlig objektrigg')
    bpy.context.scene.collection.children.link(source)
    source_objects = [root] + list(root.children_recursive)
    bpy.context.view_layer.update()
    parts = []
    face = []
    for original in source_objects:
        is_skin = original.type == 'MESH' and original.data.materials[0] == coral
        if is_skin or original in eyes or original == smile:
            duplicate = original.copy()
            duplicate.data = original.data.copy()
            duplicate.animation_data_clear()
            duplicate.parent = None
            duplicate.matrix_world = original.matrix_world.copy()
            bpy.context.scene.collection.objects.link(duplicate)
            (parts if is_skin else face).append(duplicate)
    for obj in source_objects:
        for collection in list(obj.users_collection):
            collection.objects.unlink(obj)
        source.objects.link(obj)
    source.hide_render = True
    source.hide_viewport = True
    bpy.ops.object.select_all(action='DESELECT')
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    skin = bpy.context.object
    skin.name = 'SPOR • sammenhengende formstudie'
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    remesh = skin.modifiers.new('Sammenhengende overflate', 'REMESH')
    remesh.mode = 'VOXEL'
    remesh.voxel_size = 0.025
    remesh.use_smooth_shade = True
    bpy.ops.object.modifier_apply(modifier=remesh.name)
    smooth = skin.modifiers.new('Myke overganger', 'SMOOTH')
    smooth.factor = 0.8
    smooth.iterations = 10
    bpy.ops.object.modifier_apply(modifier=smooth.name)
    subdivision = skin.modifiers.new('Myk visning', 'SUBSURF')
    subdivision.levels = subdivision.render_levels = 1
    for poly in skin.data.polygons:
        poly.use_smooth = True
    new_eyes, new_smile = [], None
    for obj in face:
        attach(obj, skin)
        if obj.type == 'CURVE':
            new_smile = obj
        else:
            new_eyes.append(obj)
    return skin, new_eyes, new_smile


def fit_face_to_surface(skin, eyes, smile):
    """Keep the drawn face shapes, but conform their depth to the final skin."""
    bpy.context.view_layer.update()
    surface = skin.evaluated_get(bpy.context.evaluated_depsgraph_get())
    bpy.ops.object.select_all(action='DESELECT')
    smile.select_set(True)
    bpy.context.view_layer.objects.active = smile
    bpy.ops.object.convert(target='MESH')
    smile = bpy.context.object
    for obj in eyes + [smile]:
        transform = obj.matrix_world.copy()
        inverse = transform.inverted()
        for vertex in obj.data.vertices:
            position = transform @ vertex.co
            hit, location, _, _ = surface.ray_cast(Vector((position.x, -5, position.z)), Vector((0, 1, 0)))
            if not hit:
                raise RuntimeError(f'Face outside skin: {obj.name}')
            if obj in eyes:
                depth = vertex.co.y  # Source eyes are unit spheres before scale.
                position.y = location.y + 0.006 * depth - 0.001
            else:
                depth = (position.y - face_y(position.x, position.z) + 0.018) / 0.0165
                position.y = location.y + 0.004 * max(-1, min(1, depth)) - 0.002
            vertex.co = inverse @ position
        obj.data.update()
    return smile


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--output-dir', type=Path, required=True)
    parser.add_argument('--preview-dir', type=Path, required=True)
    parser.add_argument('--animate', action='store_true', help='Legacy flag; v5 requires a new deformation rig before animation.')
    args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:])
    args.output_dir.mkdir(parents=True, exist_ok=True)
    args.preview_dir.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    coral = material('Spor • matt korall', (0.90, 0.23, 0.13), 0.95)
    shader = coral.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Specular IOR Level'].default_value = 0.10
    noise = coral.node_tree.nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value = 100
    noise.inputs['Detail'].default_value = 2
    bump = coral.node_tree.nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = 0.22
    bump.inputs['Distance'].default_value = 0.018
    coral.node_tree.links.new(noise.outputs['Fac'], bump.inputs['Height'])
    coral.node_tree.links.new(bump.outputs['Normal'], shader.inputs['Normal'])
    ink = material('Ansikt • dyp petrol', (0.013, 0.052, 0.043), 0.65)
    cream = material('Studio • varm krem', (0.68, 0.60, 0.47))
    root = pivot('SPOR • flytt hele figuren', (0, 0, 0))
    torso = pivot('Kropp • pust og vugging', (0, 0, 0.65), root)

    def body_shape(theta, phi):
        z = 1.73 + 1.10 * math.cos(theta)
        radius = body_radius(z)
        return (body_center_x(z) + radius * math.cos(phi), 0.71 * radius * math.sin(phi), z)

    body = rounded_mesh('Kropp • myk pæreform', body_shape, coral)
    attach(body, torso)
    feet, arms, eyes = [], [], []
    for side, sign in [('Venstre', -1), ('Høyre', 1)]:
        foot_pivot = pivot(f'{side} fot • løft og vipp', (sign * 0.69, 0, 0.30), root)

        def foot_shape(theta, phi, sign=sign):
            radius = max(0, math.sin(theta)) ** 0.58
            # Define one coherent sole outline, then round its top/bottom.
            # The small offset notch stays at the inner toe edge: no central
            # groove across the upper surface that could read as separate toes.
            notch_angle = -math.pi / 2 - sign * 0.52
            delta = math.atan2(math.sin(phi - notch_angle), math.cos(phi - notch_angle))
            notch = 0.065 * math.exp(-(delta / 0.19) ** 2)
            x = 0.64 * math.cos(phi)
            # Shorten only the toe; preserve the heel and the foot width.
            y = (0.72 if math.sin(phi) < 0 else 0.91) * math.sin(phi) + notch
            return (sign * 0.69 + radius * x, -0.20 + radius * y, 0.30 + 0.29 * math.cos(theta))

        foot = rounded_mesh(f'{side} fot • avrundet med innsøkk', foot_shape, coral)
        attach(foot, foot_pivot)
        # A short recessed attachment joins the broad sole to the belly.
        # Keep it behind the toe so the body cannot appear to float above it.
        ankle = ellipsoid(f'{side} fotrot • skjult feste', (sign * 0.52, 0.03, 0.61), (0.38, 0.40, 0.20), coral)
        attach(ankle, foot_pivot)
        feet.append(foot_pivot)
        arm_pivot = pivot(f'{side} arm • vink her', (sign * 1.04, 0, 1.95), torso)
        arm = ellipsoid(f'{side} arm • kort og myk', (sign * 1.20, -0.04, 1.65), (0.22, 0.21, 0.43), coral)
        arm.rotation_euler[1] = -sign * 0.36
        attach(arm, arm_pivot)
        arms.append(arm_pivot)
        z = 2.20 + sign * 0.035
        x = sign * 0.24 + body_center_x(z)
        eye = ellipsoid(f'{side} øye • blunk', (x, face_y(x, z), z), (0.049, 0.032, 0.080), ink)
        eye.rotation_euler[1] = -0.17
        attach(eye, torso)
        eyes.append(eye)

    curve = bpy.data.curves.new('Smil • buet strek', 'CURVE')
    curve.dimensions = '3D'
    curve.bevel_depth = 0.0165
    curve.bevel_resolution = 4
    curve.use_fill_caps = True
    spline = curve.splines.new('POLY')
    spline.points.add(24)
    for i, point in enumerate(spline.points):
        t = i / 24
        z = 2.025 - 0.035 * math.sin(math.pi * t) + 0.06 * t
        x = -0.09 + 0.24 * t + body_center_x(z)
        point.co = (x, face_y(x, z) - 0.018, z, 1)
    smile = bpy.data.objects.new('Smil', curve)
    bpy.context.collection.objects.link(smile)
    curve.materials.append(ink)
    attach(smile, torso)

    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 1, 144
    scene.render.fps = 24
    # A simple object-control rig, deliberately editable without skin weights.
    # Two short steps settle into a wave. This is a motion study, not final gait.
    for frame in range(1, 145):
        step = min(1, (frame - 1) / 48)
        root.location.x = -0.65 * (1 - step)
        root.keyframe_insert('location', frame=frame)
        phase = math.tau * (frame - 1) / 24
        walking = frame <= 48
        torso.location.z = 0.65 + (0.035 * abs(math.sin(phase)) if walking else 0.009 * math.sin(frame / 12))
        torso.rotation_euler[1] = 0.035 * math.sin(phase) if walking else 0.015 * math.sin(frame / 18)
        torso.keyframe_insert('location', frame=frame)
        torso.keyframe_insert('rotation_euler', frame=frame)
        for i, foot in enumerate(feet):
            lift = max(0, math.sin(phase + i * math.pi)) if walking else 0
            foot.location.z = 0.30 + 0.14 * lift
            foot.rotation_euler[0] = -0.18 * lift
            foot.keyframe_insert('location', frame=frame)
            foot.keyframe_insert('rotation_euler', frame=frame)
        for i, arm in enumerate(arms):
            angle = (-1 if i == 0 else 1) * 0.06 * math.sin(phase) if walking else 0
            if i == 1 and 58 <= frame <= 126:
                envelope = min(1, (frame - 58) / 12, (126 - frame) / 12)
                angle = -envelope * (1.95 + 0.20 * math.sin((frame - 70) / 4))
            arm.rotation_euler[1] = angle
            arm.keyframe_insert('rotation_euler', frame=frame)
        for eye in eyes:
            blink = min(abs(frame - 54), abs(frame - 118))
            eye.scale.z = 0.080 * (0.10 if blink == 0 else 0.55 if blink == 1 else 1)
            eye.keyframe_insert('scale', frame=frame)

    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
    floor = bpy.context.object
    floor.name = 'Studio • gulv (ikke del av figuren)'
    floor.data.materials.append(cream)
    world = bpy.data.worlds.new('Varmt studiolys')
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs[0].default_value = (0.87, 0.82, 0.73, 1)
    world.node_tree.nodes['Background'].inputs[1].default_value = 0.65
    scene.world = world
    for name, location, power, size in [
        ('Hovedlys', (-3.5, -4.5, 7), 550, 5),
        ('Fylllys', (4, -2, 5), 250, 4),
        ('Kantlys', (1, 4, 6), 400, 3),
    ]:
        bpy.ops.object.light_add(type='AREA', location=location)
        lamp = bpy.context.object
        lamp.name = name
        lamp.data.energy, lamp.data.shape, lamp.data.size = power, 'DISK', size
        aim(lamp, (0, 0, 1.4))
    bpy.ops.object.camera_add(location=(2.8, -10, 3.8))
    camera = bpy.context.object
    camera.name = 'Kamera • portrett'
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = 4.25
    aim(camera, (-0.08, -0.05, 1.43))
    scene.camera = camera
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 800
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.look = 'None'
    scene.view_settings.exposure = 0
    scene.frame_set(49)
    body, eyes, smile = fuse_character(root, eyes, smile, coral)
    smile = fit_face_to_surface(body, eyes, smile)
    scene.frame_start = scene.frame_end = 1
    scene.frame_set(1)
    scene.render.filepath = str(args.preview_dir / 'spor-3d-v5.png')
    scene['Om prototypen'] = 'Spor v5: ansikt tilpasset hudoverflaten, kortere tåparti. Statisk formstudie. Originaldelene og tidlig objektrigg er bevart i skjult KILDE-samling; ny deformrigg kreves før animasjon.'
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                area.spaces.active.region_3d.view_perspective = 'CAMERA'
                area.spaces.active.shading.color_type = 'MATERIAL'
                area.spaces.active.overlay.show_overlays = False
                area.spaces.active.shading.type = 'MATERIAL'
    bpy.ops.object.select_all(action='DESELECT')
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    scene.render.film_transparent = False
    bpy.ops.wm.save_as_mainfile(filepath=str(args.output_dir / 'spor-mascot-v5.blend'), compress=True)
    bpy.ops.render.render(write_still=True)
    # Render the actual model as a flat silhouette, without its face or studio.
    # These review-only changes are not saved into the editable model.
    silhouette = bpy.data.materials.new('Silhuett • kun til formvurdering')
    silhouette.use_nodes = True
    nodes = silhouette.node_tree.nodes
    nodes.clear()
    emission = nodes.new('ShaderNodeEmission')
    emission.inputs['Color'].default_value = (0.012, 0.043, 0.036, 1)
    output = nodes.new('ShaderNodeOutputMaterial')
    silhouette.node_tree.links.new(emission.outputs[0], output.inputs['Surface'])
    for obj in [body] + [o for o in scene.objects if o.type == 'MESH' and o.parent]:
        obj.data.materials[0] = silhouette
    for eye in eyes:
        eye.hide_render = True
    smile.hide_render = True
    floor.hide_render = True
    scene.render.film_transparent = False
    world.node_tree.nodes['Background'].inputs[0].default_value = (0.98, 0.96, 0.91, 1)
    world.node_tree.nodes['Background'].inputs[1].default_value = 1
    scene.render.filepath = str(args.preview_dir / 'spor-silhouette-v5.png')
    bpy.ops.render.render(write_still=True)
    # Restore the saved model before optional animation rendering.
    bpy.ops.wm.open_mainfile(filepath=str(args.output_dir.resolve() / 'spor-mascot-v5.blend'))
    scene = bpy.context.scene
    if args.animate:
        print('V5 er en statisk formstudie; animasjon krever ny deformrigg.')
    print('SPOR_BUILD_OK', args.output_dir)


if __name__ == '__main__':
    main()
