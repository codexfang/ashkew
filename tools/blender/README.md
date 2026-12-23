# Models

Every model is built in code with Blender's Python module. No Blender window needed:

    pip install bpy                                  # needs Python 3.13
    python tools/blender/build_meshes.py             # props.py -> src/server/MeshData
    python tools/blender/contact_sheet.py sheet.png  # a picture of all of them

That also writes `art/ashkew_props.blend`, which you can open in Blender.

## Editing by hand in Blender

1. Open `art/ashkew_props.blend`, edit the objects, and save. Keep the object names. Each one
   is in studs, with the game's Y (up) stored as Blender's Z. Vertex colours are in "Col".
2. `python tools/blender/build_meshes.py --from-blend art/ashkew_props.blend`

Any object whose name is not in the file keeps its scripted version.

## Previewing a level

    lune run tools/sim/dump level.json 3
    python tools/blender/render_level.py level.json pool.png Pool

Views: `lot`, `sign`, `hall1` to `hall6`, `finale`, or a room id. Blender's materials only
approximate Roblox's, so treat these as composition and lighting previews.
