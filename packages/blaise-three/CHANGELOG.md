# Changelog

## [1.3.0] - 2027-01-01
- Added Declarative Scene Bridge on `TThreeSceneContext` (`SyncDeclarativeScene`, `ClearDeclarativeScene`, `ApplyDeclarativeCamera`) with smart diff reconciliation for primitives, `InstancedMesh` batches, material props, and XSS-safe 3D HTML labels — exposed via reactive `<bv-three-canvas>` props `:sceneObjects` and `:cameraState`.
- Added `UpdateInstancedGrid` callback helper and `ThreeLoadWasmMath` utility for loading freestanding `.wasm` math modules directly into `window.__BV_CORE__.wasm.modules`.
- Added pure freestanding DelSafe 3D math & physics module at `delsafe/blaise_three_math.dels` (kept outside `src/` so pure Object Pascal projects have zero `delsafec` requirement): `AbsF64`, `MinF64`, `MaxF64`, `ClampF64`, `LerpF64`, `SqrtF64`, `SinF64`, `CosF64` (13th-order Taylor), `Vec3*`, `OrbitPosX`/`OrbitPosZ`, `WaveHeight`, `SpringStep*`, `ParticleStepY`, `SphereOverlap`, and `AabbOverlap`.
- Added `examples/DelSafeSceneShowcase.bv` (`<script lang="delsafe" uses="blaise_three_math">`) and `examples/DelSafeWasmWave.bv` (`<script lang="delsafe" target="wasm">`).

## [1.2.0] - 2027-01-01
- Added `InstancedMesh` batching helpers (`CreateInstancedBoxes`, `CreateInstancedSpheres`, `SetInstanceTransform`, `SetInstanceColor`, `FinalizeInstances`) for single-draw-call rendering of repeated geometry with per-instance transforms and colors.
- Added 3D HTML labels via `CSS2DRenderer` (`EnableLabels`, `AddLabel`, `UpdateLabelText`, `RemoveLabel`, `ClearLabels`, `DisableLabels`) using XSS-safe `textContent` updates and `.bv-three-label` glass pill styling.
- Added `OrthographicCamera` projection toggle (`TThreeCameraKind`, `SetCameraKind`, `GetCameraKind`) preserving position, target, `OrbitControls`, `TransformControls`, and `RenderPass` camera bindings, plus orthographic-aware `Resize` and `FitToObject`.
- Added post-processing bloom via `EffectComposer` + `UnrealBloomPass` + `OutputPass` (`TThreeBloomOptions`, `DefaultBloomOptions`, `EnableBloom`, `SetBloomParams`, `DisableBloom`).
- Added `<bv-three-canvas>` props (`orthographic`, `bloom`, `bloomStrength`, `bloomThreshold`, `enableLabels`) and HUD `Persp`/`Ortho` and `Bloom` toggle buttons.
- Updated `examples/SceneShowcase.bv` with a 16-cube instanced ring, 3D HTML labels, and bloom post-processing.

## [1.1.0] - 2027-01-01
- Added `THREE.AnimationMixer` playback (`AttachAnimations`, `CreateSpinClip`, `GetAnimationCount`, `GetAnimationName`, `GetAnimationNames`, `PlayAnimation`, `PlayAnimationByName`, `PauseAnimation`, `StopAnimation`, `SetAnimationSpeed`, `SeekAnimation`) with automatic GLTF clip registration and Play/Pause UI in `<bv-three-model-viewer>`.
- Added PBR texture maps (`TThreePbrTextureMaps`, `DefaultPbrTextureMaps`, `ApplyPbrMaps`) and HDRI environment lighting (`LoadHDRI` supporting Three.js r180+ `HDRLoader` with `RGBELoader` fallback, `ClearEnvironment`).
- Added interactive `TransformControls` gizmo (`EnableTransformControls`, `AttachTransform`, `DetachTransform`, `SetTransformMode`, `SetTransformSpace`, `DisableTransformControls`) using r169+ `.getHelper()` compatibility and automatic OrbitControls lock during drag.
- Added `DownloadScreenshot(FileName, MimeType)` direct PNG download helper and `Move`/`Rotate`/`Scale`/`Detach` HUD controls on `<bv-three-canvas>`.

## [1.0.0] - 2027-01-01
- Initial co-official production release of `blaise-three`:
  - `BlaiseThree.pas`: typed records/enums (`TThreeVec3`, `TThreeMaterialOptions`, `TThreeShadowQuality`, `TThreeCameraPreset`, `TThreePickResult`, `TThreeStats`), WebGL2 tone-mapping/sRGB setup, 5 light types, fog, shadows, 8 geometry/group builders, scene-graph & transform helpers, camera presets & `FitToObject`, async `OrbitControls`, `Texture`/`GLTF`/`OBJ`/`STL` loaders, click-vs-drag raycasting picking, `CaptureScreenshot`, `GetStats`, and recursive GPU disposal.
  - `BVThreeCanvas.bv`: zero-`asm` interactive canvas component with optional glass HUD, reactive `watch:` props (`background`, `autoRotate`, `showGrid`, `showAxes`), FPS/triangle counter, picking, and screenshot events.
  - `BVThreeModelViewer.bv`: zero-`asm` `.glb`/`.gltf`/`.obj`/`.stl` model viewer with auto-fit, loading/error overlays, and clean reload disposal.
  - `blaise-three.css`: responsive glass HUD styling auto-bundled by `bv build`.
  - `examples/SceneShowcase.bv`: full interactive Pascal scene showcase.
