# PROJECT ZERO character assets

The Android build workflow downloads two static GLB character models into this folder before Godot imports the project:

- `special_forces.glb` — Special Forces Soldier, 19,148 triangles.
- `soldier_camouflage.glb` — Soldier in Camouflage Uniform, 19,654 triangles.

Both models are published by Mint under CC0 1.0 Universal, including their embedded textures. They may be used, modified and redistributed commercially without attribution.

Sources:
- https://mint.gg/free-3d-models/special-forces-soldier
- https://mint.gg/free-3d-models/soldier-in-camouflage-uniform

The models are static meshes (no skeleton or animation clips). PROJECT ZERO keeps a procedural fallback for local editor runs when the downloaded GLB files are absent.
