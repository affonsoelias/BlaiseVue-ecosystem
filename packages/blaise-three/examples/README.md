# `blaise-three` Examples

- [`SceneShowcase.bv`](SceneShowcase.bv) — Complete zero-`asm` Pascal view demonstrating primitives, custom materials, transforms, shadows, grid/axes helpers, instanced cube ring, 3D HTML labels, bloom, gizmo controls, interactive picking, camera presets, and PNG screenshots.
- [`DelSafeSceneShowcase.bv`](DelSafeSceneShowcase.bv) — Pure `<script lang="delsafe" uses="blaise_three_math">` component driving `<bv-three-canvas>` declaratively through `:sceneObjects` and `:cameraState` (zero `asm`, zero Pascal `BlaiseThree` import).
- [`DelSafeWasmWave.bv`](DelSafeWasmWave.bv) — Pure `<script lang="delsafe" target="wasm">` component compiling wave/collision helpers directly to `/wasm/DelSafeWasmWave.wasm`.

## Model Viewer Snippet

```html
<template>
  <section>
    <h2>3D Asset Viewer</h2>
    <bv-three-model-viewer src="/models/sample.glb" height="440px" :showHud="true"></bv-three-model-viewer>
  </section>
</template>
```
