# `blaise-three` Roadmap

Evolution plan for the co-official **Three.js** package in the **BlaiseVue Ecosystem** (`packages/blaise-three/`).

| Version | Status | Focus |
| :--- | :--- | :--- |
| **`v1.0.0`** | ✅ Delivered (Local) | Core typed Object Pascal engine, zero-`asm` components, npm `three` + `three/addons/*` importmap, real-browser WebGL verification |
| **`v1.1.0`** | ✅ Delivered (Local) | Animation (`AnimationMixer`), PBR textures + HDRI lighting, `TransformControls` gizmo, direct PNG download helper |
| **`v1.2.0`** | ✅ Delivered (Local) | `InstancedMesh` batching, 3D HTML labels (`CSS2DRenderer`), `OrthographicCamera`, post-processing (`EffectComposer`) |
| **`v1.3.0`** | ✅ Delivered (Local) | Declarative scene bridge for `<script lang="delsafe">` components + pure DelSafe/WASM 3D math & physics module |

---

## `v1.0.0` — Production Baseline (✅ Delivered)

- Strongly-typed Object Pascal wrapper (`BlaiseThree.pas`): `TThreeVec3`, `TThreeMaterialKind` / `TThreeMaterialOptions`, `TThreeShadowQuality`, `TThreeCameraPreset`, `TThreePickResult`, `TThreeStats`.
- WebGL2 renderer setup (`ACESFilmicToneMapping`, `SRGBColorSpace`, `ResizeObserver`, graceful fallback when WebGL is unavailable).
- Lighting & environment: Ambient, Hemisphere, Directional, Point, and Spot lights; PCF soft shadows; shadow-receiving floor; fog.
- Primitives & scene graph: Box, Sphere, Cylinder, Cone, Torus, Plane, Line, Group; Grid & Axes helpers with reactive toggles; `AddChild`, `RemoveFromScene`, `ClearUserObjects`, `FindByName`, transforms (`SetPosition`, `SetRotation`, `SetRotationDeg`, `SetScale`, `SetColor`, `SetVisible`, `SetCastReceiveShadow`).
- Camera & controls: Presets (`Front`, `Back`, `Left`, `Right`, `Top`, `Isometric`), `SetCameraTarget` (preserved across async `OrbitControls`), `FitToObject`, dynamic `three/addons/controls/OrbitControls.js`.
- Asset loaders: `LoadTexture`, `LoadGLTF` (`.glb`/`.gltf`), `LoadOBJ`, `LoadSTL`, `LoadModelAuto`.
- Interactivity & lifecycle: click-vs-drag raycasting (`<= 5px` threshold), `CaptureScreenshot` (`toDataURL`), `GetStats` (FPS/triangles/draw calls/memory), and recursive GPU disposal in `beforeUnmount:` / `unmounted:`.
- Zero-`asm` components: `<bv-three-canvas>`, `<bv-three-model-viewer>`, `blaise-three.css` HUD, and `examples/SceneShowcase.bv`.

---

## `v1.1.0` — Animation, PBR & Authoring Controls (✅ Delivered)

- **`AnimationMixer` Playback:** Play, pause, seek, cross-fade, speed control, and clip listing for animated `.glb`/`.gltf` models (plus UI controls on `<bv-three-model-viewer>`).
- **Full PBR Maps & HDRI Environments:** Helpers for `normalMap`, `roughnessMap`, `metalnessMap`, `aoMap`, `emissiveMap`, and HDRI environment lighting via `RGBELoader` + `PMREMGenerator`.
- **Interactive `TransformControls`:** Attach/detach gizmo for translate, rotate, and scale (auto-disabling `OrbitControls` while dragging) with `@transformChange` events.
- **Direct Screenshot Download:** `DownloadScreenshot(const FileName: string; const MimeType: string = 'image/png')` alongside `CaptureScreenshot`.

---

## `v1.2.0` — Scale, Labels & Post-Processing (✅ Delivered)

- **`InstancedMesh` Batching:** Render thousands of repeated meshes in a single draw call with per-instance matrix and color updates (`CreateInstancedBoxes`, `CreateInstancedSpheres`, `SetInstanceTransform`, `SetInstanceColor`, `FinalizeInstances`).
- **3D HTML Labels (`CSS2DRenderer`):** Project crisp HTML annotations and callouts anchored to 3D world coordinates (`EnableLabels`, `AddLabel`, `UpdateLabelText`, `RemoveLabel`, `ClearLabels`, `DisableLabels`) using `textContent` (zero `innerHTML`).
- **`OrthographicCamera` Mode:** Switch cleanly between perspective and orthographic projections (`SetCameraKind`, `GetCameraKind`) for CAD, engineering, and isometric dashboards.
- **Post-Processing (`EffectComposer`):** Optional `UnrealBloomPass` glow + `OutputPass` color/tone mapping (`EnableBloom`, `SetBloomParams`, `DisableBloom`).

---

## `v1.3.0` — DelSafe + WebAssembly 3D Integration (✅ Delivered)

- **Declarative Scene Bridge (`:sceneObjects` & `:cameraState`):** Reactive props and smart diff reconciliation (`SyncDeclarativeScene`, `ClearDeclarativeScene`, `ApplyDeclarativeCamera`) on `<bv-three-canvas>` accepting JSON strings or JS arrays/objects so `<script lang="delsafe">` components drive entire 3D scenes declaratively without importing Pas2JS units.
- **Pure DelSafe 3D Math & Physics (`delsafe/blaise_three_math.dels`):** Zero-libc freestanding math, wave, spring, particle, and collision helpers compilable to **WebAssembly (`delsafec emit wasm`)**, Pas2JS, C99, and FPC — kept opt-in under `delsafe/` so pure Object Pascal projects stay `delsafec`-free.
- **WASM Loader & Grid Helper:** `ThreeLoadWasmMath` and `UpdateInstancedGrid` plus runnable examples (`examples/DelSafeSceneShowcase.bv` and `examples/DelSafeWasmWave.bv`).
