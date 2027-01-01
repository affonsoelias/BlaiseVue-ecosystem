# `blaise-three` — Production Three.js 3D Engine for BlaiseVue

Co-official Object Pascal 3D engine wrapper (`BlaiseThree.pas`), reactive components (`<bv-three-canvas>`, `<bv-three-model-viewer>`), and HUD stylesheet (`blaise-three.css`) powered by the official **`three`** package from **npm**.

No heavyweight `three.min.js` bundle is committed to Git: `blaise-three` declares `"peerDependencies": { "three": ">=0.160.0" }`, and BlaiseVue's `bv lib install` + `bv npm` engine automatically installs `three`, emits `<script type="importmap">` entries for `"three"` and `"three/addons/"`, and audits `lib/blaise-three/` via `bv.lock`.

## Features

- **Typed Object Pascal API** (`BlaiseThree.pas`): `TThreeVec3`, `TThreeMaterialOptions`, `TThreeShadowQuality`, `TThreeCameraPreset`, `TThreePickResult`, `TThreeStats`.
- **Lighting & Shadows**: Ambient, Hemisphere, Directional, Point, and Spot lights, PCF soft shadows (`tsqOff`/`tsqLow`/`tsqMedium`/`tsqHigh`), shadow-receiving floor, and fog.
- **Primitives & Scene Graph**: Box, Sphere, Cylinder, Cone, Torus, Plane, Line, Group, `AddChild`/`RemoveFromScene`/`ClearUserObjects`/`FindByName`, transforms (`SetPosition`, `SetRotation`, `SetRotationDeg`, `SetScale`, `SetColor`, `SetVisible`).
- **Camera & OrbitControls**: Presets (`tcpFront`, `tcpBack`, `tcpLeft`, `tcpRight`, `tcpTop`, `tcpIsometric`), `FitToObject`, pending-target-safe async `OrbitControls`.
- **3D Model Loaders** (via `three/addons/`): `LoadTexture`, `LoadGLTF` (`.glb`/`.gltf`), `LoadOBJ`, `LoadSTL`, and `LoadModelAuto`.
- **Interactive Raycasting**: Click-vs-drag picking (`<= 5px` threshold so orbiting never triggers accidental clicks) and hover callbacks.
- **Animation (`v1.1.0`):** `AnimationMixer` playback for `.glb`/`.gltf` and programmatic clips (`CreateSpinClip`, `PlayAnimation`, `PauseAnimation`, `SetAnimationSpeed`, `SeekAnimation`).
- **PBR & HDRI (`v1.1.0`):** `ApplyPbrMaps` (`map`, `normalMap`, `roughnessMap`, `metalnessMap`, `aoMap`, `emissiveMap`) and `LoadHDRI` (`HDRLoader` r180+ with `RGBELoader` fallback).
- **Authoring Gizmo (`v1.1.0`):** Interactive `TransformControls` (`Move`/`Rotate`/`Scale`/`Detach`) with automatic `OrbitControls` lock while dragging.
- **Scale, Labels, Ortho & Bloom (`v1.2.0`):** `InstancedMesh` batching (`CreateInstancedBoxes`, `CreateInstancedSpheres`), `CSS2DRenderer` 3D HTML labels (`AddLabel`, `UpdateLabelText`, `RemoveLabel`), `OrthographicCamera` toggle (`SetCameraKind`), and `EffectComposer` + `UnrealBloomPass` + `OutputPass` post-processing (`EnableBloom`, `SetBloomParams`, `DisableBloom`).
- **Declarative DelSafe Bridge & WASM Math (`v1.3.0`):** Reactive `:sceneObjects` and `:cameraState` props on `<bv-three-canvas>` with smart diff reconciliation (`SyncDeclarativeScene`, `ClearDeclarativeScene`, `ApplyDeclarativeCamera`), `UpdateInstancedGrid`, `ThreeLoadWasmMath`, and opt-in pure freestanding `delsafe/blaise_three_math.dels` (compilable to `.wasm`, Pas2JS, C99, and FPC with zero libc imports).
- **Utilities & Cleanup**: `CaptureScreenshot`, `DownloadScreenshot`, `GetStats` (FPS, triangles, draw calls, geometries, textures), `ResizeObserver`, and full recursive GPU resource disposal in `beforeUnmount:` / `unmounted:`.
- **Zero-`asm` Components**:
  - `<bv-three-canvas>` with optional HUD (`Iso`, `Front`, `Top`, `Grid`, `Reset`, `PNG`, live FPS/triangle badge).
  - `<bv-three-model-viewer>` for `.glb`/`.gltf`/`.obj`/`.stl` files with auto-fit, loading status, and error overlay.

## Installation

```bash
bv lib install blaise-three
bv lib audit
```

## Quick Usage

```html
<template>
  <bv-three-canvas
    height="420px"
    background="#0f172a"
    :shadows="true"
    :showGrid="true"
    :showAxes="true"
    :showHud="true"
    :transformControls="true"
    :bloom="true"
    :enableLabels="true"
    @ready="onSceneReady"
    @pick="onPick"
    @screenshot="onScreenshot">
  </bv-three-canvas>
</template>
```

For loading `.glb` / `.gltf` / `.obj` / `.stl` models:

```html
<template>
  <bv-three-model-viewer src="/models/robot.glb" height="440px" :showHud="true"></bv-three-model-viewer>
</template>
```

See [doc/guide.md](doc/guide.md), [examples/SceneShowcase.bv](examples/SceneShowcase.bv), [examples/DelSafeSceneShowcase.bv](examples/DelSafeSceneShowcase.bv), [examples/DelSafeWasmWave.bv](examples/DelSafeWasmWave.bv), and [ROADMAP.md](ROADMAP.md) for the full Pascal API reference, DelSafe/WASM integration, and examples.
