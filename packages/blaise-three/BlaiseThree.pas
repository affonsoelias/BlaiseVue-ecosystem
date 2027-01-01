unit BlaiseThree;

{
  BlaiseThree - Co-Official Three.js 3D Engine Wrapper for BlaiseVue (Pas2JS)
  ---------------------------------------------------------------------------
  Consumes the official `three` npm package via BlaiseVue's <importmap>
  (window.__BV_NPM__['three']) and dynamic `three/addons/*` ESM imports.

  Features:
  - Strongly-typed records/enums (Vec3, MaterialOptions, ShadowQuality, CameraPreset, PickResult, Stats)
  - Full WebGL2 setup (ACESFilmicToneMapping, sRGB output, shadows, fog, ResizeObserver)
  - Lights (Ambient, Hemisphere, Directional, Point, Spot)
  - Materials & Primitives (Box, Sphere, Cylinder, Cone, Torus, Plane, Line, Group, InstancedMesh)
  - Helpers (Grid, Axes, ShadowFloor) with reactive visibility toggles
  - Scene Graph & Transforms (Add/Remove/Clear/Find/Position/Rotation/Scale/Color/Shadow)
  - Camera Presets, Orthographic/Perspective toggle, FitToObject, and async OrbitControls
  - 3D HTML Labels via CSS2DRenderer (textContent-safe, zero innerHTML)
  - Post-Processing via EffectComposer + UnrealBloomPass + OutputPass
  - Asset Loaders (Texture, GLTF/GLB, OBJ, STL, LoadModelAuto)
  - Click-vs-drag Raycasting Picking (pointerdown/pointerup <= 5px threshold) & Hover
  - Screenshots (toDataURL), Live Renderer Stats (FPS/Triangles/DrawCalls), and Safe GPU Dispose
}

{$mode objfpc}{$H+}

interface

uses
  JS, Web, SysUtils, Math;

{$PUSH}{$HINTS OFF}

