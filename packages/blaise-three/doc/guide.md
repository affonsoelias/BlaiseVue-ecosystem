# `blaise-three` API & Component Guide

## Components

### `<bv-three-canvas>`

| Prop | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `width` | `string` | `'100%'` | Container CSS width |
| `height` | `string` | `'420px'` | Container CSS height |
| `background` | `string` | `'#0f172a'` | Reactive hex background color (`#rrggbb` or `#rgb`) |
| `shadows` | `boolean` | `true` | Enables soft shadows and shadow-receiving floor |
| `showGrid` | `boolean` | `false` | Reactive grid helper visibility |
| `showAxes` | `boolean` | `false` | Reactive XYZ axes helper visibility |
| `showHud` | `boolean` | `false` | Shows overlay toolbar (`Iso`, `Front`, `Top`, `Grid`, `Reset`, `PNG`, FPS/tris badge) |
| `autoRotate` | `boolean` | `true` | Reactive rotation of the starter demo cube |
| `orbitControls` | `boolean` | `true` | Dynamically loads `three/addons/controls/OrbitControls.js` |
| `transformControls` | `boolean` | `false` | Enables `TransformControls` gizmo (`Move`/`Rotate`/`Scale`/`Detach`) attached on click |
| `orthographic` | `boolean` | `false` | Switches projection to `OrthographicCamera` (toggled via HUD `Persp`/`Ortho`) |
| `bloom` | `boolean` | `false` | Enables `EffectComposer` + `UnrealBloomPass` + `OutputPass` post-processing |
| `bloomStrength` | `double` | `0.45` | UnrealBloom glow strength |
| `bloomThreshold` | `double` | `0.70` | UnrealBloom luminance threshold |
| `enableLabels` | `boolean` | `false` | Activates `CSS2DRenderer` overlay for 3D HTML labels |
| `sceneObjects` | `JSValue` | `null` | Declarative JSON string or array of scene object descriptors (diff-reconciled in-place) |
| `cameraState` | `JSValue` | `null` | Declarative JSON string or object (`orthographic`, `frustumSize`, `preset`, `distance`, `x`/`y`/`z`, `targetX`/`Y`/`Z`) |
| `hdriUrl` | `string` | `''` | Optional `.hdr` environment map (`HDRLoader` / `RGBELoader`) |
| `hdriBackground` | `boolean` | `false` | Also sets loaded HDRI as visible scene background |
| `downloadPng` | `boolean` | `true` | Triggers browser download when clicking `PNG` in HUD |
| `demoCube` | `boolean` | `true` | Adds a lit starter cube mesh (`name: 'demo-cube'`) |

Events: `@ready(ctx)`, `@pick(hit)`, `@transform(obj)`, `@screenshot(dataUrl)`.

### `<bv-three-model-viewer>`

| Prop | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `src` | `string` | `''` | URL to `.glb`, `.gltf`, `.obj`, or `.stl` model (reloads reactively) |
| `format` | `string` | `'auto'` | `'auto'`, `'glb'`, `'gltf'`, `'obj'`, or `'stl'` |
| `width` | `string` | `'100%'` | Container CSS width |
| `height` | `string` | `'440px'` | Container CSS height |
| `background` | `string` | `'#0f172a'` | Reactive hex background color |
| `stlColor` | `string` | `'#38bdf8'` | Default material color for STL meshes |
| `showGrid` | `boolean` | `true` | Shows floor grid helper |
| `showHud` | `boolean` | `true` | Shows `Iso`/`Front`/`Top`/`Fit`/`PNG` toolbar |
| `autoFit` | `boolean` | `true` | Automatically frames the loaded model using `FitToObject` |
| `hdriUrl` | `string` | `''` | Optional `.hdr` environment map (`HDRLoader` / `RGBELoader`) |
| `hdriBackground` | `boolean` | `false` | Also sets loaded HDRI as visible scene background |
| `autoPlayAnimation` | `boolean` | `true` | Auto-plays clip `0` when a `.glb`/`.gltf` model includes animations |
| `downloadPng` | `boolean` | `false` | Triggers browser download when clicking `PNG` in HUD |

