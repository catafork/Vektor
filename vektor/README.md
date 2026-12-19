# Vektor

Offline-first smartphone app for interactive 3D physics and 2D math simulations.
Dark scientific workbench UI (Linear / Desmos dark mode), no AI clichés, no
onboarding carousel — opens straight into the interactive workbench.

## Stack (Teammate 3 — app shell)

- `lib/main.dart` — `ChangeNotifierProvider(create: (_) => VektorController()..initialize())` with `VektorTheme.darkTheme`, home = `WorkbenchScreen`
- `lib/theme/vektor_theme.dart` — dark theme, #0A0B0E / #111318 / #1F242D / #F3F4F6 / #9CA3AF, accents Amber #F59E0B (3D) / Cobalt #3B82F6 (2D) / Emerald #10B981 (offline)
- `lib/state/vektor_controller.dart` — ChangeNotifier: currentResult, history (SharedPreferences JSON, last 20), isProcessing, statusMessage, errorMessage, engineStatusLabel; submitText / submitImage / live slider updaters / loadFromHistory / clearError
- `lib/screens/workbench_screen.dart` — empty state with 4 demo preset chips, canvas stage (~38% screen, 16:11), metrics strip, segmented What-If Lab / Step-by-Step toggle, pinned PromptComposer
- `lib/widgets/{header_bar,prompt_composer,what_if_controls,steps_panel,history_drawer}.dart`

## Integrates with

- Teammate 1: `lib/models/vektor_models.dart`, `lib/services/ocr_service.dart`, `lib/services/edge_llm_service.dart`, `lib/solver/math_physics_solver.dart`
- Teammate 2: `lib/engines/projectile_3d_canvas.dart` (`Projectile3DCanvas`), `lib/engines/math_2d_canvas.dart` (`Math2DCanvas` with `onEvalXChanged`)

> ⚠️ Development note: while Teammate 1 & 2 deliver their modules in parallel,
> their files exist as clearly-marked **stubs** at the exact import paths above
> so the shell compiles and runs as a demo. Replace the stubs with the real
> solver logic and canvas painters on merge.

## Android permissions

`android/app/src/main/AndroidManifest.xml` declares:
- `android.permission.CAMERA` — photo capture for OCR
- `android.permission.READ_MEDIA_IMAGES` — gallery picker (Android 13+)

iOS: `ios/Runner/Info.plist` sets `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription`.

## Run

```sh
flutter pub get
flutter analyze        # expect zero errors
flutter run
```

Works 100% offline (Airplane Mode): no `google_fonts`, all packages are pure
Dart/Flutter; the 1B LLM and OCR run on-device via Teammate 1's services.