type
  TThreeVec3 = record
    X, Y, Z: Double;
  end;

  TThreeMaterialKind = (
    tmkStandard,
    tmkBasic,
    tmkPhong,
    tmkPhysical,
    tmkWireframe
  );

  TThreeMaterialOptions = record
    Color: Integer;
    Kind: TThreeMaterialKind;
    Roughness: Double;
    Metalness: Double;
    Opacity: Double;
    Transparent: Boolean;
    Wireframe: Boolean;
    DoubleSided: Boolean;
    Emissive: Integer;
    EmissiveIntensity: Double;
  end;

  TThreeShadowQuality = (
    tsqOff,
    tsqLow,
    tsqMedium,
    tsqHigh
  );

  TThreeCameraPreset = (
    tcpFront,
    tcpBack,
    tcpLeft,
    tcpRight,
    tcpTop,
    tcpIsometric
  );

  TThreeCameraKind = (
    tckPerspective,
    tckOrthographic
  );

  TThreeBloomOptions = record
    Strength: Double;
    Radius: Double;
    Threshold: Double;
  end;

  TThreeTransformMode = (
    ttmTranslate,
    ttmRotate,
    ttmScale
  );

  TThreeTransformSpace = (
    ttsWorld,
    ttsLocal
  );

  TThreePbrTextureMaps = record
    MapUrl: string;
    NormalMapUrl: string;
    RoughnessMapUrl: string;
    MetalnessMapUrl: string;
    AoMapUrl: string;
    EmissiveMapUrl: string;
    NormalScale: Double;
    RepeatX: Double;
    RepeatY: Double;
  end;

  TThreePickResult = record
    Hit: Boolean;
    Object3D: JSValue;
    Name: string;
    Distance: Double;
    Point: TThreeVec3;
  end;

  TThreeStats = record
    Fps: Double;
    Triangles: Integer;
    DrawCalls: Integer;
    Geometries: Integer;
    Textures: Integer;
  end;

  TThreeFrameCallback = reference to procedure(DeltaSec, ElapsedSec: Double);
  TThreePickCallback = reference to procedure(const Hit: TThreePickResult);
  TThreeTransformCallback = reference to procedure(Obj: JSValue; const Pos, RotDeg, Scale: TThreeVec3);
  TThreeModelLoadedCallback = reference to procedure(ModelRoot: JSValue);
  TThreeErrorCallback = reference to procedure(const ErrMsg: string);
  TThreeGridHeightCallback = reference to function(X, Z: Double): Double;

  { Manages a Three.js WebGLRenderer, Scene, PerspectiveCamera, OrbitControls,
    lights, helpers, loaders, raycasting, animation loop, stats, and GPU disposal. }
  TThreeSceneContext = class
  private
    FContainer: TJSHTMLElement;
    FRenderer: JSValue;
    FScene: JSValue;
    FCamera: JSValue;
    FControls: JSValue;
    FResizeObserver: JSValue;
    FGridHelper: JSValue;
    FAxesHelper: JSValue;
    FShadowFloor: JSValue;
    FDemoMesh: JSValue;
    FRafId: Integer;
    FLastTimeMs: Double;
    FStartTimeMs: Double;
    FFpsFrames: Integer;
    FFpsAccumSec: Double;
    FCurrentFps: Double;
    FRunning: Boolean;
    FIsReady: Boolean;
    FIsDisposed: Boolean;
    FAutoRotate: Boolean;
    FWidth: Integer;
    FHeight: Integer;
    FHasPendingTarget: Boolean;
    FPendingTargetX, FPendingTargetY, FPendingTargetZ: Double;
    FOnFrame: TThreeFrameCallback;
    FOnPickClick: TThreePickCallback;
    FOnPickHover: TThreePickCallback;
    FPointerDownX, FPointerDownY: Double;
    FPickingActive: Boolean;
    FPointerDownFn: JSValue;
    FPointerUpFn: JSValue;
    FPointerMoveFn: JSValue;
    FEnvMap: JSValue;
    FMixer: JSValue;
    FAnimClips: TJSArray;
    FCurrentAction: JSValue;
    FAnimPaused: Boolean;
    FAnimSpeed: Double;
    FTransformControls: JSValue;
    FTransformHelper: JSValue;
    FPendingTransformObj: JSValue;
    FTransformMode: TThreeTransformMode;
    FTransformSpace: TThreeTransformSpace;
    FOnTransformChange: TThreeTransformCallback;
    FCameraKind: TThreeCameraKind;
    FOrthoFrustumSize: Double;
    FLabelRenderer: JSValue;
    FCSS2DObjectCtor: JSValue;
    FLabelsEnabled: Boolean;
    FLabels: TJSArray;
    FPendingLabels: TJSArray;
    FComposer: JSValue;
    FRenderPass: JSValue;
    FBloomPass: JSValue;
    FOutputPass: JSValue;
    FBloomEnabled: Boolean;
    FBloomOpts: TThreeBloomOptions;
    FLastSceneTriangles: Integer;
    FLastSceneDrawCalls: Integer;
    FManagedObjects: TJSObject;
    procedure StepFrame(Timestamp: Double);
    procedure AttachResizeObserver;
    procedure DoRaycast(ClientX, ClientY: Double; Callback: TThreePickCallback);
    procedure FinalizeLoadedModel(Obj: JSValue; AutoCenterAndFit: Boolean;
      OnLoaded: TThreeModelLoadedCallback);
  public
    constructor Create(AContainer: TJSHTMLElement; AWidth, AHeight: Integer;
      BgHex: Integer = $0f172a; Antialias: Boolean = True);

    { Environment & Shadows }
    procedure EnableShadows(Quality: TThreeShadowQuality = tsqMedium);
    procedure SetBackground(ColorHex: Integer);
    procedure SetFog(ColorHex: Integer; NearDist, FarDist: Double);
    procedure ClearFog;
    procedure ApplyPbrMaps(Obj: JSValue; const Maps: TThreePbrTextureMaps;
      OnError: TThreeErrorCallback = nil);
    procedure LoadHDRI(const Url: string; ApplyAsBackground: Boolean = True;
      EnvIntensity: Double = 1.0; OnLoaded: TThreeModelLoadedCallback = nil;
      OnError: TThreeErrorCallback = nil);
    procedure ClearEnvironment;

    { Lighting }
    function AddAmbientLight(ColorHex: Integer; Intensity: Double = 0.6): JSValue;
    function AddHemisphereLight(SkyHex, GroundHex: Integer; Intensity: Double = 0.7): JSValue;
    function AddDirectionalLight(ColorHex: Integer; Intensity, X, Y, Z: Double;
      CastShadow: Boolean = False): JSValue;
    function AddPointLight(ColorHex: Integer; Intensity, X, Y, Z: Double;
      Distance: Double = 0; CastShadow: Boolean = False): JSValue;
    function AddSpotLight(ColorHex: Integer; Intensity, X, Y, Z: Double;
      AngleRad: Double = 0.52; CastShadow: Boolean = False): JSValue;

    { Materials & Primitives }
    function CreateMaterial(const Opts: TThreeMaterialOptions): JSValue;
    function CreateBox(W, H, D: Double; ColorHex: Integer; const ObjName: string = ''): JSValue; overload;
    function CreateBox(W, H, D: Double; const Opts: TThreeMaterialOptions; const ObjName: string = ''): JSValue; overload;
    function CreateSphere(Radius: Double; Segments: Integer; ColorHex: Integer; const ObjName: string = ''): JSValue; overload;
    function CreateSphere(Radius: Double; Segments: Integer; const Opts: TThreeMaterialOptions; const ObjName: string = ''): JSValue; overload;
    function CreateCylinder(RadiusTop, RadiusBottom, Height: Double; Segments: Integer;
      ColorHex: Integer; const ObjName: string = ''): JSValue;
    function CreateCone(Radius, Height: Double; Segments: Integer;
      ColorHex: Integer; const ObjName: string = ''): JSValue;
    function CreateTorus(Radius, Tube: Double; ColorHex: Integer; const ObjName: string = ''): JSValue;
    function CreatePlane(W, H: Double; ColorHex: Integer; const ObjName: string = ''): JSValue;
    function CreateLine(const Points: array of TThreeVec3; ColorHex: Integer;
      const ObjName: string = ''): JSValue;
    function CreateGroup(const ObjName: string = ''): JSValue;
    function CreateInstancedBoxes(Count: Integer; W, H, D: Double;
      ColorHex: Integer = $ffffff; const ObjName: string = ''): JSValue;
    function CreateInstancedSpheres(Count: Integer; Radius: Double; Segments: Integer;
      ColorHex: Integer = $ffffff; const ObjName: string = ''): JSValue;
    procedure SetInstanceTransform(InstMesh: JSValue; Index: Integer;
      const Pos, RotDeg, Scale: TThreeVec3);
    procedure SetInstanceColor(InstMesh: JSValue; Index, ColorHex: Integer);
    procedure FinalizeInstances(InstMesh: JSValue);
    procedure UpdateInstancedGrid(InstMesh: JSValue; Rows, Cols: Integer;
      Spacing: Double; HeightFn: TThreeGridHeightCallback);

    { Declarative Scene Bridge (for <script lang="delsafe"> & JSON-driven UIs) }
    procedure SyncDeclarativeScene(Spec: JSValue);
    procedure ClearDeclarativeScene;
    procedure ApplyDeclarativeCamera(CamSpec: JSValue);

    { Helpers }
    function AddGridHelper(Size: Double = 10; Divisions: Integer = 10;
      ColorCenter: Integer = $38bdf8; ColorGrid: Integer = $334155): JSValue;
    function AddAxesHelper(Size: Double = 2.5): JSValue;
    function AddShadowFloor(Size: Double = 20; ColorHex: Integer = $0f172a;
      Opacity: Double = 0.35): JSValue;
    procedure SetGridVisible(Visible: Boolean);
    procedure SetAxesVisible(Visible: Boolean);

    { Scene Graph & Transforms }
    procedure AddToScene(Obj: JSValue);
    procedure AddChild(Parent, Child: JSValue);
    procedure RemoveFromScene(Obj: JSValue; DisposeResources: Boolean = True);
    procedure ClearUserObjects;
    function FindByName(const ObjName: string): JSValue;
    procedure SetPosition(Obj: JSValue; X, Y, Z: Double);
    procedure SetRotation(Obj: JSValue; RX, RY, RZ: Double);
    procedure SetRotationDeg(Obj: JSValue; DX, DY, DZ: Double);
    procedure SetScale(Obj: JSValue; SX, SY, SZ: Double);
    procedure SetVisible(Obj: JSValue; Visible: Boolean);
    procedure SetColor(Obj: JSValue; ColorHex: Integer);
    procedure SetCastReceiveShadow(Obj: JSValue; CastShadow, ReceiveShadow: Boolean);
    procedure SetDemoCube(Enabled: Boolean);

    { Camera & OrbitControls }
    procedure SetCameraPosition(X, Y, Z: Double);
    procedure SetCameraTarget(X, Y, Z: Double);
    procedure SetCameraPreset(Preset: TThreeCameraPreset; Distance: Double = 6.0);
    procedure SetCameraKind(Kind: TThreeCameraKind; FrustumSize: Double = 8.0);
    function GetCameraKind: TThreeCameraKind;
    procedure FitToObject(Obj: JSValue; Padding: Double = 1.35);
    procedure EnableOrbitControls;

    { Asset Loaders (via three/addons/*) }
    function LoadTexture(const Url: string; OnLoaded: TThreeModelLoadedCallback = nil;
      OnError: TThreeErrorCallback = nil): JSValue;
    procedure LoadGLTF(const Url: string; AutoCenterAndFit: Boolean = True;
      OnLoaded: TThreeModelLoadedCallback = nil; OnError: TThreeErrorCallback = nil);
    procedure LoadOBJ(const Url: string; AutoCenterAndFit: Boolean = True;
      OnLoaded: TThreeModelLoadedCallback = nil; OnError: TThreeErrorCallback = nil);
    procedure LoadSTL(const Url: string; ColorHex: Integer = $38bdf8;
      AutoCenterAndFit: Boolean = True; OnLoaded: TThreeModelLoadedCallback = nil;
      OnError: TThreeErrorCallback = nil);
    procedure LoadModelAuto(const Url: string; const FormatHint: string = 'auto';
      StlColorHex: Integer = $38bdf8; AutoCenterAndFit: Boolean = True;
      OnLoaded: TThreeModelLoadedCallback = nil; OnError: TThreeErrorCallback = nil);

    { Raycasting Picking }
    procedure EnablePicking(OnClick: TThreePickCallback; OnHover: TThreePickCallback = nil);
    procedure DisablePicking;

    { Animation Playback (THREE.AnimationMixer) }
    procedure AttachAnimations(RootObj, ClipsArr: JSValue);
    function CreateSpinClip(const ObjName: string; DurationSec: Double = 3.0; Axis: Char = 'y'): JSValue;
    function GetAnimationCount: Integer;
    function GetAnimationName(Index: Integer): string;
    function GetAnimationNames: TJSArray;
    procedure PlayAnimation(Index: Integer; Loop: Boolean = True; FadeSec: Double = 0.25);
    procedure PlayAnimationByName(const ClipName: string; Loop: Boolean = True; FadeSec: Double = 0.25);
    procedure PauseAnimation(Paused: Boolean = True);
    procedure StopAnimation;
    procedure SetAnimationSpeed(Speed: Double);
    procedure SeekAnimation(TimeSec: Double);

    { Interactive TransformControls Gizmo }
    procedure EnableTransformControls(OnChanged: TThreeTransformCallback = nil);
    procedure AttachTransform(Obj: JSValue);
    procedure DetachTransform;
    procedure SetTransformMode(Mode: TThreeTransformMode);
    procedure SetTransformSpace(Space: TThreeTransformSpace);
    procedure DisableTransformControls;

    { 3D HTML Labels (CSS2DRenderer) }
    procedure EnableLabels;
    function AddLabel(const Text: string; X, Y, Z: Double;
      ParentObj: JSValue = nil; const ClassName: string = 'bv-three-label'): JSValue;
    procedure UpdateLabelText(LabelObj: JSValue; const NewText: string);
    procedure RemoveLabel(LabelObj: JSValue);
    procedure ClearLabels;
    procedure DisableLabels;

    { Post-Processing (EffectComposer + UnrealBloomPass + OutputPass) }
    procedure EnableBloom(Strength: Double = 0.45; Radius: Double = 0.35;
      Threshold: Double = 0.70);
    procedure SetBloomParams(Strength, Radius, Threshold: Double);
    procedure DisableBloom;

    { Loop, Resize, Screenshot, Stats & Cleanup }
    procedure StartLoop(OnFrame: TThreeFrameCallback = nil);
    procedure StopLoop;
    procedure RenderOnce;
    procedure Resize(AWidth, AHeight: Integer);
    function CaptureScreenshot(const MimeType: string = 'image/png'): string;
    function DownloadScreenshot(const FileName: string = 'scene.png';
      const MimeType: string = 'image/png'): Boolean;
    function GetStats: TThreeStats;
    procedure Dispose;

    property Container: TJSHTMLElement read FContainer;
    property Renderer: JSValue read FRenderer;
    property Scene: JSValue read FScene;
    property Camera: JSValue read FCamera;
    property Controls: JSValue read FControls;
    property Width: Integer read FWidth;
    property Height: Integer read FHeight;
    property IsReady: Boolean read FIsReady;
    property IsDisposed: Boolean read FIsDisposed;
    property AutoRotate: Boolean read FAutoRotate write FAutoRotate;
  end;

function Vec3(X, Y, Z: Double): TThreeVec3;
function DefaultMaterialOptions(ColorHex: Integer): TThreeMaterialOptions;
function DefaultPbrTextureMaps: TThreePbrTextureMaps;
function DefaultBloomOptions: TThreeBloomOptions;
function ThreeLib: TJSObject;
function ThreeIsReady: Boolean;
function ThreeVersion: string;
function ThreeLoadAddon(const AddonPath: string): TJSPromise;
function ThreeLoadWasmMath(const WasmUrl: string;
  const ModName: string = 'blaise_three_math'): TJSPromise;
function ThreeParseHexColor(const HexStr: string; DefaultVal: Integer = $0f172a): Integer;
procedure ThreeDisposeObject(Obj: JSValue);

implementation

function Vec3(X, Y, Z: Double): TThreeVec3;
begin
  Result.X := X;
  Result.Y := Y;
  Result.Z := Z;
end;

function DefaultMaterialOptions(ColorHex: Integer): TThreeMaterialOptions;
begin
  Result.Color := ColorHex;
  Result.Kind := tmkStandard;
  Result.Roughness := 0.35;
  Result.Metalness := 0.15;
  Result.Opacity := 1.0;
  Result.Transparent := False;
  Result.Wireframe := False;
  Result.DoubleSided := False;
  Result.Emissive := $000000;
  Result.EmissiveIntensity := 0.0;
end;

function DefaultPbrTextureMaps: TThreePbrTextureMaps;
begin
  Result.MapUrl := '';
  Result.NormalMapUrl := '';
  Result.RoughnessMapUrl := '';
  Result.MetalnessMapUrl := '';
  Result.AoMapUrl := '';
  Result.EmissiveMapUrl := '';
  Result.NormalScale := 1.0;
  Result.RepeatX := 1.0;
  Result.RepeatY := 1.0;
end;

function DefaultBloomOptions: TThreeBloomOptions;
begin
  Result.Strength := 0.45;
  Result.Radius := 0.35;
  Result.Threshold := 0.70;
end;

function ThreeLib: TJSObject;
var
  Res: JSValue;
begin
  Res := nil;
  asm
    if (typeof window !== 'undefined') {
      if (window.__BV_NPM__ && window.__BV_NPM__['three']) {
        Res = window.__BV_NPM__['three'];
      } else if (window.THREE) {
        Res = window.THREE;
      }
    }
  end;
  Result := TJSObject(Res);
end;

function ThreeIsReady: Boolean;
begin
  Result := Assigned(ThreeLib);
end;

function ThreeVersion: string;
var
  T: TJSObject;
  V: string;
begin
  V := '';
  T := ThreeLib;
  if Assigned(T) then
  begin
    asm
      if (T.REVISION !== undefined) V = String(T.REVISION);
    end;
  end;
  Result := V;
end;

function ThreeLoadAddon(const AddonPath: string): TJSPromise;
var
  Spec: string;
  P: JSValue;
begin
  Spec := 'three/addons/' + AddonPath;
  P := nil;
  asm
    P = import(Spec);
  end;
  Result := TJSPromise(P);
end;

function ThreeLoadWasmMath(const WasmUrl, ModName: string): TJSPromise;
var
  P: JSValue;
  Key: string;
begin
  Key := Trim(ModName);
  if Key = '' then Key := 'blaise_three_math';
  P := nil;
  asm
    if (typeof window !== 'undefined') {
      if (!window.__BV_CORE__) window.__BV_CORE__ = {};
      if (!window.__BV_CORE__.wasm) window.__BV_CORE__.wasm = { modules: {}, isSupported: typeof WebAssembly !== 'undefined' };
      if (!window.__BV_CORE__.wasm.modules) window.__BV_CORE__.wasm.modules = {};
    }
    P = fetch(WasmUrl)
      .then(function(res) {
        if (!res.ok) throw new Error('HTTP ' + res.status + ' loading ' + WasmUrl);
        return res.arrayBuffer();
      })
      .then(function(bytes) { return WebAssembly.instantiate(bytes); })
      .then(function(result) {
        const exportsObj = result.instance.exports;
        if (typeof window !== 'undefined' && window.__BV_CORE__ && window.__BV_CORE__.wasm) {
          window.__BV_CORE__.wasm.modules[Key] = exportsObj;
        }
        return exportsObj;
      });
  end;
  Result := TJSPromise(P);
end;

function ThreeParseHexColor(const HexStr: string; DefaultVal: Integer): Integer;
var
  S: string;
begin
  S := Trim(HexStr);
  if (S <> '') and (S[1] = '#') then
    Delete(S, 1, 1);
  if Length(S) = 3 then
    S := S[1] + S[1] + S[2] + S[2] + S[3] + S[3];
  if Length(S) = 6 then
    Result := StrToIntDef('$' + S, DefaultVal)
  else
    Result := DefaultVal;
end;

procedure ThreeDisposeObject(Obj: JSValue);
begin
  if Obj = nil then Exit;
  asm
    function disposeMat(m) {
      if (!m) return;
      ['map','normalMap','roughnessMap','metalnessMap','emissiveMap','aoMap','alphaMap','envMap'].forEach(function(k) {
        if (m[k] && typeof m[k].dispose === 'function') m[k].dispose();
      });
      if (typeof m.dispose === 'function') m.dispose();
    }
    if (typeof Obj.traverse === 'function') {
      Obj.traverse(function(node) {
        if (node.geometry && typeof node.geometry.dispose === 'function') node.geometry.dispose();
        if (node.material) {
          if (Array.isArray(node.material)) node.material.forEach(disposeMat);
          else disposeMat(node.material);
        }
      });
    } else {
      if (Obj.geometry && typeof Obj.geometry.dispose === 'function') Obj.geometry.dispose();
      if (Obj.material) {
        if (Array.isArray(Obj.material)) Obj.material.forEach(disposeMat);
        else disposeMat(Obj.material);
      }
    }
  end;
end;

constructor TThreeSceneContext.Create(AContainer: TJSHTMLElement; AWidth, AHeight: Integer;
  BgHex: Integer; Antialias: Boolean);
var
  T: TJSObject;
  W, H: Integer;
  Ok: Boolean;
begin
  inherited Create;
  FContainer := AContainer;
  FRenderer := nil;
  FScene := nil;
  FCamera := nil;
  FControls := nil;
  FResizeObserver := nil;
  FGridHelper := nil;
  FAxesHelper := nil;
  FShadowFloor := nil;
  FDemoMesh := nil;
  FRafId := 0;
  FLastTimeMs := 0;
  FStartTimeMs := 0;
  FFpsFrames := 0;
  FFpsAccumSec := 0;
  FCurrentFps := 0;
  FRunning := False;
  FIsReady := False;
  FIsDisposed := False;
  FAutoRotate := True;
  FHasPendingTarget := False;
  FPendingTargetX := 0;
  FPendingTargetY := 0;
  FPendingTargetZ := 0;
  FPickingActive := False;
  FPointerDownFn := nil;
  FPointerUpFn := nil;
  FPointerMoveFn := nil;
  FEnvMap := nil;
  FMixer := nil;
  FAnimClips := nil;
  FCurrentAction := nil;
  FAnimPaused := False;
  FAnimSpeed := 1.0;
  FTransformControls := nil;
  FTransformHelper := nil;
  FPendingTransformObj := nil;
  FTransformMode := ttmTranslate;
  FTransformSpace := ttsWorld;
  FOnTransformChange := nil;
  FCameraKind := tckPerspective;
  FOrthoFrustumSize := 8.0;
  FLabelRenderer := nil;
  FCSS2DObjectCtor := nil;
  FLabelsEnabled := False;
  FLabels := TJSArray.new;
  FPendingLabels := TJSArray.new;
  FComposer := nil;
  FRenderPass := nil;
  FBloomPass := nil;
  FOutputPass := nil;
  FBloomEnabled := False;
  FBloomOpts := DefaultBloomOptions;
  FLastSceneTriangles := 0;
  FLastSceneDrawCalls := 0;
  FManagedObjects := TJSObject.new;

  W := AWidth;
  H := AHeight;
  if W <= 0 then W := 640;
  if H <= 0 then H := 400;
  FWidth := W;
  FHeight := H;

  T := ThreeLib;
  if not Assigned(T) then
  begin
    asm
      console.warn('[blaise-three] Three.js is not loaded. Run "bv npm install three" and rebuild.');
    end;
    Exit;
  end;

  Ok := False;
  asm
    try {
      const scene = new T.Scene();
      scene.background = new T.Color(BgHex);
      const camera = new T.PerspectiveCamera(55, W / H, 0.1, 1000);
      camera.position.set(4, 3, 5);
      camera.lookAt(0, 0, 0);
      const renderer = new T.WebGLRenderer({
        antialias: Antialias,
        alpha: false,
        preserveDrawingBuffer: true
      });
      renderer.setPixelRatio(Math.min((window.devicePixelRatio || 1), 2));
      renderer.setSize(W, H);
      if (T.ACESFilmicToneMapping !== undefined) {
        renderer.toneMapping = T.ACESFilmicToneMapping;
        renderer.toneMappingExposure = 1.05;
      }
      if (T.SRGBColorSpace !== undefined) {
        renderer.outputColorSpace = T.SRGBColorSpace;
      }
      if (this.FContainer) {
        this.FContainer.innerHTML = '';
        this.FContainer.appendChild(renderer.domElement);
      }
      this.FScene = scene;
      this.FCamera = camera;
      this.FRenderer = renderer;
      Ok = true;
    } catch (err) {
      console.warn('[blaise-three] WebGL initialization failed:', err && err.message ? err.message : err);
    }
  end;

  FIsReady := Ok;
  if Ok then
    AttachResizeObserver;
end;

procedure TThreeSceneContext.AttachResizeObserver;
var
  Ctx: TThreeSceneContext;
  ResizeCb: procedure(W, H: Integer) of object;
begin
  Ctx := Self;
  ResizeCb := @Resize;
  asm
    if (typeof ResizeObserver === 'undefined' || !Ctx.FContainer) return;
    const ro = new ResizeObserver(function(entries) {
      if (Ctx.FIsDisposed || !entries || !entries.length) return;
      const rect = entries[0].contentRect;
      const nw = Math.floor(rect.width || 0);
      const nh = Math.floor(rect.height || 0);
      if (nw > 0 && nh > 0 && (nw !== Ctx.FWidth || nh !== Ctx.FHeight)) {
        ResizeCb(nw, nh);
      }
    });
    ro.observe(Ctx.FContainer);
    Ctx.FResizeObserver = ro;
  end;
end;

procedure TThreeSceneContext.EnableShadows(Quality: TThreeShadowQuality);
var
  T: TJSObject;
  MapSize: Integer;
begin
  T := ThreeLib;
  if (not Assigned(T)) or (FRenderer = nil) then Exit;
  if Quality = tsqOff then
  begin
    asm
      this.FRenderer.shadowMap.enabled = false;
    end;
    Exit;
  end;
  case Quality of
    tsqLow: MapSize := 512;
    tsqHigh: MapSize := 2048;
  else
    MapSize := 1024;
  end;
  asm
    this.FRenderer.shadowMap.enabled = true;
    if (T.PCFSoftShadowMap !== undefined) this.FRenderer.shadowMap.type = T.PCFSoftShadowMap;
    this.FScene.traverse(function(obj) {
      if (obj && obj.isLight && obj.shadow && obj.shadow.mapSize) {
        obj.shadow.mapSize.width = MapSize;
        obj.shadow.mapSize.height = MapSize;
      }
    });
  end;
end;

procedure TThreeSceneContext.SetBackground(ColorHex: Integer);
var
  T: TJSObject;
begin
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit;
  asm
    this.FScene.background = new T.Color(ColorHex);
  end;
end;

procedure TThreeSceneContext.SetFog(ColorHex: Integer; NearDist, FarDist: Double);
var
  T: TJSObject;
begin
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit;
  asm
    this.FScene.fog = new T.Fog(ColorHex, NearDist, FarDist);
  end;
end;

procedure TThreeSceneContext.ClearFog;
begin
  if FScene = nil then Exit;
  asm
    this.FScene.fog = null;
  end;
end;

procedure TThreeSceneContext.ApplyPbrMaps(Obj: JSValue; const Maps: TThreePbrTextureMaps;
  OnError: TThreeErrorCallback);
var
  T: TJSObject;
  RepX, RepY, NormS: Double;
begin
  T := ThreeLib;
  if (not Assigned(T)) or (Obj = nil) then Exit;
  RepX := Maps.RepeatX;
  RepY := Maps.RepeatY;
  NormS := Maps.NormalScale;
  if RepX <= 0 then RepX := 1.0;
  if RepY <= 0 then RepY := 1.0;
  if NormS = 0 then NormS := 1.0;
  asm
    const loader = new T.TextureLoader();
    const specs = [
      { key: 'map', url: Maps.MapUrl, srgb: true },
      { key: 'normalMap', url: Maps.NormalMapUrl, srgb: false },
      { key: 'roughnessMap', url: Maps.RoughnessMapUrl, srgb: false },
      { key: 'metalnessMap', url: Maps.MetalnessMapUrl, srgb: false },
      { key: 'aoMap', url: Maps.AoMapUrl, srgb: false },
      { key: 'emissiveMap', url: Maps.EmissiveMapUrl, srgb: true }
    ];
    function applyToMat(mat, key, tex) {
      if (!mat) return;
      mat[key] = tex;
      if (key === 'normalMap' && mat.normalScale && typeof mat.normalScale.set === 'function') {
        mat.normalScale.set(NormS, NormS);
      }
      mat.needsUpdate = true;
    }
    specs.forEach(function(sp) {
      if (!sp.url) return;
      loader.load(
        sp.url,
        function(tex) {
          if (sp.srgb && T.SRGBColorSpace !== undefined) tex.colorSpace = T.SRGBColorSpace;
          if (T.RepeatWrapping !== undefined) {
            tex.wrapS = T.RepeatWrapping;
            tex.wrapT = T.RepeatWrapping;
          }
          if (tex.repeat && typeof tex.repeat.set === 'function') tex.repeat.set(RepX, RepY);
          function visit(node) {
            if (!node || !node.isMesh || !node.material) return;
            if (Array.isArray(node.material)) {
              node.material.forEach(function(m) { applyToMat(m, sp.key, tex); });
            } else {
              applyToMat(node.material, sp.key, tex);
            }
          }
          if (typeof Obj.traverse === 'function') Obj.traverse(visit);
          else visit(Obj);
        },
        undefined,
        function(err) {
          if (OnError) OnError(err && err.message ? err.message : 'Failed to load PBR texture: ' + sp.url);
        }
      );
    });
  end;
end;

procedure TThreeSceneContext.LoadHDRI(const Url: string; ApplyAsBackground: Boolean;
  EnvIntensity: Double; OnLoaded: TThreeModelLoadedCallback;
  OnError: TThreeErrorCallback);
var
  T: TJSObject;
  Ctx: TThreeSceneContext;

  procedure RunWithLoaderModule(ModVal: JSValue);
  begin
    if Ctx.FIsDisposed then Exit;
    asm
      const LoaderCtor = ModVal ? (ModVal.HDRLoader || ModVal.RGBELoader) : null;
      if (!LoaderCtor || !Ctx.FRenderer || !Ctx.FScene) {
        if (OnError) OnError('HDRLoader/RGBELoader addon unavailable');
        return;
      }
      const pmrem = new T.PMREMGenerator(Ctx.FRenderer);
      if (typeof pmrem.compileEquirectangularShader === 'function') {
        pmrem.compileEquirectangularShader();
      }
      const loader = new LoaderCtor();
      loader.load(
        Url,
        function(rawTex) {
          if (Ctx.FIsDisposed) {
            if (rawTex && rawTex.dispose) rawTex.dispose();
            pmrem.dispose();
            return;
          }
          const envRT = pmrem.fromEquirectangular(rawTex);
          const envTex = envRT.texture;
          if (Ctx.FEnvMap && typeof Ctx.FEnvMap.dispose === 'function') {
            Ctx.FEnvMap.dispose();
          }
          Ctx.FEnvMap = envTex;
          Ctx.FScene.environment = envTex;
          if (Ctx.FScene.environmentIntensity !== undefined) {
            Ctx.FScene.environmentIntensity = EnvIntensity;
          }
          if (ApplyAsBackground) {
            Ctx.FScene.background = envTex;
          }
          if (rawTex && rawTex.dispose) rawTex.dispose();
          pmrem.dispose();
          if (OnLoaded) OnLoaded(envTex);
        },
        undefined,
        function(err) {
          pmrem.dispose();
          if (OnError) OnError(err && err.message ? err.message : 'Failed to load HDRI: ' + Url);
        }
      );
    end;
  end;

begin
  T := ThreeLib;
  if (not FIsReady) or (not Assigned(T)) or (Trim(Url) = '') then Exit;
  Ctx := Self;
  // Three.js r180+ renamed RGBELoader -> HDRLoader; fall back gracefully for r160-r179
  ThreeLoadAddon('loaders/HDRLoader.js')._then(
    function(ModVal: JSValue): JSValue
    begin
      RunWithLoaderModule(ModVal);
      Result := nil;
    end
  ).catch(
    function(Err: JSValue): JSValue
    begin
      ThreeLoadAddon('loaders/RGBELoader.js')._then(
        function(ModVal2: JSValue): JSValue
        begin
          RunWithLoaderModule(ModVal2);
          Result := nil;
        end
      ).catch(
        function(Err2: JSValue): JSValue
        begin
          if Assigned(OnError) then OnError('Failed to import HDRLoader/RGBELoader addon');
          Result := nil;
        end
      );
      Result := nil;
    end
  );
end;

procedure TThreeSceneContext.ClearEnvironment;
begin
  asm
    if (this.FScene) this.FScene.environment = null;
    if (this.FEnvMap && typeof this.FEnvMap.dispose === 'function') {
      this.FEnvMap.dispose();
    }
    this.FEnvMap = null;
  end;
end;

function TThreeSceneContext.AddAmbientLight(ColorHex: Integer; Intensity: Double): JSValue;
var
  T: TJSObject;
  L: JSValue;
begin
  L := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit(nil);
  asm
    const light = new T.AmbientLight(ColorHex, Intensity);
    light.userData = { bvSystem: true };
    this.FScene.add(light);
    L = light;
  end;
  Result := L;
end;

function TThreeSceneContext.AddHemisphereLight(SkyHex, GroundHex: Integer; Intensity: Double): JSValue;
var
  T: TJSObject;
  L: JSValue;
begin
  L := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit(nil);
  asm
    const light = new T.HemisphereLight(SkyHex, GroundHex, Intensity);
    light.userData = { bvSystem: true };
    this.FScene.add(light);
    L = light;
  end;
  Result := L;
end;

function TThreeSceneContext.AddDirectionalLight(ColorHex: Integer; Intensity, X, Y, Z: Double;
  CastShadow: Boolean): JSValue;
var
  T: TJSObject;
  L: JSValue;
begin
  L := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit(nil);
  asm
    const light = new T.DirectionalLight(ColorHex, Intensity);
    light.position.set(X, Y, Z);
    light.castShadow = !!CastShadow;
    if (CastShadow && light.shadow) {
      light.shadow.mapSize.width = 1024;
      light.shadow.mapSize.height = 1024;
      light.shadow.bias = -0.0005;
    }
    light.userData = { bvSystem: true };
    this.FScene.add(light);
    L = light;
  end;
  Result := L;
end;

function TThreeSceneContext.AddPointLight(ColorHex: Integer; Intensity, X, Y, Z: Double;
  Distance: Double; CastShadow: Boolean): JSValue;
var
  T: TJSObject;
  L: JSValue;
begin
  L := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit(nil);
  asm
    const light = new T.PointLight(ColorHex, Intensity, Distance);
    light.position.set(X, Y, Z);
    light.castShadow = !!CastShadow;
    light.userData = { bvSystem: true };
    this.FScene.add(light);
    L = light;
  end;
  Result := L;
end;

function TThreeSceneContext.AddSpotLight(ColorHex: Integer; Intensity, X, Y, Z: Double;
  AngleRad: Double; CastShadow: Boolean): JSValue;
var
  T: TJSObject;
  L: JSValue;
begin
  L := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit(nil);
  asm
    const light = new T.SpotLight(ColorHex, Intensity);
    light.position.set(X, Y, Z);
    light.angle = AngleRad;
    light.penumbra = 0.25;
    light.castShadow = !!CastShadow;
    light.userData = { bvSystem: true };
    this.FScene.add(light);
    L = light;
  end;
  Result := L;
end;

function TThreeSceneContext.CreateMaterial(const Opts: TThreeMaterialOptions): JSValue;
var
  T: TJSObject;
  M: JSValue;
  CtorName: string;
  IsWire: Boolean;
begin
  M := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  IsWire := Opts.Wireframe or (Opts.Kind = tmkWireframe);
  case Opts.Kind of
    tmkBasic, tmkWireframe: CtorName := 'MeshBasicMaterial';
    tmkPhong: CtorName := 'MeshPhongMaterial';
    tmkPhysical: CtorName := 'MeshPhysicalMaterial';
  else
    CtorName := 'MeshStandardMaterial';
  end;
  asm
    const cfg = {
      color: Opts.Color,
      wireframe: !!IsWire,
      transparent: !!Opts.Transparent || Opts.Opacity < 1.0,
      opacity: Opts.Opacity
    };
    if (Opts.DoubleSided && T.DoubleSide !== undefined) cfg.side = T.DoubleSide;
    if (CtorName === 'MeshStandardMaterial' || CtorName === 'MeshPhysicalMaterial') {
      cfg.roughness = Opts.Roughness;
      cfg.metalness = Opts.Metalness;
      if (Opts.EmissiveIntensity > 0) {
        cfg.emissive = Opts.Emissive;
        cfg.emissiveIntensity = Opts.EmissiveIntensity;
      }
    } else if (CtorName === 'MeshPhongMaterial' && Opts.EmissiveIntensity > 0) {
      cfg.emissive = Opts.Emissive;
      cfg.emissiveIntensity = Opts.EmissiveIntensity;
    }
    const Ctor = T[CtorName] || T.MeshStandardMaterial;
    M = new Ctor(cfg);
  end;
  Result := M;
end;

function TThreeSceneContext.CreateBox(W, H, D: Double; const Opts: TThreeMaterialOptions;
  const ObjName: string): JSValue;
var
  T: TJSObject;
  Mat, M: JSValue;
begin
  M := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  Mat := CreateMaterial(Opts);
  asm
    const mesh = new T.Mesh(new T.BoxGeometry(W, H, D), Mat);
    if (ObjName) mesh.name = ObjName;
    M = mesh;
  end;
  Result := M;
end;

function TThreeSceneContext.CreateBox(W, H, D: Double; ColorHex: Integer;
  const ObjName: string): JSValue;
begin
  Result := CreateBox(W, H, D, DefaultMaterialOptions(ColorHex), ObjName);
end;

function TThreeSceneContext.CreateSphere(Radius: Double; Segments: Integer;
  const Opts: TThreeMaterialOptions; const ObjName: string): JSValue;
var
  T: TJSObject;
  Mat, M: JSValue;
begin
  M := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  Mat := CreateMaterial(Opts);
  asm
    const mesh = new T.Mesh(new T.SphereGeometry(Radius, Segments, Segments), Mat);
    if (ObjName) mesh.name = ObjName;
    M = mesh;
  end;
  Result := M;
end;

function TThreeSceneContext.CreateSphere(Radius: Double; Segments: Integer;
  ColorHex: Integer; const ObjName: string): JSValue;
begin
  Result := CreateSphere(Radius, Segments, DefaultMaterialOptions(ColorHex), ObjName);
end;

function TThreeSceneContext.CreateCylinder(RadiusTop, RadiusBottom, Height: Double;
  Segments: Integer; ColorHex: Integer; const ObjName: string): JSValue;
var
  T: TJSObject;
  Mat, M: JSValue;
begin
  M := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  Mat := CreateMaterial(DefaultMaterialOptions(ColorHex));
  asm
    const mesh = new T.Mesh(new T.CylinderGeometry(RadiusTop, RadiusBottom, Height, Segments), Mat);
    if (ObjName) mesh.name = ObjName;
    M = mesh;
  end;
  Result := M;
end;

function TThreeSceneContext.CreateCone(Radius, Height: Double; Segments: Integer;
  ColorHex: Integer; const ObjName: string): JSValue;
var
  T: TJSObject;
  Mat, M: JSValue;
begin
  M := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  Mat := CreateMaterial(DefaultMaterialOptions(ColorHex));
  asm
    const mesh = new T.Mesh(new T.ConeGeometry(Radius, Height, Segments), Mat);
    if (ObjName) mesh.name = ObjName;
    M = mesh;
  end;
  Result := M;
end;

function TThreeSceneContext.CreateTorus(Radius, Tube: Double; ColorHex: Integer;
  const ObjName: string): JSValue;
var
  T: TJSObject;
  Mat, M: JSValue;
begin
  M := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  Mat := CreateMaterial(DefaultMaterialOptions(ColorHex));
  asm
    const mesh = new T.Mesh(new T.TorusGeometry(Radius, Tube, 20, 48), Mat);
    if (ObjName) mesh.name = ObjName;
    M = mesh;
  end;
  Result := M;
end;

function TThreeSceneContext.CreatePlane(W, H: Double; ColorHex: Integer;
  const ObjName: string): JSValue;
var
  T: TJSObject;
  Opts: TThreeMaterialOptions;
  Mat, M: JSValue;
begin
  M := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  Opts := DefaultMaterialOptions(ColorHex);
  Opts.DoubleSided := True;
  Mat := CreateMaterial(Opts);
  asm
    const mesh = new T.Mesh(new T.PlaneGeometry(W, H), Mat);
    if (ObjName) mesh.name = ObjName;
    M = mesh;
  end;
  Result := M;
end;

function TThreeSceneContext.CreateLine(const Points: array of TThreeVec3;
  ColorHex: Integer; const ObjName: string): JSValue;
var
  T: TJSObject;
  L: JSValue;
  i: Integer;
  X, Y, Z: Double;
begin
  L := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  asm
    var pts = [];
  end;
  for i := Low(Points) to High(Points) do
  begin
    X := Points[i].X;
    Y := Points[i].Y;
    Z := Points[i].Z;
    asm
      pts.push(new T.Vector3(X, Y, Z));
    end;
  end;
  asm
    const geom = new T.BufferGeometry().setFromPoints(pts);
    const mat = new T.LineBasicMaterial({ color: ColorHex });
    const line = new T.Line(geom, mat);
    if (ObjName) line.name = ObjName;
    L = line;
  end;
  Result := L;
end;

function TThreeSceneContext.CreateGroup(const ObjName: string): JSValue;
var
  T: TJSObject;
  G: JSValue;
begin
  G := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  asm
    const group = new T.Group();
    if (ObjName) group.name = ObjName;
    G = group;
  end;
  Result := G;
end;

function TThreeSceneContext.CreateInstancedBoxes(Count: Integer; W, H, D: Double;
  ColorHex: Integer; const ObjName: string): JSValue;
var
  T: TJSObject;
  M: JSValue;
  SafeCount: Integer;
begin
  M := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  SafeCount := Count;
  if SafeCount < 1 then SafeCount := 1;
  asm
    const geom = new T.BoxGeometry(W, H, D);
    const mat = new T.MeshStandardMaterial({
      color: ColorHex,
      roughness: 0.35,
      metalness: 0.2
    });
    const inst = new T.InstancedMesh(geom, mat, SafeCount);
    if (ObjName) inst.name = ObjName;
    M = inst;
  end;
  Result := M;
end;

function TThreeSceneContext.CreateInstancedSpheres(Count: Integer; Radius: Double;
  Segments: Integer; ColorHex: Integer; const ObjName: string): JSValue;
var
  T: TJSObject;
  M: JSValue;
  SafeCount, Seg: Integer;
begin
  M := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  SafeCount := Count;
  if SafeCount < 1 then SafeCount := 1;
  Seg := Segments;
  if Seg < 6 then Seg := 16;
  asm
    const geom = new T.SphereGeometry(Radius, Seg, Seg);
    const mat = new T.MeshStandardMaterial({
      color: ColorHex,
      roughness: 0.35,
      metalness: 0.2
    });
    const inst = new T.InstancedMesh(geom, mat, SafeCount);
    if (ObjName) inst.name = ObjName;
    M = inst;
  end;
  Result := M;
end;

procedure TThreeSceneContext.SetInstanceTransform(InstMesh: JSValue; Index: Integer;
  const Pos, RotDeg, Scale: TThreeVec3);
var
  T: TJSObject;
  Rx, Ry, Rz: Double;
begin
  T := ThreeLib;
  if (not Assigned(T)) or (InstMesh = nil) or (Index < 0) then Exit;
  Rx := DegToRad(RotDeg.X);
  Ry := DegToRad(RotDeg.Y);
  Rz := DegToRad(RotDeg.Z);
  asm
    if (typeof InstMesh.setMatrixAt !== 'function') return;
    const mat = new T.Matrix4();
    const pos = new T.Vector3(Pos.X, Pos.Y, Pos.Z);
    const quat = new T.Quaternion().setFromEuler(new T.Euler(Rx, Ry, Rz));
    const scl = new T.Vector3(Scale.X, Scale.Y, Scale.Z);
    mat.compose(pos, quat, scl);
    InstMesh.setMatrixAt(Index, mat);
    if (InstMesh.instanceMatrix) InstMesh.instanceMatrix.needsUpdate = true;
  end;
end;

procedure TThreeSceneContext.SetInstanceColor(InstMesh: JSValue; Index, ColorHex: Integer);
var
  T: TJSObject;
begin
  T := ThreeLib;
  if (not Assigned(T)) or (InstMesh = nil) or (Index < 0) then Exit;
  asm
    if (typeof InstMesh.setColorAt !== 'function') return;
    InstMesh.setColorAt(Index, new T.Color(ColorHex));
    if (InstMesh.instanceColor) InstMesh.instanceColor.needsUpdate = true;
  end;
end;

procedure TThreeSceneContext.FinalizeInstances(InstMesh: JSValue);
begin
  if InstMesh = nil then Exit;
  asm
    if (InstMesh.instanceMatrix) InstMesh.instanceMatrix.needsUpdate = true;
    if (InstMesh.instanceColor) InstMesh.instanceColor.needsUpdate = true;
    if (typeof InstMesh.computeBoundingSphere === 'function') {
      InstMesh.computeBoundingSphere();
    }
  end;
end;

procedure TThreeSceneContext.UpdateInstancedGrid(InstMesh: JSValue; Rows, Cols: Integer;
  Spacing: Double; HeightFn: TThreeGridHeightCallback);
var
  R, C, Idx: Integer;
  X, Z, Y, HalfR, HalfC: Double;
begin
  if (InstMesh = nil) or (Rows <= 0) or (Cols <= 0) then Exit;
  HalfR := (Rows - 1) * 0.5 * Spacing;
  HalfC := (Cols - 1) * 0.5 * Spacing;
  Idx := 0;
  for R := 0 to Rows - 1 do
  begin
    Z := R * Spacing - HalfR;
    for C := 0 to Cols - 1 do
    begin
      X := C * Spacing - HalfC;
      if Assigned(HeightFn) then
        Y := HeightFn(X, Z)
      else
        Y := 0.0;
      SetInstanceTransform(InstMesh, Idx, Vec3(X, Y, Z), Vec3(0, 0, 0), Vec3(1, 1, 1));
      Inc(Idx);
    end;
  end;
  FinalizeInstances(InstMesh);
end;

procedure TThreeSceneContext.SyncDeclarativeScene(Spec: JSValue);
var
  T: TJSObject;
  DisposeFn: procedure(Obj: JSValue);
  ParseHexFn: function(const HexStr: string; DefaultVal: Integer): Integer;
  AddLabelFn: function(const Text: string; X, Y, Z: Double; ParentObj: JSValue; const ClassName: string): JSValue of object;
  UpdateLabelFn: procedure(LabelObj: JSValue; const NewText: string) of object;
  RemoveLabelFn: procedure(LabelObj: JSValue) of object;
begin
  T := ThreeLib;
  if FIsDisposed or (not Assigned(T)) or (FScene = nil) then Exit;
  DisposeFn := @ThreeDisposeObject;
  ParseHexFn := @ThreeParseHexColor;
  AddLabelFn := @AddLabel;
  UpdateLabelFn := @UpdateLabelText;
  RemoveLabelFn := @RemoveLabel;
  asm
    let items = null;
    if (typeof Spec === 'string') {
      const trimmed = Spec.trim();
      if (!trimmed) return;
      try {
        items = JSON.parse(trimmed);
      } catch (e) {
        console.warn('[blaise-three] Invalid sceneObjects JSON:', e && e.message ? e.message : e);
        return;
      }
    } else if (Array.isArray(Spec)) {
      items = Spec;
    }
    if (!Array.isArray(items)) return;

    if (!this.FManagedObjects) this.FManagedObjects = {};
    const seen = {};
    const d2r = Math.PI / 180;

    function resolveColor(val, fallback) {
      if (typeof val === 'number' && isFinite(val)) return val;
      if (typeof val === 'string' && val.trim() !== '') return ParseHexFn(val, fallback);
      return fallback;
    }

    function numOr(val, fallback) {
      const n = Number(val);
      return isFinite(n) ? n : fallback;
    }

    function applyInstData(instMesh, arr) {
      const count = instMesh.count || 0;
      const mat4 = new T.Matrix4();
      const quat = new T.Quaternion();
      const euler = new T.Euler();
      const pos = new T.Vector3();
      const scl = new T.Vector3();
      const col = new T.Color();
      let hasColor = false;
      for (let j = 0; j < count; j++) {
        const it = arr[j] || {};
        pos.set(numOr(it.x, 0), numOr(it.y, 0), numOr(it.z, 0));
        euler.set(numOr(it.rx, 0) * d2r, numOr(it.ry, 0) * d2r, numOr(it.rz, 0) * d2r);
        quat.setFromEuler(euler);
        scl.set(numOr(it.sx, 1), numOr(it.sy, 1), numOr(it.sz, 1));
        mat4.compose(pos, quat, scl);
        instMesh.setMatrixAt(j, mat4);
        if (it.color !== undefined && it.color !== null) {
          col.setHex(resolveColor(it.color, 0xffffff));
          instMesh.setColorAt(j, col);
          hasColor = true;
        }
      }
      if (instMesh.instanceMatrix) instMesh.instanceMatrix.needsUpdate = true;
      if (hasColor && instMesh.instanceColor) instMesh.instanceColor.needsUpdate = true;
      if (typeof instMesh.computeBoundingSphere === 'function') instMesh.computeBoundingSphere();
    }

    for (let i = 0; i < items.length; i++) {
      const d = items[i];
      if (!d || typeof d !== 'object') continue;
      const id = String(d.id !== undefined && d.id !== null && String(d.id) !== '' ? d.id : ('__decl_' + i));
      seen[id] = true;
      const kind = String(d.kind || 'box');
      const w = numOr(d.w, 1);
      const h = numOr(d.h, 1);
      const dp = numOr(d.d, 1);
      const radius = numOr(d.radius, 0.6);
      const rTop = numOr(d.radiusTop, radius);
      const rBot = numOr(d.radiusBottom, radius);
      const tube = numOr(d.tube, 0.2);
      const segs = Math.max(6, Math.floor(numOr(d.segments, 24)));
      const instArr = Array.isArray(d.instances) ? d.instances : [];
      const isInst = (kind === 'instancedBoxes' || kind === 'instancedSpheres');
      const instCount = isInst ? Math.max(1, instArr.length) : 0;
      const geomKey = kind + '|' + w + '|' + h + '|' + dp + '|' + radius + '|' + rTop + '|' + rBot + '|' + tube + '|' + segs + '|' + instCount;

      let entry = this.FManagedObjects[id];
      let mesh = entry ? entry.mesh : null;
      if (!entry || entry.geomKey !== geomKey) {
        if (entry) {
          if (entry.labelHandle) RemoveLabelFn(entry.labelHandle);
          if (entry.mesh) {
            this.FScene.remove(entry.mesh);
            DisposeFn(entry.mesh);
          }
        }
        let geom;
        if (kind === 'sphere' || kind === 'instancedSpheres') {
          geom = new T.SphereGeometry(radius, segs, segs);
        } else if (kind === 'cylinder') {
          geom = new T.CylinderGeometry(rTop, rBot, h, segs);
        } else if (kind === 'cone') {
          geom = new T.ConeGeometry(radius, h, segs);
        } else if (kind === 'torus') {
          geom = new T.TorusGeometry(radius, tube, 16, Math.max(16, segs));
        } else if (kind === 'plane') {
          geom = new T.PlaneGeometry(w, h);
        } else {
          geom = new T.BoxGeometry(w, h, dp);
        }
        const mat = new T.MeshStandardMaterial({
          color: resolveColor(d.color, isInst ? 0xffffff : 0x38bdf8),
          metalness: numOr(d.metalness, 0.25),
          roughness: numOr(d.roughness, 0.35),
          side: (kind === 'plane') ? T.DoubleSide : T.FrontSide
        });
        mesh = isInst ? new T.InstancedMesh(geom, mat, instCount) : new T.Mesh(geom, mat);
        mesh.name = id;
        mesh.userData = Object.assign({}, mesh.userData, { bvDeclarative: true });
        this.FScene.add(mesh);
        entry = { mesh: mesh, geomKey: geomKey, labelHandle: null };
        this.FManagedObjects[id] = entry;
      }

      if (!isInst) {
        mesh.position.set(numOr(d.x, 0), numOr(d.y, 0), numOr(d.z, 0));
        mesh.rotation.set(numOr(d.rx, 0) * d2r, numOr(d.ry, 0) * d2r, numOr(d.rz, 0) * d2r);
        mesh.scale.set(numOr(d.sx, 1), numOr(d.sy, 1), numOr(d.sz, 1));
      } else if (instArr.length > 0) {
        applyInstData(mesh, instArr);
      }

      mesh.visible = (d.visible !== false);
      mesh.castShadow = (d.castShadow !== false);
      mesh.receiveShadow = (d.receiveShadow !== false);
      if (mesh.material) {
        if (!isInst || (d.color !== undefined && d.color !== null)) {
          mesh.material.color.setHex(resolveColor(d.color, isInst ? 0xffffff : 0x38bdf8));
        }
        mesh.material.metalness = numOr(d.metalness, 0.25);
        mesh.material.roughness = numOr(d.roughness, 0.35);
        const op = numOr(d.opacity, 1.0);
        mesh.material.opacity = op;
        mesh.material.transparent = op < 0.999;
        mesh.material.wireframe = !!d.wireframe;
        if (mesh.material.emissive && d.emissive !== undefined) {
          mesh.material.emissive.setHex(resolveColor(d.emissive, 0x000000));
          mesh.material.emissiveIntensity = numOr(d.emissiveIntensity, 0.0);
        }
      }

      const lblText = (d.label !== undefined && d.label !== null) ? String(d.label) : '';
      const lblY = numOr(d.labelY, 1.1);
      if (lblText !== '') {
        if (!entry.labelHandle) {
          entry.labelHandle = AddLabelFn(lblText, 0, lblY, 0, mesh, 'bv-three-label');
        } else {
          UpdateLabelFn(entry.labelHandle, lblText);
          const lObj = entry.labelHandle.__bvPendingLabel ? entry.labelHandle.obj : entry.labelHandle;
          if (lObj && lObj.position) lObj.position.set(0, lblY, 0);
          else if (entry.labelHandle.__bvPendingLabel) entry.labelHandle.y = lblY;
        }
      } else if (entry.labelHandle) {
        RemoveLabelFn(entry.labelHandle);
        entry.labelHandle = null;
      }
    }

    const keys = Object.keys(this.FManagedObjects);
    for (let k = 0; k < keys.length; k++) {
      const oldId = keys[k];
      if (!seen[oldId]) {
        const oldEntry = this.FManagedObjects[oldId];
        if (oldEntry) {
          if (oldEntry.labelHandle) RemoveLabelFn(oldEntry.labelHandle);
          if (oldEntry.mesh) {
            this.FScene.remove(oldEntry.mesh);
            DisposeFn(oldEntry.mesh);
          }
        }
        delete this.FManagedObjects[oldId];
      }
    }
  end;
end;

procedure TThreeSceneContext.ClearDeclarativeScene;
var
  DisposeFn: procedure(Obj: JSValue);
  RemoveLabelFn: procedure(LabelObj: JSValue) of object;
begin
  if FManagedObjects = nil then Exit;
  DisposeFn := @ThreeDisposeObject;
  RemoveLabelFn := @RemoveLabel;
  asm
    const keys = Object.keys(this.FManagedObjects);
    for (let i = 0; i < keys.length; i++) {
      const entry = this.FManagedObjects[keys[i]];
      if (!entry) continue;
      if (entry.labelHandle) RemoveLabelFn(entry.labelHandle);
      if (this.FScene && entry.mesh) {
        this.FScene.remove(entry.mesh);
        DisposeFn(entry.mesh);
      }
    }
    this.FManagedObjects = {};
  end;
end;

procedure TThreeSceneContext.ApplyDeclarativeCamera(CamSpec: JSValue);
var
  HasOrtho, WantOrtho, HasTarget, HasPreset, HasPos: Boolean;
  Frustum, Tx, Ty, Tz, Dist, Px, Py, Pz: Double;
  PresetStr: string;
  Preset: TThreeCameraPreset;
begin
  if FIsDisposed or (FCamera = nil) or (CamSpec = nil) then Exit;
  HasOrtho := False; WantOrtho := False; Frustum := 8.0;
  HasTarget := False; Tx := 0; Ty := 0; Tz := 0;
  HasPreset := False; PresetStr := ''; Dist := 6.0;
  HasPos := False; Px := 0; Py := 0; Pz := 0;
  asm
    let c = null;
    if (typeof CamSpec === 'string') {
      const trimmed = CamSpec.trim();
      if (!trimmed) return;
      try { c = JSON.parse(trimmed); } catch (e) { return; }
    } else if (typeof CamSpec === 'object') {
      c = CamSpec;
    }
    if (!c) return;
    if (typeof c.orthographic === 'boolean') {
      HasOrtho = true;
      WantOrtho = c.orthographic;
      if (isFinite(Number(c.frustumSize)) && Number(c.frustumSize) > 0) {
        Frustum = Number(c.frustumSize);
      }
    }
    if (c.targetX !== undefined && c.targetY !== undefined && c.targetZ !== undefined &&
        isFinite(Number(c.targetX)) && isFinite(Number(c.targetY)) && isFinite(Number(c.targetZ))) {
      HasTarget = true;
      Tx = Number(c.targetX);
      Ty = Number(c.targetY);
      Tz = Number(c.targetZ);
    }
    if (typeof c.preset === 'string' && c.preset.trim() !== '') {
      HasPreset = true;
      PresetStr = c.preset.trim().toLowerCase();
      if (isFinite(Number(c.distance)) && Number(c.distance) > 0) Dist = Number(c.distance);
    }
    if (c.x !== undefined && c.y !== undefined && c.z !== undefined &&
        isFinite(Number(c.x)) && isFinite(Number(c.y)) && isFinite(Number(c.z))) {
      HasPos = true;
      Px = Number(c.x);
      Py = Number(c.y);
      Pz = Number(c.z);
    }
  end;
  if HasOrtho then
  begin
    if WantOrtho then
      SetCameraKind(tckOrthographic, Frustum)
    else
      SetCameraKind(tckPerspective, Frustum);
  end;
  if HasTarget then
    SetCameraTarget(Tx, Ty, Tz);
  if HasPreset then
  begin
    Preset := tcpIsometric;
    if PresetStr = 'front' then Preset := tcpFront
    else if PresetStr = 'back' then Preset := tcpBack
    else if PresetStr = 'left' then Preset := tcpLeft
    else if PresetStr = 'right' then Preset := tcpRight
    else if PresetStr = 'top' then Preset := tcpTop;
    SetCameraPreset(Preset, Dist);
  end;
  if HasPos then
    SetCameraPosition(Px, Py, Pz);
end;

function TThreeSceneContext.AddGridHelper(Size: Double; Divisions: Integer;
  ColorCenter, ColorGrid: Integer): JSValue;
var
  T: TJSObject;
  G: JSValue;
begin
  G := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit(nil);
  if FGridHelper <> nil then
    RemoveFromScene(FGridHelper, True);
  asm
    const grid = new T.GridHelper(Size, Divisions, ColorCenter, ColorGrid);
    grid.userData = { bvSystem: true };
    grid.name = '__bv_grid__';
    this.FScene.add(grid);
    this.FGridHelper = grid;
    G = grid;
  end;
  Result := G;
end;

function TThreeSceneContext.AddAxesHelper(Size: Double): JSValue;
var
  T: TJSObject;
  A: JSValue;
begin
  A := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit(nil);
  if FAxesHelper <> nil then
    RemoveFromScene(FAxesHelper, True);
  asm
    const axes = new T.AxesHelper(Size);
    axes.userData = { bvSystem: true };
    axes.name = '__bv_axes__';
    this.FScene.add(axes);
    this.FAxesHelper = axes;
    A = axes;
  end;
  Result := A;
end;

function TThreeSceneContext.AddShadowFloor(Size: Double; ColorHex: Integer;
  Opacity: Double): JSValue;
var
  T: TJSObject;
  F: JSValue;
begin
  F := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (FScene = nil) then Exit(nil);
  if FShadowFloor <> nil then
    RemoveFromScene(FShadowFloor, True);
  asm
    const geom = new T.PlaneGeometry(Size, Size);
    const mat = new T.ShadowMaterial({ color: ColorHex, opacity: Opacity });
    const floor = new T.Mesh(geom, mat);
    floor.rotation.x = -Math.PI / 2;
    floor.position.y = -0.002;
    floor.receiveShadow = true;
    floor.userData = { bvSystem: true };
    floor.name = '__bv_shadow_floor__';
    this.FScene.add(floor);
    this.FShadowFloor = floor;
    F = floor;
  end;
  Result := F;
end;

procedure TThreeSceneContext.SetGridVisible(Visible: Boolean);
begin
  if Visible and (FGridHelper = nil) then
    AddGridHelper;
  SetVisible(FGridHelper, Visible);
end;

procedure TThreeSceneContext.SetAxesVisible(Visible: Boolean);
begin
  if Visible and (FAxesHelper = nil) then
    AddAxesHelper;
  SetVisible(FAxesHelper, Visible);
end;

procedure TThreeSceneContext.AddToScene(Obj: JSValue);
begin
  if (FScene = nil) or (Obj = nil) then Exit;
  asm
    this.FScene.add(Obj);
  end;
end;

procedure TThreeSceneContext.AddChild(Parent, Child: JSValue);
begin
  if (Parent = nil) or (Child = nil) then Exit;
  asm
    if (typeof Parent.add === 'function') Parent.add(Child);
  end;
end;

procedure TThreeSceneContext.RemoveFromScene(Obj: JSValue; DisposeResources: Boolean);
begin
  if (FScene = nil) or (Obj = nil) then Exit;
  asm
    this.FScene.remove(Obj);
  end;
  if DisposeResources then
    ThreeDisposeObject(Obj);
end;

procedure TThreeSceneContext.ClearUserObjects;
var
  DisposeFn: procedure(Obj: JSValue);
begin
  if FScene = nil then Exit;
  DisposeFn := @ThreeDisposeObject;
  asm
    const toRemove = [];
    for (let i = 0; i < this.FScene.children.length; i++) {
      const ch = this.FScene.children[i];
      if (!(ch.userData && ch.userData.bvSystem) && !ch.isLight) {
        toRemove.push(ch);
      }
    }
    for (let j = 0; j < toRemove.length; j++) {
      this.FScene.remove(toRemove[j]);
      DisposeFn(toRemove[j]);
    }
    this.FDemoMesh = null;
  end;
end;

function TThreeSceneContext.FindByName(const ObjName: string): JSValue;
var
  Res: JSValue;
begin
  Res := nil;
  if (FScene = nil) or (ObjName = '') then Exit(nil);
  asm
    Res = this.FScene.getObjectByName(ObjName) || null;
  end;
  Result := Res;
end;

procedure TThreeSceneContext.SetPosition(Obj: JSValue; X, Y, Z: Double);
begin
  if Obj = nil then Exit;
  asm
    if (Obj.position) Obj.position.set(X, Y, Z);
  end;
end;

procedure TThreeSceneContext.SetRotation(Obj: JSValue; RX, RY, RZ: Double);
begin
  if Obj = nil then Exit;
  asm
    if (Obj.rotation) Obj.rotation.set(RX, RY, RZ);
  end;
end;

procedure TThreeSceneContext.SetRotationDeg(Obj: JSValue; DX, DY, DZ: Double);
begin
  SetRotation(Obj, DegToRad(DX), DegToRad(DY), DegToRad(DZ));
end;

procedure TThreeSceneContext.SetScale(Obj: JSValue; SX, SY, SZ: Double);
begin
  if Obj = nil then Exit;
  asm
    if (Obj.scale) Obj.scale.set(SX, SY, SZ);
  end;
end;

procedure TThreeSceneContext.SetVisible(Obj: JSValue; Visible: Boolean);
begin
  if Obj = nil then Exit;
  asm
    Obj.visible = !!Visible;
  end;
end;

procedure TThreeSceneContext.SetColor(Obj: JSValue; ColorHex: Integer);
begin
  if Obj = nil then Exit;
  asm
    if (Obj.material && Obj.material.color && typeof Obj.material.color.setHex === 'function') {
      Obj.material.color.setHex(ColorHex);
    }
  end;
end;

procedure TThreeSceneContext.SetCastReceiveShadow(Obj: JSValue; CastShadow, ReceiveShadow: Boolean);
begin
  if Obj = nil then Exit;
  asm
    function applyShadow(node) {
      if (node && node.isMesh) {
        node.castShadow = !!CastShadow;
        node.receiveShadow = !!ReceiveShadow;
      }
    }
    if (typeof Obj.traverse === 'function') Obj.traverse(applyShadow);
    else applyShadow(Obj);
  end;
end;

procedure TThreeSceneContext.SetDemoCube(Enabled: Boolean);
var
  Mesh: JSValue;
begin
  if FScene = nil then Exit;
  if Enabled and (FDemoMesh = nil) then
  begin
    Mesh := CreateBox(1.3, 1.3, 1.3, $38bdf8, 'demo-cube');
    SetPosition(Mesh, 0, 0.75, 0);
    SetCastReceiveShadow(Mesh, True, True);
    FDemoMesh := Mesh;
    AddToScene(Mesh);
  end
  else if (not Enabled) and (FDemoMesh <> nil) then
  begin
    RemoveFromScene(FDemoMesh, True);
    FDemoMesh := nil;
  end;
end;

procedure TThreeSceneContext.SetCameraPosition(X, Y, Z: Double);
begin
  if FCamera = nil then Exit;
  asm
    this.FCamera.position.set(X, Y, Z);
    if (this.FControls && this.FControls.target) {
      this.FCamera.lookAt(this.FControls.target);
      this.FControls.update();
    } else if (this.FHasPendingTarget) {
      this.FCamera.lookAt(this.FPendingTargetX, this.FPendingTargetY, this.FPendingTargetZ);
    } else {
      this.FCamera.lookAt(0, 0, 0);
    }
  end;
end;

procedure TThreeSceneContext.SetCameraTarget(X, Y, Z: Double);
begin
  FHasPendingTarget := True;
  FPendingTargetX := X;
  FPendingTargetY := Y;
  FPendingTargetZ := Z;
  asm
    if (this.FControls && this.FControls.target) {
      this.FControls.target.set(X, Y, Z);
      this.FControls.update();
    } else if (this.FCamera) {
      this.FCamera.lookAt(X, Y, Z);
    }
  end;
end;

procedure TThreeSceneContext.SetCameraPreset(Preset: TThreeCameraPreset; Distance: Double);
var
  D, Diag: Double;
begin
  D := Distance;
  if D <= 0 then D := 6.0;
  Diag := D * 0.65;
  case Preset of
    tcpFront: SetCameraPosition(0, D * 0.25, D);
    tcpBack: SetCameraPosition(0, D * 0.25, -D);
    tcpLeft: SetCameraPosition(-D, D * 0.25, 0);
    tcpRight: SetCameraPosition(D, D * 0.25, 0);
    tcpTop: SetCameraPosition(0, D * 1.1, 0.01);
    tcpIsometric: SetCameraPosition(Diag, Diag * 0.85, Diag);
  end;
end;

procedure TThreeSceneContext.SetCameraKind(Kind: TThreeCameraKind; FrustumSize: Double);
var
  T: TJSObject;
  IsOrtho: Boolean;
begin
  T := ThreeLib;
  if (not Assigned(T)) or (FCamera = nil) then Exit;
  FCameraKind := Kind;
  if FrustumSize > 0 then
    FOrthoFrustumSize := FrustumSize;
  IsOrtho := (Kind = tckOrthographic);
  asm
    const oldCam = this.FCamera;
    const pos = oldCam.position ? oldCam.position.clone() : new T.Vector3(4, 3, 5);
    const target = (this.FControls && this.FControls.target)
      ? this.FControls.target.clone()
      : (this.FHasPendingTarget
          ? new T.Vector3(this.FPendingTargetX, this.FPendingTargetY, this.FPendingTargetZ)
          : new T.Vector3(0, 0, 0));
    const aspect = this.FWidth / Math.max(this.FHeight, 1);
    let cam;
    if (IsOrtho) {
      const half = this.FOrthoFrustumSize / 2;
      cam = new T.OrthographicCamera(-half * aspect, half * aspect, half, -half, 0.01, 1000);
    } else {
      cam = new T.PerspectiveCamera(55, aspect, 0.1, 1000);
    }
    cam.position.copy(pos);
    cam.lookAt(target);
    cam.updateProjectionMatrix();
    this.FCamera = cam;
    if (this.FControls) {
      this.FControls.object = cam;
      this.FControls.target.copy(target);
      if (typeof this.FControls.update === 'function') this.FControls.update();
    }
    if (this.FTransformControls) {
      this.FTransformControls.camera = cam;
    }
    if (this.FRenderPass) {
      this.FRenderPass.camera = cam;
    }
  end;
end;

function TThreeSceneContext.GetCameraKind: TThreeCameraKind;
begin
  Result := FCameraKind;
end;

procedure TThreeSceneContext.FitToObject(Obj: JSValue; Padding: Double);
var
  T: TJSObject;
  Pad, Cx, Cy, Cz, Dist: Double;
  HasBox: Boolean;
begin
  T := ThreeLib;
  if (not Assigned(T)) or (FCamera = nil) or (Obj = nil) then Exit;
  Pad := Padding;
  if Pad <= 0 then Pad := 1.35;
  HasBox := False;
  Cx := 0; Cy := 0; Cz := 0; Dist := 6.0;
  asm
    const box = new T.Box3().setFromObject(Obj);
    if (!box.isEmpty()) {
      const size = box.getSize(new T.Vector3());
      const center = box.getCenter(new T.Vector3());
      const maxDim = Math.max(size.x, size.y, size.z, 0.001);
      Cx = center.x;
      Cy = center.y;
      Cz = center.z;
      if (this.FCamera.isOrthographicCamera) {
        this.FOrthoFrustumSize = maxDim * Pad;
        const aspect = this.FWidth / Math.max(this.FHeight, 1);
        const half = this.FOrthoFrustumSize / 2;
        this.FCamera.left = -half * aspect;
        this.FCamera.right = half * aspect;
        this.FCamera.top = half;
        this.FCamera.bottom = -half;
        this.FCamera.zoom = 1;
        this.FCamera.near = 0.01;
        this.FCamera.far = Math.max(1000, maxDim * 40);
        Dist = maxDim * 2.5 * Pad;
      } else {
        const fov = this.FCamera.fov || 55;
        const fovRad = (fov * Math.PI) / 180;
        Dist = (maxDim / (2 * Math.tan(fovRad / 2))) * Pad;
        this.FCamera.near = Math.max(0.01, maxDim / 200);
        this.FCamera.far = Math.max(1000, Dist * 20);
      }
      this.FCamera.updateProjectionMatrix();
      HasBox = true;
    }
  end;
  if HasBox then
  begin
    SetCameraTarget(Cx, Cy, Cz);
    SetCameraPosition(Cx + Dist * 0.72, Cy + Dist * 0.52, Cz + Dist * 0.85);
  end;
end;

procedure TThreeSceneContext.EnableOrbitControls;
var
  Ctx: TThreeSceneContext;
begin
  if (FCamera = nil) or (FRenderer = nil) then Exit;
  Ctx := Self;
  ThreeLoadAddon('controls/OrbitControls.js')._then(
    function(ModVal: JSValue): JSValue
    begin
      if Ctx.FIsDisposed then Exit(nil);
      asm
        if (ModVal && ModVal.OrbitControls && !Ctx.FIsDisposed && Ctx.FRenderer && Ctx.FCamera) {
          if (Ctx.FControls && typeof Ctx.FControls.dispose === 'function') Ctx.FControls.dispose();
          const ctrl = new ModVal.OrbitControls(Ctx.FCamera, Ctx.FRenderer.domElement);
          ctrl.enableDamping = true;
          ctrl.dampingFactor = 0.07;
          if (Ctx.FHasPendingTarget) {
            ctrl.target.set(Ctx.FPendingTargetX, Ctx.FPendingTargetY, Ctx.FPendingTargetZ);
          }
          ctrl.update();
          Ctx.FControls = ctrl;
        }
      end;
      Result := nil;
    end
  );
end;

procedure TThreeSceneContext.FinalizeLoadedModel(Obj: JSValue; AutoCenterAndFit: Boolean;
  OnLoaded: TThreeModelLoadedCallback);
begin
  if FIsDisposed or (Obj = nil) then Exit;
  SetCastReceiveShadow(Obj, True, True);
  AddToScene(Obj);
  if AutoCenterAndFit then
    FitToObject(Obj, 1.35);
  if Assigned(OnLoaded) then
    OnLoaded(Obj);
end;

function TThreeSceneContext.LoadTexture(const Url: string; OnLoaded: TThreeModelLoadedCallback;
  OnError: TThreeErrorCallback): JSValue;
var
  T: TJSObject;
  Tex: JSValue;
begin
  Tex := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (Url = '') then Exit(nil);
  asm
    const loader = new T.TextureLoader();
    Tex = loader.load(
      Url,
      function(loadedTex) {
        if (T.SRGBColorSpace !== undefined) loadedTex.colorSpace = T.SRGBColorSpace;
        if (OnLoaded) OnLoaded(loadedTex);
      },
      undefined,
      function(err) {
        if (OnError) OnError(err && err.message ? err.message : 'Failed to load texture: ' + Url);
      }
    );
  end;
  Result := Tex;
end;

procedure TThreeSceneContext.LoadGLTF(const Url: string; AutoCenterAndFit: Boolean;
  OnLoaded: TThreeModelLoadedCallback; OnError: TThreeErrorCallback);
var
  Ctx: TThreeSceneContext;
  FinCb: procedure(Obj: JSValue; AutoFit: Boolean; Cb: TThreeModelLoadedCallback) of object;
  AnimCb: procedure(RootObj, ClipsArr: JSValue) of object;
begin
  if (not FIsReady) or (Url = '') then Exit;
  Ctx := Self;
  FinCb := @FinalizeLoadedModel;
  AnimCb := @AttachAnimations;
  ThreeLoadAddon('loaders/GLTFLoader.js')._then(
    function(ModVal: JSValue): JSValue
    begin
      if Ctx.FIsDisposed then Exit(nil);
      asm
        if (!ModVal || !ModVal.GLTFLoader) {
          if (OnError) OnError('GLTFLoader addon unavailable');
          return null;
        }
        const loader = new ModVal.GLTFLoader();
        loader.load(
          Url,
          function(gltf) {
            if (!Ctx.FIsDisposed && gltf && gltf.scene) {
              if (gltf.animations && gltf.animations.length > 0) {
                AnimCb(gltf.scene, gltf.animations);
              }
              FinCb(gltf.scene, AutoCenterAndFit, OnLoaded);
            }
          },
          undefined,
          function(err) {
            if (OnError) OnError(err && err.message ? err.message : 'Failed to load GLTF model: ' + Url);
          }
        );
      end;
      Result := nil;
    end
  ).catch(
    function(Err: JSValue): JSValue
    begin
      if Assigned(OnError) then OnError('Failed to import GLTFLoader addon');
      Result := nil;
    end
  );
end;

procedure TThreeSceneContext.LoadOBJ(const Url: string; AutoCenterAndFit: Boolean;
  OnLoaded: TThreeModelLoadedCallback; OnError: TThreeErrorCallback);
var
  Ctx: TThreeSceneContext;
  FinCb: procedure(Obj: JSValue; AutoFit: Boolean; Cb: TThreeModelLoadedCallback) of object;
begin
  if (not FIsReady) or (Url = '') then Exit;
  Ctx := Self;
  FinCb := @FinalizeLoadedModel;
  ThreeLoadAddon('loaders/OBJLoader.js')._then(
    function(ModVal: JSValue): JSValue
    begin
      if Ctx.FIsDisposed then Exit(nil);
      asm
        if (!ModVal || !ModVal.OBJLoader) {
          if (OnError) OnError('OBJLoader addon unavailable');
          return null;
        }
        const loader = new ModVal.OBJLoader();
        loader.load(
          Url,
          function(obj) {
            if (!Ctx.FIsDisposed && obj) {
              FinCb(obj, AutoCenterAndFit, OnLoaded);
            }
          },
          undefined,
          function(err) {
            if (OnError) OnError(err && err.message ? err.message : 'Failed to load OBJ model: ' + Url);
          }
        );
      end;
      Result := nil;
    end
  ).catch(
    function(Err: JSValue): JSValue
    begin
      if Assigned(OnError) then OnError('Failed to import OBJLoader addon');
      Result := nil;
    end
  );
end;

procedure TThreeSceneContext.LoadSTL(const Url: string; ColorHex: Integer;
  AutoCenterAndFit: Boolean; OnLoaded: TThreeModelLoadedCallback;
  OnError: TThreeErrorCallback);
var
  T: TJSObject;
  Ctx: TThreeSceneContext;
  FinCb: procedure(Obj: JSValue; AutoFit: Boolean; Cb: TThreeModelLoadedCallback) of object;
begin
  T := ThreeLib;
  if (not FIsReady) or (not Assigned(T)) or (Url = '') then Exit;
  Ctx := Self;
  FinCb := @FinalizeLoadedModel;
  ThreeLoadAddon('loaders/STLLoader.js')._then(
    function(ModVal: JSValue): JSValue
    begin
      if Ctx.FIsDisposed then Exit(nil);
      asm
        if (!ModVal || !ModVal.STLLoader) {
          if (OnError) OnError('STLLoader addon unavailable');
          return null;
        }
        const loader = new ModVal.STLLoader();
        loader.load(
          Url,
          function(geom) {
            if (!Ctx.FIsDisposed && geom) {
              geom.computeVertexNormals();
              const mat = new T.MeshStandardMaterial({ color: ColorHex, roughness: 0.35, metalness: 0.25 });
              const mesh = new T.Mesh(geom, mat);
              FinCb(mesh, AutoCenterAndFit, OnLoaded);
            }
          },
          undefined,
          function(err) {
            if (OnError) OnError(err && err.message ? err.message : 'Failed to load STL model: ' + Url);
          }
        );
      end;
      Result := nil;
    end
  ).catch(
    function(Err: JSValue): JSValue
    begin
      if Assigned(OnError) then OnError('Failed to import STLLoader addon');
      Result := nil;
    end
  );
end;

procedure TThreeSceneContext.LoadModelAuto(const Url: string; const FormatHint: string;
  StlColorHex: Integer; AutoCenterAndFit: Boolean;
  OnLoaded: TThreeModelLoadedCallback; OnError: TThreeErrorCallback);
var
  Fmt, CleanUrl: string;
  QPos: Integer;
begin
  CleanUrl := Trim(Url);
  if CleanUrl = '' then
  begin
    if Assigned(OnError) then OnError('Model URL is empty');
    Exit;
  end;
  Fmt := LowerCase(Trim(FormatHint));
  if (Fmt = '') or (Fmt = 'auto') then
  begin
    QPos := Pos('?', CleanUrl);
    if QPos > 0 then CleanUrl := Copy(CleanUrl, 1, QPos - 1);
    Fmt := LowerCase(ExtractFileExt(CleanUrl));
  end;
  if (Fmt = '.glb') or (Fmt = '.gltf') or (Fmt = 'glb') or (Fmt = 'gltf') then
    LoadGLTF(Url, AutoCenterAndFit, OnLoaded, OnError)
  else if (Fmt = '.obj') or (Fmt = 'obj') then
    LoadOBJ(Url, AutoCenterAndFit, OnLoaded, OnError)
  else if (Fmt = '.stl') or (Fmt = 'stl') then
    LoadSTL(Url, StlColorHex, AutoCenterAndFit, OnLoaded, OnError)
  else if Assigned(OnError) then
    OnError('Unsupported model format "' + Fmt + '". Expected glb, gltf, obj, or stl.');
end;

procedure TThreeSceneContext.DoRaycast(ClientX, ClientY: Double; Callback: TThreePickCallback);
var
  T: TJSObject;
  HitRec: TThreePickResult;
begin
  if (not Assigned(Callback)) or FIsDisposed or (FRenderer = nil) or (FScene = nil) or (FCamera = nil) then Exit;
  T := ThreeLib;
  if not Assigned(T) then Exit;
  HitRec.Hit := False;
  HitRec.Object3D := nil;
  HitRec.Name := '';
  HitRec.Distance := 0;
  HitRec.Point := Vec3(0, 0, 0);
  asm
    const el = this.FRenderer.domElement;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    if (!rect.width || !rect.height) return;
    const ndc = new T.Vector2(
      ((ClientX - rect.left) / rect.width) * 2 - 1,
      -((ClientY - rect.top) / rect.height) * 2 + 1
    );
    const raycaster = new T.Raycaster();
    raycaster.setFromCamera(ndc, this.FCamera);
    const targets = [];
    this.FScene.traverse(function(obj) {
      if (obj && obj.isMesh && obj.visible && !(obj.userData && obj.userData.bvSystem)) {
        targets.push(obj);
      }
    });
    const hits = raycaster.intersectObjects(targets, false);
    if (hits && hits.length > 0) {
      const h = hits[0];
      HitRec.Hit = true;
      HitRec.Object3D = h.object;
      HitRec.Name = h.object && h.object.name ? String(h.object.name) : '';
      HitRec.Distance = h.distance || 0;
      if (h.point) {
        HitRec.Point.X = h.point.x;
        HitRec.Point.Y = h.point.y;
        HitRec.Point.Z = h.point.z;
      }
    }
  end;
  Callback(HitRec);
end;

procedure TThreeSceneContext.EnablePicking(OnClick: TThreePickCallback; OnHover: TThreePickCallback);
var
  Ctx: TThreeSceneContext;
  RayCb: procedure(CX, CY: Double; Cb: TThreePickCallback) of object;
begin
  DisablePicking;
  if (FRenderer = nil) then Exit;
  FOnPickClick := OnClick;
  FOnPickHover := OnHover;
  FPickingActive := True;
  Ctx := Self;
  RayCb := @DoRaycast;
  asm
    const el = Ctx.FRenderer.domElement;
    if (!el) return;
    Ctx.FPointerDownFn = function(ev) {
      Ctx.FPointerDownX = ev.clientX;
      Ctx.FPointerDownY = ev.clientY;
    };
    Ctx.FPointerUpFn = function(ev) {
      if (!Ctx.FPickingActive || !Ctx.FOnPickClick) return;
      const dx = ev.clientX - Ctx.FPointerDownX;
      const dy = ev.clientY - Ctx.FPointerDownY;
      // Ignore orbit/pan drags > 5px
      if ((dx * dx + dy * dy) <= 25) {
        RayCb(ev.clientX, ev.clientY, Ctx.FOnPickClick);
      }
    };
    el.addEventListener('pointerdown', Ctx.FPointerDownFn);
    el.addEventListener('pointerup', Ctx.FPointerUpFn);
    if (OnHover) {
      Ctx.FPointerMoveFn = function(ev) {
        if (!Ctx.FPickingActive || !Ctx.FOnPickHover) return;
        RayCb(ev.clientX, ev.clientY, Ctx.FOnPickHover);
      };
      el.addEventListener('pointermove', Ctx.FPointerMoveFn);
    }
  end;
end;

procedure TThreeSceneContext.DisablePicking;
begin
  FPickingActive := False;
  asm
    const el = (this.FRenderer && this.FRenderer.domElement) ? this.FRenderer.domElement : null;
    if (el) {
      if (this.FPointerDownFn) el.removeEventListener('pointerdown', this.FPointerDownFn);
      if (this.FPointerUpFn) el.removeEventListener('pointerup', this.FPointerUpFn);
      if (this.FPointerMoveFn) el.removeEventListener('pointermove', this.FPointerMoveFn);
    }
    this.FPointerDownFn = null;
    this.FPointerUpFn = null;
    this.FPointerMoveFn = null;
  end;
  FOnPickClick := nil;
  FOnPickHover := nil;
end;

procedure TThreeSceneContext.AttachAnimations(RootObj, ClipsArr: JSValue);
var
  T: TJSObject;
begin
  StopAnimation;
  FMixer := nil;
  FAnimClips := nil;
  T := ThreeLib;
  if (not Assigned(T)) or (RootObj = nil) or (ClipsArr = nil) then Exit;
  asm
    const clips = Array.isArray(ClipsArr) ? ClipsArr : [ClipsArr];
    if (clips.length === 0) return;
    this.FMixer = new T.AnimationMixer(RootObj);
    this.FAnimClips = clips;
    this.FAnimPaused = false;
  end;
end;

function TThreeSceneContext.CreateSpinClip(const ObjName: string; DurationSec: Double;
  Axis: Char): JSValue;
var
  T: TJSObject;
  Dur: Double;
  Ax: string;
  Clip: JSValue;
begin
  Clip := nil;
  T := ThreeLib;
  if not Assigned(T) then Exit(nil);
  Dur := DurationSec;
  if Dur <= 0 then Dur := 3.0;
  Ax := LowerCase(Axis);
  if (Ax <> 'x') and (Ax <> 'y') and (Ax <> 'z') then Ax := 'y';
  asm
    const trackName = ObjName ? (ObjName + '.rotation[' + Ax + ']') : ('.rotation[' + Ax + ']');
    const track = new T.NumberKeyframeTrack(trackName, [0, Dur], [0, Math.PI * 2]);
    Clip = new T.AnimationClip('spin-' + Ax, Dur, [track]);
  end;
  Result := Clip;
end;

function TThreeSceneContext.GetAnimationCount: Integer;
begin
  if Assigned(FAnimClips) then
    Result := FAnimClips.length
  else
    Result := 0;
end;

function TThreeSceneContext.GetAnimationName(Index: Integer): string;
var
  Nm: string;
begin
  Nm := '';
  if Assigned(FAnimClips) and (Index >= 0) and (Index < FAnimClips.length) then
  begin
    asm
      const c = this.FAnimClips[Index];
      Nm = (c && c.name) ? String(c.name) : ('Clip ' + Index);
    end;
  end;
  Result := Nm;
end;

function TThreeSceneContext.GetAnimationNames: TJSArray;
var
  Arr: TJSArray;
  i: Integer;
begin
  Arr := TJSArray.new;
  for i := 0 to GetAnimationCount - 1 do
    Arr.push(GetAnimationName(i));
  Result := Arr;
end;

procedure TThreeSceneContext.PlayAnimation(Index: Integer; Loop: Boolean; FadeSec: Double);
var
  T: TJSObject;
begin
  T := ThreeLib;
  if (not Assigned(T)) or (FMixer = nil) or (not Assigned(FAnimClips)) then Exit;
  if (Index < 0) or (Index >= FAnimClips.length) then Exit;
  FAnimPaused := False;
  asm
    const clip = this.FAnimClips[Index];
    if (!clip) return;
    const nextAction = this.FMixer.clipAction(clip);
    if (!nextAction) return;
    if (T.LoopRepeat !== undefined && T.LoopOnce !== undefined) {
      nextAction.setLoop(Loop ? T.LoopRepeat : T.LoopOnce, Loop ? Infinity : 1);
      nextAction.clampWhenFinished = !Loop;
    }
    if (this.FCurrentAction && this.FCurrentAction !== nextAction) {
      if (FadeSec > 0 && typeof nextAction.crossFadeFrom === 'function') {
        nextAction.reset().play();
        nextAction.crossFadeFrom(this.FCurrentAction, FadeSec, false);
      } else {
        this.FCurrentAction.stop();
        nextAction.reset().play();
      }
    } else {
      nextAction.reset().play();
    }
    this.FCurrentAction = nextAction;
  end;
end;

procedure TThreeSceneContext.PlayAnimationByName(const ClipName: string; Loop: Boolean;
  FadeSec: Double);
var
  i: Integer;
begin
  for i := 0 to GetAnimationCount - 1 do
  begin
    if SameText(GetAnimationName(i), ClipName) then
    begin
      PlayAnimation(i, Loop, FadeSec);
      Exit;
    end;
  end;
end;

procedure TThreeSceneContext.PauseAnimation(Paused: Boolean);
begin
  FAnimPaused := Paused;
  asm
    if (this.FCurrentAction) this.FCurrentAction.paused = !!Paused;
  end;
end;

procedure TThreeSceneContext.StopAnimation;
begin
  FAnimPaused := False;
  asm
    if (this.FMixer && typeof this.FMixer.stopAllAction === 'function') {
      this.FMixer.stopAllAction();
    }
    this.FCurrentAction = null;
  end;
end;

procedure TThreeSceneContext.SetAnimationSpeed(Speed: Double);
begin
  FAnimSpeed := Speed;
end;

procedure TThreeSceneContext.SeekAnimation(TimeSec: Double);
begin
  if FMixer = nil then Exit;
  asm
    if (typeof this.FMixer.setTime === 'function') {
      this.FMixer.setTime(Math.max(0, TimeSec));
    }
  end;
end;

procedure TThreeSceneContext.EnableTransformControls(OnChanged: TThreeTransformCallback);
var
  Ctx: TThreeSceneContext;
  ModeStr, SpaceStr: string;
begin
  if (FCamera = nil) or (FRenderer = nil) or (FScene = nil) then Exit;
  FOnTransformChange := OnChanged;
  Ctx := Self;
  case FTransformMode of
    ttmRotate: ModeStr := 'rotate';
    ttmScale: ModeStr := 'scale';
  else
    ModeStr := 'translate';
  end;
  if FTransformSpace = ttsLocal then SpaceStr := 'local' else SpaceStr := 'world';

  ThreeLoadAddon('controls/TransformControls.js')._then(
    function(ModVal: JSValue): JSValue
    begin
      if Ctx.FIsDisposed then Exit(nil);
      asm
        if (!ModVal || !ModVal.TransformControls || !Ctx.FCamera || !Ctx.FRenderer || !Ctx.FScene) return null;
        if (Ctx.FTransformControls) {
          if (Ctx.FTransformHelper) Ctx.FScene.remove(Ctx.FTransformHelper);
          if (typeof Ctx.FTransformControls.dispose === 'function') Ctx.FTransformControls.dispose();
        }
        const ctrl = new ModVal.TransformControls(Ctx.FCamera, Ctx.FRenderer.domElement);
        ctrl.setMode(ModeStr);
        ctrl.setSpace(SpaceStr);
        ctrl.addEventListener('dragging-changed', function(ev) {
          if (Ctx.FControls) Ctx.FControls.enabled = !ev.value;
        });
        ctrl.addEventListener('objectChange', function() {
          const obj = ctrl.object;
          if (!obj || !Ctx.FOnTransformChange) return;
          const r2d = 180 / Math.PI;
          const pos = { X: obj.position.x, Y: obj.position.y, Z: obj.position.z };
          const rot = { X: obj.rotation.x * r2d, Y: obj.rotation.y * r2d, Z: obj.rotation.z * r2d };
          const scl = { X: obj.scale.x, Y: obj.scale.y, Z: obj.scale.z };
          Ctx.FOnTransformChange(obj, pos, rot, scl);
        });
        // Three.js r169+ requires adding ctrl.getHelper() instead of ctrl itself
        const helper = (typeof ctrl.getHelper === 'function') ? ctrl.getHelper() : ctrl;
        if (helper && typeof helper.traverse === 'function') {
          helper.traverse(function(n) {
            n.userData = Object.assign({}, n.userData, { bvSystem: true });
          });
        }
        Ctx.FScene.add(helper);
        Ctx.FTransformControls = ctrl;
        Ctx.FTransformHelper = helper;
        if (Ctx.FPendingTransformObj) {
          ctrl.attach(Ctx.FPendingTransformObj);
          Ctx.FPendingTransformObj = null;
        }
      end;
      Result := nil;
    end
  );
end;

procedure TThreeSceneContext.AttachTransform(Obj: JSValue);
begin
  if Obj = nil then
  begin
    DetachTransform;
    Exit;
  end;
  if FTransformControls = nil then
  begin
    FPendingTransformObj := Obj;
    Exit;
  end;
  asm
    if (this.FTransformControls && typeof this.FTransformControls.attach === 'function') {
      this.FTransformControls.attach(Obj);
    }
  end;
end;

procedure TThreeSceneContext.DetachTransform;
begin
  FPendingTransformObj := nil;
  asm
    if (this.FTransformControls && typeof this.FTransformControls.detach === 'function') {
      this.FTransformControls.detach();
    }
  end;
end;

procedure TThreeSceneContext.SetTransformMode(Mode: TThreeTransformMode);
var
  ModeStr: string;
begin
  FTransformMode := Mode;
  case Mode of
    ttmRotate: ModeStr := 'rotate';
    ttmScale: ModeStr := 'scale';
  else
    ModeStr := 'translate';
  end;
  asm
    if (this.FTransformControls && typeof this.FTransformControls.setMode === 'function') {
      this.FTransformControls.setMode(ModeStr);
    }
  end;
end;

procedure TThreeSceneContext.SetTransformSpace(Space: TThreeTransformSpace);
var
  SpaceStr: string;
begin
  FTransformSpace := Space;
  if Space = ttsLocal then SpaceStr := 'local' else SpaceStr := 'world';
  asm
    if (this.FTransformControls && typeof this.FTransformControls.setSpace === 'function') {
      this.FTransformControls.setSpace(SpaceStr);
    }
  end;
end;

procedure TThreeSceneContext.DisableTransformControls;
begin
  DetachTransform;
  asm
    if (this.FScene && this.FTransformHelper) {
      this.FScene.remove(this.FTransformHelper);
    }
    if (this.FTransformControls && typeof this.FTransformControls.dispose === 'function') {
      this.FTransformControls.dispose();
    }
    this.FTransformControls = null;
    this.FTransformHelper = null;
  end;
  FOnTransformChange := nil;
end;

procedure TThreeSceneContext.EnableLabels;
var
  Ctx: TThreeSceneContext;
begin
  FLabelsEnabled := True;
  if FLabelRenderer <> nil then Exit;
  if FIsDisposed or (FContainer = nil) then Exit;
  Ctx := Self;
  ThreeLoadAddon('renderers/CSS2DRenderer.js')._then(
    function(ModVal: JSValue): JSValue
    begin
      if Ctx.FIsDisposed or (not Ctx.FLabelsEnabled) then Exit(nil);
      asm
        if (!ModVal || !ModVal.CSS2DRenderer || !ModVal.CSS2DObject) return null;
        if (Ctx.FLabelRenderer) return null;
        const lr = new ModVal.CSS2DRenderer();
        lr.setSize(Ctx.FWidth, Ctx.FHeight);
        lr.domElement.style.position = 'absolute';
        lr.domElement.style.top = '0';
        lr.domElement.style.left = '0';
        lr.domElement.style.width = '100%';
        lr.domElement.style.height = '100%';
        lr.domElement.style.pointerEvents = 'none';
        lr.domElement.style.overflow = 'hidden';
        lr.domElement.style.zIndex = '2';
        if (Ctx.FContainer) {
          Ctx.FContainer.appendChild(lr.domElement);
        }
        Ctx.FLabelRenderer = lr;
        Ctx.FCSS2DObjectCtor = ModVal.CSS2DObject;
        if (!Ctx.FLabels) Ctx.FLabels = [];
        if (Ctx.FPendingLabels && Ctx.FPendingLabels.length > 0) {
          for (let i = 0; i < Ctx.FPendingLabels.length; i++) {
            const item = Ctx.FPendingLabels[i];
            if (!item || item.removed) continue;
            const lbl = new ModVal.CSS2DObject(item.element);
            lbl.position.set(item.x, item.y, item.z);
            lbl.userData = { bvLabel: true };
            const parent = (item.parent && typeof item.parent.add === 'function') ? item.parent : Ctx.FScene;
            if (parent && typeof parent.add === 'function') parent.add(lbl);
            item.obj = lbl;
            Ctx.FLabels.push(lbl);
          }
          Ctx.FPendingLabels = [];
        }
      end;
      Result := nil;
    end
  );
end;

function TThreeSceneContext.AddLabel(const Text: string; X, Y, Z: Double;
  ParentObj: JSValue; const ClassName: string): JSValue;
var
  Res: JSValue;
  NeedEnable: Boolean;
begin
  Res := nil;
  NeedEnable := False;
  if FIsDisposed or (FScene = nil) then Exit(nil);
  asm
    const el = document.createElement('div');
    el.className = ClassName || 'bv-three-label';
    el.textContent = Text;
    if (this.FCSS2DObjectCtor) {
      const lbl = new this.FCSS2DObjectCtor(el);
      lbl.position.set(X, Y, Z);
      lbl.userData = { bvLabel: true };
      const parent = (ParentObj && typeof ParentObj.add === 'function') ? ParentObj : this.FScene;
      if (parent && typeof parent.add === 'function') parent.add(lbl);
      if (!this.FLabels) this.FLabels = [];
      this.FLabels.push(lbl);
      Res = lbl;
    } else {
      if (!this.FPendingLabels) this.FPendingLabels = [];
      const handle = {
        __bvPendingLabel: true,
        element: el,
        x: X,
        y: Y,
        z: Z,
        parent: ParentObj,
        obj: null,
        removed: false
      };
      this.FPendingLabels.push(handle);
      if (!this.FLabelsEnabled) NeedEnable = true;
      Res = handle;
    }
  end;
  if NeedEnable then
    EnableLabels;
  Result := Res;
end;

procedure TThreeSceneContext.UpdateLabelText(LabelObj: JSValue; const NewText: string);
begin
  if LabelObj = nil then Exit;
  asm
    if (LabelObj.element) {
      LabelObj.element.textContent = NewText;
    }
  end;
end;

procedure TThreeSceneContext.RemoveLabel(LabelObj: JSValue);
begin
  if LabelObj = nil then Exit;
  asm
    let target = LabelObj;
    if (LabelObj.__bvPendingLabel) {
      LabelObj.removed = true;
      if (LabelObj.element && LabelObj.element.parentNode) {
        LabelObj.element.parentNode.removeChild(LabelObj.element);
      }
      target = LabelObj.obj;
    }
    if (target) {
      if (target.parent && typeof target.parent.remove === 'function') {
        target.parent.remove(target);
      }
      if (target.element && target.element.parentNode) {
        target.element.parentNode.removeChild(target.element);
      }
      if (this.FLabels) {
        this.FLabels = this.FLabels.filter(function(item) { return item !== target; });
      }
    }
  end;
end;

procedure TThreeSceneContext.ClearLabels;
begin
  asm
    if (this.FLabels) {
      for (let i = 0; i < this.FLabels.length; i++) {
        const lbl = this.FLabels[i];
        if (!lbl) continue;
        if (lbl.parent && typeof lbl.parent.remove === 'function') {
          lbl.parent.remove(lbl);
        }
        if (lbl.element && lbl.element.parentNode) {
          lbl.element.parentNode.removeChild(lbl.element);
        }
      }
    }
    this.FLabels = [];
    this.FPendingLabels = [];
  end;
end;

procedure TThreeSceneContext.DisableLabels;
begin
  FLabelsEnabled := False;
  ClearLabels;
  asm
    if (this.FLabelRenderer && this.FLabelRenderer.domElement && this.FLabelRenderer.domElement.parentNode) {
      this.FLabelRenderer.domElement.parentNode.removeChild(this.FLabelRenderer.domElement);
    }
    this.FLabelRenderer = null;
    this.FCSS2DObjectCtor = null;
  end;
end;

procedure TThreeSceneContext.EnableBloom(Strength, Radius, Threshold: Double);
var
  T: TJSObject;
  Ctx: TThreeSceneContext;
begin
  FBloomEnabled := True;
  FBloomOpts.Strength := Strength;
  FBloomOpts.Radius := Radius;
  FBloomOpts.Threshold := Threshold;
  if (FComposer <> nil) and (FBloomPass <> nil) then
  begin
    SetBloomParams(Strength, Radius, Threshold);
    Exit;
  end;
  T := ThreeLib;
  if FIsDisposed or (not Assigned(T)) or (FRenderer = nil) or (FScene = nil) or (FCamera = nil) then Exit;
  Ctx := Self;
  asm
    Promise.all([
      import('three/addons/postprocessing/EffectComposer.js'),
      import('three/addons/postprocessing/RenderPass.js'),
      import('three/addons/postprocessing/UnrealBloomPass.js'),
      import('three/addons/postprocessing/OutputPass.js')
    ]).then(function(mods) {
      if (Ctx.FIsDisposed || !Ctx.FBloomEnabled || !Ctx.FRenderer || !Ctx.FScene || !Ctx.FCamera) return;
      if (Ctx.FComposer) return;
      const EffectComposer = mods[0] && mods[0].EffectComposer;
      const RenderPass = mods[1] && mods[1].RenderPass;
      const UnrealBloomPass = mods[2] && mods[2].UnrealBloomPass;
      const OutputPass = mods[3] && mods[3].OutputPass;
      if (!EffectComposer || !RenderPass || !UnrealBloomPass || !OutputPass) return;
      const composer = new EffectComposer(Ctx.FRenderer);
      const renderPass = new RenderPass(Ctx.FScene, Ctx.FCamera);
      const origRender = renderPass.render.bind(renderPass);
      renderPass.render = function(renderer, writeBuffer, readBuffer, deltaTime, maskActive) {
        origRender(renderer, writeBuffer, readBuffer, deltaTime, maskActive);
        if (renderer && renderer.info && renderer.info.render) {
          Ctx.FLastSceneTriangles = renderer.info.render.triangles || 0;
          Ctx.FLastSceneDrawCalls = renderer.info.render.calls || 0;
        }
      };
      const bloomPass = new UnrealBloomPass(
        new T.Vector2(Math.max(Ctx.FWidth, 1), Math.max(Ctx.FHeight, 1)),
        Ctx.FBloomOpts.Strength,
        Ctx.FBloomOpts.Radius,
        Ctx.FBloomOpts.Threshold
      );
      const outputPass = new OutputPass();
      composer.addPass(renderPass);
      composer.addPass(bloomPass);
      composer.addPass(outputPass);
      composer.setSize(Math.max(Ctx.FWidth, 1), Math.max(Ctx.FHeight, 1));
      Ctx.FComposer = composer;
      Ctx.FRenderPass = renderPass;
      Ctx.FBloomPass = bloomPass;
      Ctx.FOutputPass = outputPass;
    }).catch(function(err) {
      console.warn('[blaise-three] Failed to initialize bloom post-processing:', err && err.message ? err.message : err);
    });
  end;
end;

procedure TThreeSceneContext.SetBloomParams(Strength, Radius, Threshold: Double);
begin
  FBloomOpts.Strength := Strength;
  FBloomOpts.Radius := Radius;
  FBloomOpts.Threshold := Threshold;
  asm
    if (this.FBloomPass) {
      this.FBloomPass.strength = Strength;
      this.FBloomPass.radius = Radius;
      this.FBloomPass.threshold = Threshold;
    }
  end;
end;

procedure TThreeSceneContext.DisableBloom;
begin
  FBloomEnabled := False;
  FLastSceneTriangles := 0;
  FLastSceneDrawCalls := 0;
  asm
    if (this.FBloomPass && typeof this.FBloomPass.dispose === 'function') this.FBloomPass.dispose();
    if (this.FOutputPass && typeof this.FOutputPass.dispose === 'function') this.FOutputPass.dispose();
    if (this.FComposer && typeof this.FComposer.dispose === 'function') this.FComposer.dispose();
    this.FComposer = null;
    this.FRenderPass = null;
    this.FBloomPass = null;
    this.FOutputPass = null;
  end;
end;

procedure TThreeSceneContext.StepFrame(Timestamp: Double);
var
  DeltaSec, ElapsedSec: Double;
begin
  if FIsDisposed or (not FRunning) or (FRenderer = nil) or (FScene = nil) or (FCamera = nil) then Exit;
  if FStartTimeMs = 0 then
  begin
    FStartTimeMs := Timestamp;
    FLastTimeMs := Timestamp;
  end;
  DeltaSec := (Timestamp - FLastTimeMs) / 1000.0;
  if DeltaSec < 0 then DeltaSec := 0;
  if DeltaSec > 0.1 then DeltaSec := 0.1;
  ElapsedSec := (Timestamp - FStartTimeMs) / 1000.0;
  FLastTimeMs := Timestamp;

  Inc(FFpsFrames);
  FFpsAccumSec := FFpsAccumSec + DeltaSec;
  if FFpsAccumSec >= 0.5 then
  begin
    FCurrentFps := FFpsFrames / FFpsAccumSec;
    FFpsFrames := 0;
    FFpsAccumSec := 0;
  end;

  if FAutoRotate and (FDemoMesh <> nil) then
  begin
    asm
      this.FDemoMesh.rotation.x += DeltaSec * 0.55;
      this.FDemoMesh.rotation.y += DeltaSec * 0.85;
    end;
  end;

  if (FMixer <> nil) and (not FAnimPaused) then
  begin
    asm
      this.FMixer.update(DeltaSec * this.FAnimSpeed);
    end;
  end;

  if Assigned(FOnFrame) then
    FOnFrame(DeltaSec, ElapsedSec);

  RenderOnce;
  if (not FIsDisposed) and FRunning then
    FRafId := window.requestAnimationFrame(@StepFrame);
end;

procedure TThreeSceneContext.StartLoop(OnFrame: TThreeFrameCallback);
begin
  if FIsDisposed or (FRenderer = nil) then Exit;
  FOnFrame := OnFrame;
  if FRunning then Exit;
  FRunning := True;
  FStartTimeMs := 0;
  FLastTimeMs := 0;
  FRafId := window.requestAnimationFrame(@StepFrame);
end;

procedure TThreeSceneContext.StopLoop;
begin
  FRunning := False;
  asm
    if (this.FRafId && typeof window !== 'undefined' && window.cancelAnimationFrame) {
      window.cancelAnimationFrame(this.FRafId);
    }
  end;
  FRafId := 0;
end;

procedure TThreeSceneContext.RenderOnce;
begin
  if FIsDisposed or (FRenderer = nil) or (FScene = nil) or (FCamera = nil) then Exit;
  asm
    if (this.FControls && typeof this.FControls.update === 'function') {
      this.FControls.update();
    }
    if (this.FBloomEnabled && this.FComposer) {
      this.FComposer.render();
    } else {
      this.FRenderer.render(this.FScene, this.FCamera);
      if (this.FRenderer.info && this.FRenderer.info.render) {
        this.FLastSceneTriangles = this.FRenderer.info.render.triangles || 0;
        this.FLastSceneDrawCalls = this.FRenderer.info.render.calls || 0;
      }
    }
    if (this.FLabelRenderer) {
      this.FLabelRenderer.render(this.FScene, this.FCamera);
    }
  end;
end;

procedure TThreeSceneContext.Resize(AWidth, AHeight: Integer);
begin
  if FIsDisposed or (AWidth <= 0) or (AHeight <= 0) then Exit;
  FWidth := AWidth;
  FHeight := AHeight;
  asm
    if (this.FCamera) {
      const aspect = AWidth / Math.max(AHeight, 1);
      if (this.FCamera.isOrthographicCamera) {
        const half = this.FOrthoFrustumSize / 2;
        this.FCamera.left = -half * aspect;
        this.FCamera.right = half * aspect;
        this.FCamera.top = half;
        this.FCamera.bottom = -half;
      } else {
        this.FCamera.aspect = aspect;
      }
      this.FCamera.updateProjectionMatrix();
    }
    if (this.FRenderer) {
      this.FRenderer.setSize(AWidth, AHeight);
    }
    if (this.FComposer && typeof this.FComposer.setSize === 'function') {
      this.FComposer.setSize(AWidth, AHeight);
    }
    if (this.FBloomPass && typeof this.FBloomPass.setSize === 'function') {
      this.FBloomPass.setSize(AWidth, AHeight);
    }
    if (this.FLabelRenderer && typeof this.FLabelRenderer.setSize === 'function') {
      this.FLabelRenderer.setSize(AWidth, AHeight);
    }
  end;
end;

function TThreeSceneContext.CaptureScreenshot(const MimeType: string): string;
var
  DataUrl: string;
begin
  DataUrl := '';
  if FIsDisposed or (FRenderer = nil) then Exit('');
  RenderOnce;
  asm
    try {
      if (this.FRenderer.domElement && typeof this.FRenderer.domElement.toDataURL === 'function') {
        DataUrl = this.FRenderer.domElement.toDataURL(MimeType || 'image/png');
      }
    } catch (e) {
      DataUrl = '';
    }
  end;
  Result := DataUrl;
end;

function TThreeSceneContext.DownloadScreenshot(const FileName, MimeType: string): Boolean;
var
  DataUrl, SafeName: string;
begin
  DataUrl := CaptureScreenshot(MimeType);
  if DataUrl = '' then Exit(False);
  SafeName := Trim(FileName);
  if SafeName = '' then SafeName := 'scene.png';
  asm
    const a = document.createElement('a');
    a.href = DataUrl;
    a.download = SafeName;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
  end;
  Result := True;
end;

function TThreeSceneContext.GetStats: TThreeStats;
begin
  Result.Fps := FCurrentFps;
  Result.Triangles := 0;
  Result.DrawCalls := 0;
  Result.Geometries := 0;
  Result.Textures := 0;
  if FIsDisposed or (FRenderer = nil) then Exit;
  asm
    const info = this.FRenderer.info;
    if (info) {
      if (this.FBloomEnabled && this.FComposer && (this.FLastSceneTriangles > 0 || this.FLastSceneDrawCalls > 0)) {
        Result.Triangles = this.FLastSceneTriangles;
        Result.DrawCalls = this.FLastSceneDrawCalls;
      } else if (info.render) {
        Result.Triangles = info.render.triangles || 0;
        Result.DrawCalls = info.render.calls || 0;
      }
      if (info.memory) {
        Result.Geometries = info.memory.geometries || 0;
        Result.Textures = info.memory.textures || 0;
      }
    }
  end;
end;

procedure TThreeSceneContext.Dispose;
var
  DisposeFn: procedure(Obj: JSValue);
begin
  if FIsDisposed then Exit;
  FIsDisposed := True;
  StopLoop;
  DisablePicking;
  DisableTransformControls;
  DisableBloom;
  ClearDeclarativeScene;
  DisableLabels;
  StopAnimation;
  ClearEnvironment;
  FMixer := nil;
  FAnimClips := nil;
  DisposeFn := @ThreeDisposeObject;
  asm
    if (this.FResizeObserver && typeof this.FResizeObserver.disconnect === 'function') {
      this.FResizeObserver.disconnect();
    }
    this.FResizeObserver = null;
    if (this.FControls && typeof this.FControls.dispose === 'function') {
      this.FControls.dispose();
    }
    this.FControls = null;
    if (this.FScene) {
      DisposeFn(this.FScene);
    }
    if (this.FRenderer) {
      if (typeof this.FRenderer.dispose === 'function') this.FRenderer.dispose();
      if (this.FRenderer.domElement && this.FRenderer.domElement.parentNode) {
        this.FRenderer.domElement.parentNode.removeChild(this.FRenderer.domElement);
      }
    }
    this.FScene = null;
    this.FCamera = null;
    this.FRenderer = null;
    this.FGridHelper = null;
    this.FAxesHelper = null;
    this.FShadowFloor = null;
    this.FDemoMesh = null;
    this.FIsReady = false;
  end;
end;

{$POP}

end.