Events: `@ready(ctx)`, `@loaded(modelRoot)`, `@error(message)`, `@screenshot(dataUrl)`.

## `BlaiseThree.pas` Quick Reference

- **Environment:** `EnableShadows(Quality)`, `SetBackground(Hex)`, `SetFog(Hex, Near, Far)`, `ClearFog`.
- **Lights:** `AddAmbientLight`, `AddHemisphereLight`, `AddDirectionalLight`, `AddPointLight`, `AddSpotLight`.
- **Materials & Primitives:** `DefaultMaterialOptions(Hex)`, `CreateMaterial(Opts)`, `CreateBox`, `CreateSphere`, `CreateCylinder`, `CreateCone`, `CreateTorus`, `CreatePlane`, `CreateLine`, `CreateGroup`, `CreateInstancedBoxes`, `CreateInstancedSpheres`, `SetInstanceTransform`, `SetInstanceColor`, `FinalizeInstances`.
- **Helpers:** `AddGridHelper`, `AddAxesHelper`, `AddShadowFloor`, `SetGridVisible`, `SetAxesVisible`.
- **Scene Graph & Transforms:** `AddToScene`, `AddChild`, `RemoveFromScene`, `ClearUserObjects`, `FindByName`, `SetPosition`, `SetRotation`, `SetRotationDeg`, `SetScale`, `SetVisible`, `SetColor`, `SetCastReceiveShadow`.
- **Camera & Controls:** `SetCameraPosition`, `SetCameraTarget`, `SetCameraPreset`, `SetCameraKind`, `GetCameraKind`, `FitToObject`, `EnableOrbitControls`.
- **Labels & Post-Processing:** `EnableLabels`, `AddLabel`, `UpdateLabelText`, `RemoveLabel`, `ClearLabels`, `DisableLabels`, `DefaultBloomOptions`, `EnableBloom`, `SetBloomParams`, `DisableBloom`.
- **Declarative Bridge & WASM (`v1.3.0`):** `SyncDeclarativeScene(Spec)`, `ClearDeclarativeScene`, `ApplyDeclarativeCamera(CamSpec)`, `UpdateInstancedGrid(InstMesh, Rows, Cols, Spacing, HeightFn)`, `ThreeLoadWasmMath(WasmUrl, ModName)`.

## Opt-in DelSafe / WASM 3D Math (`delsafe/blaise_three_math.dels`)

`blaise_three_math.dels` lives under `delsafe/` (not `src/`), so pure Object Pascal projects have zero `delsafec` requirement. To use it from `<script lang="delsafe" uses="blaise_three_math">`, add the search path to `blaisevue.json`:

```json
{
  "paths": {
    "delsafe": ["lib/blaise-three/delsafe"]
  }
}
```

Or compile it straight to a freestanding WebAssembly module:

```bash
delsafec emit wasm lib/blaise-three/delsafe/blaise_three_math.dels -o dist/wasm/blaise_three_math.wasm --manifest
```
- **Loaders:** `LoadTexture`, `LoadGLTF`, `LoadOBJ`, `LoadSTL`, `LoadModelAuto`.
- **Interaction & Diagnostics:** `EnablePicking(OnClick, OnHover)`, `DisablePicking`, `EnableTransformControls`, `AttachTransform`, `DetachTransform`, `SetTransformMode`, `SetTransformSpace`, `DisableTransformControls`, `AttachAnimations`, `CreateSpinClip`, `PlayAnimation`, `PlayAnimationByName`, `PauseAnimation`, `StopAnimation`, `SetAnimationSpeed`, `SeekAnimation`, `ApplyPbrMaps`, `LoadHDRI`, `ClearEnvironment`, `StartLoop(OnFrame)`, `StopLoop`, `RenderOnce`, `Resize`, `CaptureScreenshot`, `DownloadScreenshot`, `GetStats`, `Dispose`.
