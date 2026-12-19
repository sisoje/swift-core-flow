# CoreFlow maintainer context

CoreFlow is one Swift package with one macro-plugin target and one library
product for apps, plus `CoreFlowUITestHost` for test-only host apps and
`CoreFlowUITesting` for UI-test bundles. It ships independent Swift macros alongside runtime utilities and
test support; consumers add one dependency and receive the whole package.

## Session contract

### Package identity and supported toolchain

Consumer dependency:

```swift
.package(url: "https://github.com/sisoje/swift-core-flow.git", from: "1.0.0")
.product(name: "CoreFlow", package: "swift-core-flow")
// test-only host apps: HostApp, uiTestLog
.product(name: "CoreFlowUITestHost", package: "swift-core-flow")
// UI-test bundles: launch, logElement, the XCUI helpers
.product(name: "CoreFlowUITesting", package: "swift-core-flow")
```

The `package:` argument is the URL-derived SwiftPM identity `swift-core-flow`,
not the manifest's declared name `CoreFlow`. This exact pair was verified with a
real scratch-package resolution; SwiftPM selected CoreFlow 1.0.2 and swift-syntax
603.0.2. The old `package: "CoreFlow"` spelling fails with
`unknown package 'CoreFlow'` and names `swift-core-flow` as valid.

The package targets Swift 6.4 (`swift-tools-version: 6.4`, Xcode 27) in Swift 6 language
mode with strict concurrency. It supports swift-syntax
`600.0.0..<700.0.0`; the APIs used here are stable across the Swift 6.x line.

### Commands

- Build and test: `swift build && swift test` (every suite, on macOS;
  `--enable-code-coverage` reports `CoreFlowMacros` only)
- Format source, tests, and the hosted project:
  `swiftformat Sources Tests CoreFlowHosted` (nicklockwood's swiftformat,
  default rules — the committed tree is clean under it; Apple's
  `swift format` is NOT the formatter and rewrites ~30 clean files)
- Unit and UI tests on a destination: `sh test.sh [destination]`, default the
  iPhone 18 Pro simulator, into `CoreFlow.xcresult`, and CoreFlow's coverage
  into `CoreFlow.lcov` (see `Hosted scenarios`). macOS clicks
  on the real desktop; once per machine,
  `sudo automationmodetool enable-automationmode-without-authentication`
- Regenerate the hosted project: `sh CoreFlowHosted/generate.sh`

### Documentation and verification rules

- `AGENTS.md` is self-sufficient agent context and maintainer specification. A
  session reading only this file must know every rule, verified fact, and rejected
  design required to change the package safely.
- `README.md` is the public per-macro reference. Its introduction links the
  SwiftUI Data Flow Masterclass published on Medium: nodes, waves, boundary
  events, the shell/core split, and execution-log testing, taught macro-free as
  a manual two-view split. The macros mechanize that same split—one conceptual
  story with different vehicles.
- Documentation states facts and current decisions, not removal chronology.
  Compress without losing qualifications; keep references at the bottom; do not
  name an API before its chapter introduces it.
- Macro-expansion snapshots prove emitted syntax only. Claims about type
  checking, overload resolution, synthesized initialization, isolation, runtime
  behavior, or SDK interfaces require real compilation or execution against the
  package and pinned toolchain.
- Expansion tests are whitespace-sensitive. When generated output changes,
  compare the displayed code and `assertMacroExpansion` expectation with the
  actual expansion rather than hand-correcting plausible syntax.
- Every intermediate documentation commit must leave this file fact-complete.
  Move a fact by deleting its old text and adding its new home in the same
  commit. Duplication is temporarily acceptable; an information gap is not.

## Repository map

`skill/SKILL.md` is the agent skill for adopting the library inside the
hypermodular method (sisoje/hypermodular, the `data-coupling` skill is
the doctrine it mechanizes). It is read verbatim by agents, so it is
kept in step with the README and written plainly, no em dashes, no
restating what Apple's docs already say. `skill/comprehension-prompt.md`
is its cold-read test: hand it to a model that has not read the skill
and fix every sentence it misreads.

Two things the skill says of an adopter's project are measured outside
the package's own suite (2026-12-10, Xcode 27.3, Swift 6.4.4).
`TestScenario` carries no isolation keyword: a project whose host app
has `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and whose UI-test bundle
has none compiled a plain `enum TestScenario: Codable` from a `Shared/`
folder into both, and its UI test passed in the iPhone 18 Pro simulator.
`String(describing:)` gives a struct with its fields,
`Address(street: "Main 1", city: "Oslo")`, a `@Model` instance as its
module and type name alone, `DescribeProbe.Book`, and a tuple that holds
one as `(DescribeProbe.Book, true)`, so a model's log entry has no field
to assert.

### Package targets

| Target | Kind | Contents |
|---|---|---|
| `CoreFlowMacros` | macro plugin | every macro's implementation, one `@main` `CompilerPlugin` listing all of them. One file per macro (`FlowableMacro.swift`, `ShellMacro.swift`, `CapabilityMacro.swift`, `PickMacro.swift`, `TestSupportMacros.swift` — that one holds `@TestState` + `@TestAction` — `TestFocusStateMacro.swift` — `@TestFocusState` + `@TestAccessibilityFocusState`, one shared expansion — `TestEnvironmentMacro.swift`, `UnstructuredTaskMacro.swift`, `FlowUpMacro.swift`, and `LazyQueriesMacro.swift` — entry, type rule and renderer in the one file), plus shared stored-property collection + rendering (`StoredProperty.swift`, `MemberMacroEntry.swift`, `FieldRendering.swift`, `FlowableRendering.swift`) that `@Flowable` builds on and `@Shell` reuses (`ShellRendering.swift`), the collection alone being what `@LazyQueries` takes, and TuplePicker's own parsing (`KeyPathPick.swift`, `TuplePickerSupport.swift`) |
| `CoreFlow` | library | every macro's public attribute/expression declaration, one file per macro (`Flowable.swift`, `Shell.swift`, `Capability.swift`, `TuplePicker.swift`, the `TestSupport/` directory — `TestLog.swift` (`testLog`, `TestLog`), `TestState.swift`, `TestAction.swift`, `TestFocusState.swift`, `TestAccessibilityFocusState.swift`, `TestEnvironment.swift` — `UnstructuredTask.swift` — `@UnstructuredTask` plus its runtime `_TaskStorage`/`_CancellableTask` — and `FlowUp.swift` — `@FlowUp` plus its runtime `_FlowUpClosure`/`_FlowUpID` and the `onFlow`/`collectFlow` View extensions), plus the non-macro additions: `QueryResult.swift` (`@Query`'s drop-in stand-in on `Core`, see the `@Shell` notes), `QueryView.swift` (the live `@Query` → `QueryResult` shell: public `QueryView`, whose one input is a `LazyQuery`; see the `QueryResult` section), `MemoView.swift` (public `MemoView`, a value memoized by caller-listed dependencies, over the internal `Memo` class; `QueryView` is built on it; see `MemoView`), `LazyQuery.swift` (public `LazyQuery`, the dependencies and the deferred query a service member answers, or a result, opaque; its two public statics, `query`, which makes such a member from a query expression, and `result`, which makes a fixed result; and the `@LazyQueries` attribute declaration, the macro that writes a service of such members; see `LazyQuery` and `@LazyQueries` under the `QueryResult` section), and the `Experimental/` directory — kept apart on purpose: `Reflector.swift` (uninitialized-memory reflection, the one implementation-dependent technique; pairs with `@Flowable`, see below) and `SectionedResults+Mock.swift` (`SectionedResults.mock(_:sectionBy:sortBy:)`, a genuine value of Apple's sealed type from a throwaway container and the public `ResultsObserver`; see the `QueryResult` section) |
| `CoreFlowUITestHost` | library, test-only host apps | `HostApp.swift`: `HostApp<Scenario: Decodable & View>`, an `App` whose one window shows the scenario decoded from the launch environment under `uiTestLog`, nothing without a payload; the host's `main.swift` is `HostApp<MyScenario>.main()`, since a generic type cannot be `@main`. `View+UITestLog.swift`: `View.uiTestLog()`, the sink's UI-test end (design record under `Hosted scenarios`). Imports `CoreFlow`, `CoreFlowUITestShared` and SwiftUI, never XCTest, so the host app links it like any library. Consumer: `CoreFlowHosted/HostApp` |
| `CoreFlowUITestShared` | target, no product | `UITestNames.swift` and `JsonUtils.swift`, `package` access: the environment variable, the log element's identifier, and JSON encode/decode — the agreement between the host and its tests, which both products depend on and no consumer can import |
| `CoreFlowUITesting` | library, UI-test bundles only | `XCUIApplication+Launch.swift`: `launch(_ payload:)`, the test's launcher. `XCUIElement+Log.swift`: `XCUIApplication.logElement` (any type) and `XCUIElement.logNames`/`logValues`. `XCUIElement+Platforms.swift`, one spelling for every destination, chosen at compile time: `valueOrLabel` (a `Text`'s content: `label` on UIKit, `value` on macOS, where a text's label is empty), `tapOrClick()` (on macOS a click at the element's centre, since `click()` missed a button; `click()` on Catalyst; `tap()` on iOS and visionOS; on tvOS it fails the test, tvOS input is `XCUIRemote`), `XCUIApplication.switchOrCheckBox(_:)` (a `Toggle`'s control: a checkbox on macOS, one switch on visionOS, elsewhere the switch inside the labeled switch element), and `XCUICoordinate.pressOrClick(forDuration:thenDragTo:)` (the drag under the same split, absent on tvOS: `XCUICoordinate` is not declared there). `XCUIElement+Wait.swift`: `waitUntil(_:equals:timeout:)` (reads the property back to back until it matches, no interval — NOT named `wait(for:toEqual:timeout:)`: XCUIAutomation ships a method with that exact signature, which shadowed the package's, so the tests had been running Apple's; Apple's and `waitForExistence(timeout:)` sit ~1.03–1.06 s before their first check even when the condition already holds (timeline-probed), 63 waits in the suite. With `waitUntil` for every wait, existence included (`waitUntil(\.exists, equals: true, …)`), a 10-test sample on Catalyst went from 80 s to 44 s — `FocusBinding` 11.6 → 4.0 s, `MemoView` 9.1 → 3.9 s, 2026-09-30). Imports XCTest, so it is its own product, and `CoreFlowUITestShared`. Consumer: `CoreFlowHosted/UITests` |
| `CoreFlowExpansionTests` | test (XCTest) | every `assertMacroExpansion` snapshot and diagnostic, one file per macro (`FlowableExpansionTests`, `ShellExpansionTests`, `CapabilityExpansionTests`, `PickExpansionTests`, `TestStateExpansionTests`, `TestActionExpansionTests`, `TestFocusStateExpansionTests`, `TestAccessibilityFocusStateExpansionTests`, `TestEnvironmentExpansionTests`, `UnstructuredTaskExpansionTests`, `FlowUpExpansionTests`, `LazyQueriesExpansionTests`); depends on `CoreFlowMacros` + `SwiftSyntaxMacrosTestSupport`, never on the product |
| `CoreFlowTests` | test (XCTest + swift-testing, same target) | every compiled/runtime suite, one file per API, against the product only (`FlowableTests`, `ShellTests`, `CapabilityTests`, `QueryResultTests`, `QueryViewTests`, `LazyQueryTests`, `MemoViewTests`, `SectionedResultsMockTests`, `TestStateTests`, `TestActionTests`, `TestEnvironmentTests`, `UnstructuredTaskTests`, `FlowUpTests`, `PickTests`, `ReflectorTests`) |

Public machinery that only macro expansions name — `_TaskStorage`,
`_CancellableTask`, `_FlowUpClosure`, `_FlowUpCaller`, `_FlowUpID` — is `_`-prefixed, Apple's
convention for public-but-not-API: expansions land in the consumer's module,
so the types must be public, but the README never names them and user code
never should. `TestLog` is the exception: hand-written `@TestLog` is API.

Per-macro target/product sets were considered and rejected. Their ceremony is
not worth dependency granularity no consumer needs. Adding a macro means adding
files and registrations inside the existing target pair, not adding products or
targets. The two other products exist for process boundaries, the only
reason a product is split off: `CoreFlowUITestHost` holds what a test-only
host app runs, which a shipping app must not contain; `CoreFlowUITesting`
imports XCTest, which no app can link. What the two agree on, the names and
the JSON, is `CoreFlowUITestShared`, a target without a product: both depend
on it, neither on the other, and no consumer can import it.

### Shared implementation and adding a macro

To add `Foo`:

1. Add `FooMacro.swift` to `CoreFlowMacros` with the appropriate macro role.
2. Register the implementation in `Plugin.swift`'s `providingMacros`.
3. Add `Foo.swift` to `CoreFlow` with the public `@attached` or `@freestanding`
   declaration pointing to
   `#externalMacro(module: "CoreFlowMacros", type: "FooMacro")`.
4. Add expansion, diagnostic, and real-compiled tests as the feature requires.

Macros derived from stored properties must use `validatedProperties` in
`MemberMacroEntry.swift`, the `StoredProperty` model, and the shared renderers
rather than re-deriving collection rules. `@Flowable` owns
`FlowableRendering.swift`; `@Shell` reuses that collection through
`ShellRendering.swift`. `@LazyQueries` takes the collection through
`validatedProperties` and renders in its own file: every member it accepts
is lifted, so none of `@Flowable`'s field renderers applies.

`StoredProperty` deliberately carries two channels:

- parsed fields—`name`, `type`, `defaultValue`, `wrapperName`, `isLet`, and
  `isPrivate`—for `@Flowable` initialization/typealias rendering and `@Shell`'s
  substituted rows;
- raw `varDecl` and `binding` syntax for `@Shell`'s verbatim-copy path.

Never rebuild a verbatim declaration from parsed pieces. Copies re-render the
host's syntax so attribute arguments, defaults, observers, and unknown wrapper
spellings survive unchanged.

Everything generated for a `@Flowable` type comes from its one attribute. There
is deliberately no second macro for `makeFlow(_:)`/`InFlow`, and no initializer
taking the whole tuple; `makeFlow(_:)` is a static factory. A future tuple-input
feature should build on `renderMakeFlowFactory`, which already owns
tuple-versus-bare-type collapse.

A macro combining outputs from existing macros must collect stored properties
once and call the shared renderers directly. Do not implement a composite macro
by stacking existing attributes: stacking works only while generated member sets
do not collide, and it repeats collection and diagnostics for the same fields.

### Hosted scenarios: `CoreFlowHosted`

`CoreFlowHosted` is the package's own Xcode project for claims that need a
live SwiftUI host: `CoreFlowHosted.xcodeproj` is COMMITTED (one file,
`project.xcproj`, the JSON format; Xcode 27.0+ opens it) and `generate.sh`
rewrites it from nothing with the `xcodeproj` tool of Xcode 27.2 beta 3+
(beta 2's has no `init`, probed on CI image 20261012, which is why the file
is committed rather than generated there; the script's last line makes the
ids predictable, so a regeneration is byte-identical — Xcode writes product
ids back whenever it saves the project, so regenerate after it had the
project open). The source folders are synchronized
with disk, so a new file needs no project change. No scheme file: the root
`test.sh` runs the UI-test target's auto-created scheme, which builds the
app as its dependency (the app's own carries no test bundle), on the
destination in `$1`, default `platform=iOS Simulator,name=iPhone 18 Pro`
(`platform=macOS`, `platform=macOS,variant=Mac Catalyst`, `platform=visionOS
Simulator,name=Apple Vision Pro`; one project, `SDKROOT auto` and
`SUPPORTED_PLATFORMS`), after the package's `CoreFlow-Package` scheme on the
same destination with `-skip-testing:CoreFlowExpansionTests` (the snapshots
exist for macOS only), both bundles merged into `CoreFlow.xcresult`. Not on
Mac Catalyst, build-only on CI: there the package scheme compiles
`CoreFlowMacros` for macabi too and fails on the macOS-only prebuilt
swift-syntax (`Unable to resolve module dependency: 'SwiftDiagnostics'`);
prebuilts cannot be turned off on 27.2; retry on each Xcode update —
`HostApp/` (`main.swift`, one line, `HostApp<TestScenario>.main()`,
`CoreFlowUITestHost`'s `App`; `Models.swift`;
and `TestScenario+View.swift`, the switch) with `HostApp/Scenarios/`, one
scenario file per claim, each ending in its `#Preview`; `Shared/` — compiled
into BOTH targets — holding `TestScenario.swift`, the enum, the one thing the
app and the tests share; and `UITests/` (one
`XCTestCase` per scenario, each importing `CoreFlowUITesting` and starting
with `XCUIApplication.launch(TestScenario.name)` — the enum named, since the
parameter is `some Encodable` — then reading `app.logElement.logValues` and
`app.logElement.waitUntil(\.label, …)`, the product's API, nothing
hosted-private). ALL scenarios live in the host app, none
in the package: they are preview views that double as test hosts, and the
package stays free of scenario code. Generators before: xcodegen until
2026-10-04 (no JSON-format support), Tuist under mise until 2026-10-19;
Xcode's own tool needs nothing installed. The hosted tests run on native macOS on CI, locally on any
destination. CI (`.github/workflows/ci.yml`, label
`xcode-27`, no `xcode-select`): job `package` runs `swift test
--enable-code-coverage`, the codecov folder kept as an artifact; job `build`
compiles the package for every platform (`swift build --triple
arm64-apple-<platform>`: `macos`, `ios`, `ios-simulator`, `ios-macabi`,
`tvos`, `watchos`, `visionos`; no SDK flag needed, prebuilt swift-syntax,
seconds) — on tvOS `CoreFlowUITesting` has no `pressOrClick`
(`XCUICoordinate` does not exist there) and `tapOrClick()` fails the test
("tvOS has no tap"), since tvOS input is `XCUIRemote`; job `hosted`
runs `test.sh platform=macOS` after one step allowing UI automation (`sudo
automationmodetool enable-automationmode-without-authentication`), keeps
`CoreFlow.xcresult` as an artifact, after failures too, and uploads
`CoreFlow.lcov` to Codecov (`CODECOV_TOKEN` secret; the only upload, and
already `Sources/CoreFlow` only, so no flag and no `codecov.yml` — the
README badge is the plain project one); 45-minute timeout (run 39572117554's visionOS entry was killed at 30 min,
and GitHub keeps no log of a timed-out job). Run 39565787952, 23 green on each: the test step took
118 s on macOS, 129 s on Catalyst, 481 s on iOS, 1151 s on visionOS (733 s
of tests after the boot). One iOS flake on record: run 39758365121's first
attempt failed `ViewModifierCoreUITests` inside `launch()`, at the terminate
of the app instance the previous test left (`Failed to terminate
com.coreflow.hosted.CoreFlowHostApp:<pid>: … :0`, 67 s), on an attempt where
the 23 tests took 440 s against 268–290 s; the re-run was green, none of the
eight earlier iOS jobs has the line, and the terminate itself took about 2 s
in every other launch. A known XCUITest relaunch race on slow simulators;
`-retry-tests-on-failure -test-iterations 2` is the usual answer, not applied.
`actions/cache` keeps the package and build jobs' `.build` (`spm-…`, `build-<platform>-…`) and the hosted job's
`~/Library/Developer/Xcode/DerivedData`, keyed on the package inputs
(`Package.swift`, `Package.resolved`, `Sources/**/*.swift`) with a per-entry
prefix fallback: an entry is saved only when its key misses, so the snapshot
is refreshed when the package changes and a hosted-only commit rebuilds the
hosted targets alone. A snapshot was measured worth about a third of the
hosted build (49 s saving it, 33 s restoring it, run 36731469547).
What Catalyst needs, each probed: `SUPPORTS_MACCATALYST: YES`;
`MACOSX_DEPLOYMENT_TARGET: "27.0"` (unset it follows the SDK — "My Mac's macOS
27.0.1 doesn't match CoreFlowHostUITests's macOS 27.2 deployment target");
`ENABLE_HARDENED_RUNTIME: NO` (with it the runner refuses the test bundle:
`code signature … not valid for use in process: mapping process and mapped
file (non-platform)`); and ad-hoc signing, `CODE_SIGN_IDENTITY: "-"` on EACH
TARGET — unsigned (`CODE_SIGNING_ALLOWED: NO`, fine on the simulator) the
runner is killed, "Test crashed with signal kill before establishing
connection", and set at project level xcodegen's target preset overrides it
("Signing for "CoreFlowHostApp" requires a development team"). The tests
call `tapOrClick()` (and `pressOrClick(forDuration:thenDragTo:)` for the one
drag), two wrappers in the `CoreFlowUITesting` product chosen at compile time
by `#if targetEnvironment(macCatalyst)`, because no one call works on both
destinations, each probed: on Catalyst `tap()` and
`press(forDuration:thenDragTo:)` compile and do nothing — "Synthesize event"
takes 5 s and no event arrives — while `click()` works; on an iPhone
simulator `click()` compiles (iOS 15+) and fails at run time, "Pointer events
are not supported for this device". With the wrappers `TestState` and
`GestureState` pass on both (Catalyst and the iPhone 17 simulator,
2026-09-30). macOS must allow UI automation or every
click times out the same way. No scenario source or pinned log changed; the tests changed only
`tap()` → `tapOrClick()`. One behaviour DIFFERS on Catalyst, probed: a removed view's storage is
released when the app handles its NEXT event, not when the view leaves — after
`hide`, `UnstructuredTaskScenario`'s `_TaskStorage` box stayed alive 30 s in an
idle test (no `cancelled`), and one pointer move released it at once (log still
`work, showWorker` 3 s after the hide, `cancelled` right after a `hover()`).
Consistent with AppKit draining its autorelease pool once per event-loop pass;
not proven to be that pool. So `testHidingTheHostCancelsItsTask` presses `hide` a
SECOND time: that event releases the box, and the pinned log is `work task,
showWorker false, cancelled work, showWorker false` — `cancelled` lands before
the second press's own write, identically on Catalyst (4 of 4 runs) and on the
iPhone 17 simulator, so one log serves both. For a Catalyst user the
teardown cancel lands on the next mouse or key event. Verified locally on
Catalyst (Xcode 27.2, macOS 27.0.1): all 23 tests, in batches, never as one
run. On CI (2026-09-30) the Catalyst suite is green except for ONE unresolved
intermittent failure, `GestureStateUITests`: on the runner the synthesized drag
is DISCARDED WHOLE — `resets` stays 0, the log empty, the other 22 tests green
— in about one runner run in three (for example 36727847306), with no code
change that explains it. The failing run shows the same XCUITest steps as
locally, the box on screen, and nothing arriving in the app; a second drag
6 s later in the same instance does nothing either, so that instance ignores
drags while every click in the other tests lands. Not reproducible locally.
Ruled out, each probed green: CPU load, a very fast drag, the main thread
stalled mid-drag, the app deactivated, running right after
`FocusBindingUITests`, and another app's window over the box. Untested
suspicion: a window above the app that activation does not dislodge on the
runner (the keystroke in `FocusBindingUITests` is the first from XCUITest's
virtual keyboard on a fresh VM; macOS's Keyboard Setup Assistant opens
mid-screen for an unidentified keyboard). A probe that starts another app must use
`activate()` on an app that is NOT running: `launch()` on TextEdit tried to
terminate the user's open TextEdit (macOS refused).

Runner speed swings by about 50% between runs: the package job's unchanged
`swift test` step took 22–46 s. Compare a hosted run only against its own
package-job time. At the fast end the hosted job is about 160 s (build about
42 s, tests about 105 s; 183 s before `waitUntil`); the last simulator runs on
the same image took 60–103 s to boot and 503–855 s to test. Each suite builds
and tests in one `xcodebuild test`: split, or run from the `.xctestrun`, was not
measurably different on the runner, and coverage is decided at build time.
The merged form prints `Resolve Package Graph` at every test's app launch
(the scheme computes the launch parameters through the project; the
`.xctestrun` form does not): a cached load, no measurable cost.
The same pinned logs pass on all three destinations (run 39565787952),
AppKit- and UIKit-backed alike.

What the simulator costs on the runner, measured: cold boot
~160 s, and it cannot overlap the build — started in the background it made
`xcodebuild` block on CoreSimulator until the boot finished (208–230 s, twice)
and slowed the derived-data restore from 3–7 s to 113 s and `brew install
xcodegen` from 9 s to 119 s (runs 38–41, 2026-09-15). Caching the booted
device's `CoreSimulator/Devices/<udid>/data` (runs 37–43) was a 1.1 GB entry,
20–37 s to restore, the boot over it still 134 s: the cold cost is
CoreSimulator's first use on a fresh VM, not first-boot indexing. A device
booted BY NAME broke when the label's image changed (run 35533736675,
2026-09-20, exit 148 `Invalid device or device pair` for "iPhone 17 Pro"); a
job that creates its own (`simctl create`) and moves a cached booted device's
`data` into it worked locally (boot 21 s cold, 2 s over moved data, 407 MB),
and on the runner a cache hit took 24 s to restore plus 48 s to boot against
60–103 s cold: no gain. Earlier simulator timings: build 232 s cold
/ 95 s on a derived-data cache hit, 17 tests ~190–220 s. Building with
`-sdk iphonesimulator` and no `-destination`, to skip the destination lookup
that stalls, was tried locally and fails: `-sdk` applies to every target, so
the macro plugin is built for the simulator SDK and swiftc reports
"external macro implementation type … produced malformed response" at every
`@FlowUp`; it also builds fat (`arm64-x86_64`). `-destination` is what lets
the macro host build for macOS. Do not retry. The package REQUIRES Swift 6.4: verified on the
`macos-latest` image (Xcode 26.6, Swift 6.3.3), the package builds but
every direct construction fails — `'StatefulCard.Core' initializer is
inaccessible due to 'private' protection level` in `ShellTests`, and
`'QueryViewSortScenario' initializer is inaccessible …` in the host app —
because on 6.3 a private defaulted stored property (a `@TestState`'s own
private peers, `@Environment private`, …) still makes the synthesized
memberwise init private, whereas 6.4 excludes such properties and keeps the
init internal. `@Shell`'s no-generated-init design and every `Core(…)`/
scenario construction rest on the 6.4 rule — the same rule the 27 SDK's own
`@State` macro needs (its expansion is an init-accessor peer too, dumped
with `-dump-macro-expansions`), so `swift-tools-version: 6.4` states the
requirement at resolution time. A generated `Core` init plus hand-written
scenario inits was built green and rejected. Do not try to run on Xcode 26.
No SDK guards: the package requires Xcode 27, whose SDKs have
`SectionedResults`; the `#if canImport(SwiftData, _version: 180)` guards
that once let the beta-4 runner (Swift 6.4, SDK 26A5388f without the type)
build were removed once Xcode 27 shipped. As of 2026-09-14 the label ships beta 6, whose SDK has
`SectionedResults` and whose `.equatable()` skips — `package` green there,
`hosted` 8/8 on 2026-09-14 (run 34835172613) with the since-replaced gated
log design — see the log paragraph below for the beta-6 flake record. Locally verified on the
iPhone 17 Pro simulator, Xcode 27.0 release (27A266a, runtime 24A434) and
earlier the 27A5252f beta — 8/8, zero skips. Coverage: `-enableCodeCoverage YES` on both
`test.sh` runs; `test.sh` reads it from Xcode's own `Coverage.profdata`
with `llvm-cov`, `-sources Sources/CoreFlow`, into `CoreFlow.lcov`,
Codecov's input (every `DerivedData/*/Build/ProfileData` wiped first, so
the two left are the runs' own; the package and the project build in
separate folders) — never from the xcresult, whose package-product rows
(`CoreFlow`, `CoreFlowUITesting`, `CoreFlowUITestHost`) are INTERMITTENT on
Xcode 27.2 (probed 2026-10-04, nine runs; on 2026-10-22 one run lacked
`CoreFlow` alone; a CI bundle listed `CoreFlowUITestHost` with 0 source
files): the app and test-bundle rows never fail, each package row comes and
goes at random, and a run that lost one has no files of that product in its
archive. Not collection or flushing — the package is linked statically, the
profdata of kept runs had every `Sources/CoreFlow` file (a failing run's
own not caught yet), and a file list comes from the binary's
`__llvm_covmap`, not from runtime data — but Xcode's profdata →
xccovarchive attribution of a static package's files. Same with the
xcodegen project, through the workspace, and with `DEAD_CODE_STRIPPING=NO`;
listing targets explicitly is worse (the package alone gives an empty
report, all four listed lost `CoreFlow` in 3 of 3 runs). Others since
Xcode 16: Apple forums 806951 (FB13204866), 133517 (FB7724987), a known
issue. Two facts the script rests on: `llvm-cov` IGNORES a `-sources` path
matching no compiled file and exports the whole binary (probed), hence the
guard failing on any `SF:` outside `Sources/CoreFlow/`; and every
`CoreFlowTests`/`CoreFlowHostApp` binary in the runs' `Products` is passed
— locally one per destination tested — a function present in two is loaded
once (no `#if` in `Sources/CoreFlow`), a platform-only one would read as
zero from the other platform's run. So does a function a later commit removed:
a binary that an earlier run left in another destination's `Products` is
passed too. Seen 2026-11-17 with two October macOS binaries beside the day's
simulator ones: `QueryView.swift` read 77 lines with 31 missed, and 46 lines
with none missed from the two simulator binaries alone (`llvm-cov report`
given those objects). Verified 2026-11-16 on the iPhone 18
Pro simulator: exactly the 10 code files (the other 8 are macro
declarations), 25 UI tests green.

Every boundary event is log evidence, the package's own way: `@TestState`
writes log themselves, and `QueryViewSortScenario.build(_:)` logs `("query",
order)` through `@TestLog` from inside the query expression — at render
time. Render-time events shape the log, pure SwiftUI by rule:
`UITestLog`, the `ViewModifier` behind
`View.uiTestLog()` (`CoreFlowUITestHost`), holds the log in an `@Observable`
`Store` CLASS kept in its own `@State` and never reads the items itself; a
`LogElement` in the content's `.background` — `Color.clear` with
`accessibilityElement`, on macOS only the `isStaticText` trait (there an
element of any other role has no value; on UIKit the trait empties the
label of an empty log, both probed), `accessibilityIdentifier`/
`accessibilityLabel`/`accessibilityValue` (JSON of the names/values) — is the store's only
observer, so an append re-renders the leaf and nothing else, with nothing
to leak into the scenarios. The sink appends synchronously: the class is
not the rendering view's state, so a render-phase append is no state write
during a body evaluation. Rejected, in
order, all with evidence: a `@State` array on the ROOT (synchronous, then
deferred) re-rendered the root on every event and looped the then-ungated
scenario on the beta-4 runner (~16 `query`/s); a `UIViewRepresentable`
whose `UIView` overrode the accessibility getters (no state at all) worked
everywhere and was dropped as UIKit in a SwiftUI package; `@State` items
READ BY THE MODIFIER BODY, the content behind an always-equal
`.equatable()` gate — exact on the release simulator, but on the `xcode-27`
runner's beta 6 the gate held in 2 of 5 runs and otherwise leaked the
modifier's re-render into the content, storming whichever sort scenario
logged at render time (3,692 and 1,861 `query` entries) — a design that
depends on `.equatable()` skipping is a coin flip there. The class-plus-leaf
shape depends on no gate; locally 17/17 in 146 s versus ~200 s before.
Locked by `QueryViewSortUITests`, both tests over a query made lazy in the
scenario's `body`. Gated, the sort value passed as the argument: the EXACT
log `query, unrelated, unrelated, unrelated, sortDescending, query` — the
memo constructs once at first appearance whatever the build re-renders, three
parent re-renders (the body reads `unrelated`, so each write re-renders)
construct nothing, only the dependency write does. Ungated, the expression
capturing the sort value and taking no argument, so no dependencies, always
equal: the EXACT log `query, unrelated, unrelated, unrelated, sortDescending`
— built once at first appearance and kept, not even the sort write rebuilds
it: a value the expression captures and does not take as an argument is a
change the query does not follow. Measured while the memo-less path existed (an initializer that bypassed the
memo, removed 2026-09-17): without the memo every render
constructed — `unrelated, query, unrelated, query, unrelated, query,
sortDescending, query` — and the first appearance alone constructed twice on
27A5252f and three times on the beta runners, not
`.modelContainer(for:inMemory:)`'s setup (a pre-built container passed to
`.modelContainer(_:)` still logged two, probed). The memo absorbs those extra renders, which is
the point.

Gate history, closed: until 2026-09-16 the skip was
`EquatableByParameterView.equatable()` (`@MainActor Equatable` on its then `index` parameter
alone — the correct conformance, SwiftUI compares views on the main actor; a
`nonisolated ==` over `nonisolated(unsafe) let index` was tried and
rejected), and the `xcode-27` runner honored it by build: beta 4 never
skipped it (one construction per unrelated tap on CI, zero locally — settled
by a throwaway probe of two `.equatable()` gates logging their bodies, one
`@MainActor Equatable`, one nonisolated: on 27A5252f both ran at launch and
once on the first parent re-render, then never; on beta 4 both re-ran on
every parent re-render, so beta 4's `.equatable()` skips nothing regardless
of conformance isolation — Apple's beta bug); beta 6 skipped it in some runs
and not others (44–51 green, 52–53 one `query` per unrelated tap:
`["query","query","query","query","unrelated","query","unrelated","query",…]`)
with no change to the gate between. The memo replaced it; the skip is ours
on any build. An `XCTSkipIf` below `Version 27.0 (Build 24A5423a)`, added
for beta 4, was REMOVED: Apple build strings are not orderable across
beta→release by string or by number (release `24A434` sorts below beta
`24A5423a` either way), so on the 27.0 release it skipped the gated and both
sectioned tests outright. The earlier ~66/150 opening constructions on beta
4 were the root-state-backed log feeding renders (gone once the log left the
root; FlowUp passed on CI the moment it did).

swiftformat trap (0.62.1, probed): its `unusedArguments` rule does not
count the `_items` backing spelling as a use of a `{ $items in … }` closure
parameter and rewrites it to `{ _ in`, after which nothing resolves. `$items`
and bare `items` are recognized. `_items` is the `@Query` parity spelling and
is what the scenarios use; where no bare `items` appears in the closure, the
line above it carries `// swiftformat:disable:next unusedArguments`.

A second trap, same version, probed 2026-11-17: `redundantClosure` takes a
lazy expression with no arguments that is called in the same expression,
`LazyQuery.query { Query(…) }()`, for a closure called immediately and
rewrites it to `LazyQuery.query Query(…)`, which does not compile. The
scenarios bind the lazy expression to a name first, which one with arguments
needs anyway (see `LazyQuery`).

Verified the hard way, do not repeat: (1) under the former `.equatable()`
gate, gated `content` returning `EmptyView` never constructed the query at
all — SwiftUI never evaluated the gated subtree's body when its content
produced no output, so the log showed the `@TestState` writes and zero
`query` events; content must render. (2) A
scenario body that does not READ a `@TestState` field is not re-rendered by
writes to it, so an "unrelated write" scenario must display the field. (3) A
view whose `@Environment` value is a closure (any `@FlowUp` flow) is never
equal to its previous value, so it re-renders on EVERY ancestor render — a
render-phase log in such a body loops forever against the log's own refresh.

The other scenarios, each one UI test unless noted:

- `MockQueryResultsScenario` / `MockQueryResultsUITests`: three members of a
  `@LazyQueries` service (`ShelfQueries`, read from an `@Entry` that defaults
  to `defaultQueries`) set to `LazyQuery.result` through the entry's key
  path, `.environment(\.shelfQueries.sciFi) { .result([dune]) }`,
  with NO container anywhere — two queries of one result type, `[Novel]`,
  render their own rows (`sciFi Dune`, `horror It`), and a fixed result's
  `fetchError` on the `[Tag]` query renders through `_tags.fetchError`. No
  `Query` is built, so nothing reads the store. A member left on its default
  would: a `Query` read without a container logs "Set a .modelContext in
  view's environment to use Query" (seen on the iPhone 18 Pro simulator,
  2026-10-21; it returned empty, no trap).
- `QueryViewSectionedScenario(mocked:)` / `QueryViewSectionedUITests` (two tests, 27+): the
  same `ForEach(sections, id: \.title) { Section(title) { ForEach(section) } }`
  content over a real `Query(sort:sectionBy:)` on a seeded container, and
  over `.result(SectionedResults.mock(…))` with no container — the
  mocked value survives real SwiftUI consumption (sections, rows), not just
  `count`.
  Tests here are flat copy-paste by rule: readable like a book, no shared
  helpers.
- `QueryViewInsertScenario` / `QueryViewInsertUITests` (three tests): an insert through
  `$novels.modelContext` lands in the watched container and the list
  updates — `givenModelContext` seeding is the live context end to end. And
  the memoized `Query` is not a snapshot: five inserts, then an unrelated
  parent re-render hands `QueryView` the value it built over the EMPTY store —
  still five rows, and a sixth insert still lands. The results live in
  SwiftUI's storage for the installed `DynamicProperty`, not in the `Query`
  struct the memo keeps. Neither is the animation lost: the scenario's
  `Query(sort:animation:)` is watched by a `.transaction` modifier on the
  content logging `animated` when an update arrives carrying one — pinned
  `animated 1, unrelated 1, animated 2`: each insert animates, the second
  after the memo handed the stored query back, and the unrelated write
  carries none.
- `LazyQueryScenario` / `LazyQueryUITests`: `QueryViewSortScenario`'s gated
  claim through a service member. `LazyQuery.query { descending in … }`
  is made in `body` and called there on every render, its expression logging
  `("query", order)` through `@TestLog`, and
  `QueryView(sortedBooks(sortDescending))` hosts it over the same seeded
  container. Pinned: the EXACT gated log, `query, unrelated, unrelated,
  unrelated, sortDescending, query`, values `forward, 1, 2, 3, true, reverse`
  — calling the member builds nothing, the argument is the dependency, and no
  list is written anywhere in the scenario. `LazyQuery.swift` and
  `QueryView.swift` are covered whole by the two suites (16 of 16 and 46 of
  46 lines, 2026-11-17, from the day's simulator binaries alone; see the
  coverage paragraph above for why).
- `MemoViewScenario` / `MemoViewUITests`: a parent value handed to a child
  that builds an `@Observable` model from it — the `@State` child keeps the
  first value, the `MemoView` child follows it and keeps its instance across
  unrelated re-renders; see the `MemoView` section for the pinned log.
- `FlowUpScenario` / `FlowUpUITests`: one collector over a caller
  (`@Environment(\.scenarioFlow)`, a `send` button logging `send hi` before
  calling) and `FlowLeaf(name:)` listeners logging `(name, payload)`, the
  second one behind `if showSecond`, plus an `other` leaf on a second,
  same-shaped flow (`scenarioOtherFlow`) that must stay silent —
  isolation. Pinned log: `send hi, first hi` —
  then `showSecond true` — then `send hi, first hi, second hi`: the hosted
  end-to-end flow, and a listener registered later is collected and called
  in registration order. Disappearing and `.id` identity-reset
  re-registration were verified once in a richer version (no stale or
  duplicate listener) and cut — not locked. NOT observable and NOT claimed: how often the accumulator republishes. A
  closure-valued environment is never equal to its previous value, so every
  collector render re-runs every consumer regardless (observed: a
  render-phase log in the caller loops against the log's own refresh, even
  under `.equatable()`); a hand-written entry over the generated
  `scenarioFlow_Key` array with `onChange` did measure it (leaf re-render →
  no republish; appear/disappear/reset → one each) but was cut as slop.
- `FlowUpThrowsScenario` / `FlowUpThrowsUITests`: an `async throws` flow
  with two leaves — `first` logs then throws `SaveFailure`, `second` logs —
  and a caller that awaits the combined closure and logs the result. Pinned
  log: `send hi, first hi, result SaveFailure()`; `second` never runs.
- `FlowUpHeldScenario` / `FlowUpHeldUITests`: a closure held longer than
  one pass. The sender's `.task` takes the flow's closure once, before any
  listener has registered, and calls it for each value its button yields
  into an `AsyncStream`; two leaves sit behind a `@TestState` flag a
  toggle flips. Pinned log: `send hi, first hi, second hi, shown false,
  send hi, shown true, send hi, first hi, second hi` — both listeners,
  then none while they are out of the tree, then the two that came back.
  Run once against the code before the caller object: the log was `send,
  shown, send, shown, send`, no listener ever reached.
- `FlowUpMainActorScenario` / `FlowUpMainActorUITests`: a flow declared
  `@MainActor (String) -> Void`, one collector, a caller logging `send hi`
  before calling, and a leaf whose listener is the plain closure
  `{ heard = $0 }` over a `@TestState`. Pinned log: `send hi, heard hi`. The
  listener of a main-actor flow is called, and it writes the view's state
  with no annotation.
- `UnstructuredTaskScenario` / `UnstructuredTaskUITests` (three tests): hiding
  the `Worker` cancels a task whose closure does NOT capture the view
  (`Task { [log] in … }`) — `work task, showWorker false, cancelled work,
  showWorker false` (`hide` pressed twice, see the Catalyst note above);
  and clearing the slot logs `nil` and cancels — `work task, work nil,
  cancelled work` (the cancelled task's resumption logs strictly after the
  clearing write); and reassigning the live task (`work = work`) logs
  `work task` but cancels nothing — `work task, work task, work nil,
  cancelled work`, one `cancelled`, from the clear.
  Verified once and cut from the suite (not locked): a task closure that
  captures `self` (reading `log` on the view) is NEVER cancelled by
  teardown — the captured view copy holds `State<_TaskStorage>`, whose
  `_value` is the live box, a retain cycle until the task itself ends (no
  `cancelled` within 3 s). A real limitation of the cancel-on-teardown
  guarantee; see `@UnstructuredTask`.
- `TestStateScenario` / `TestStateUITests`: `@TestState`'s own claims
  hosted — a direct write (`count += 1`) and a `$isOn` binding write from a
  real `Toggle` log through the same setter (`count 1, isOn true`) while
  both values stay live on screen.
- `ShellCoreScenario` / `ShellCoreUITests`: every substitution row on one
  hosted `Core` (`ShellCard.Core(name: $name, novels: [Novel(…)], title:)`):
  `@State` logs as `@TestState` (`isOn true`); `@FocusState` logs as
  `@TestFocusState` on the programmatic write (`isFocused true`); the
  `@AppStorage` row, `@Binding` on `Core`, writes through the scenario's own
  `@TestState` (`name renamed`); the `@Query` row is a bare `[Novel]` and
  the copied `ForEach(novels)` renders it (`Dune`); and the verbatim
  `@Environment(\.greeting)` reads the value the scenario installs with
  `.environment` (`mocked greeting`) — the native mocking path.
- `TestActionScenario` / `TestActionUITests`: `@TestAction` call logging
  hosted for a sync and a `@Sendable async throws` action — `save draft,
  fetch 3, fetched 6`: the async wrapper awaits the log before forwarding,
  so the call logs ahead of the state write its result causes.
- `TestFocusStateScenario` / `TestFocusStateUITests`: tapping the field
  (system focus through the real `FocusState.Binding`) changes the status
  and logs nothing (`[]`); the programmatic `isFocused.toggle()` logs
  `isFocused false` — the property logs, the projection wires.
- `FocusBindingScenario` / `FocusBindingUITests`: the receiving side through
  the REAL projection — `$isFocused` from `@TestFocusState` handed to a child
  declaring `FocusState<Bool>.Binding`; system tap and the child's binding
  writes move focus silently, the owner's property write logs `isFocused true`.
- `TestAccessibilityFocusStateScenario` / `TestAccessibilityFocusStateUITests`:
  `@TestAccessibilityFocusState` hosted — the programmatic write logs
  (`isFocused true`) over a real `AccessibilityFocusState` peer wired with
  `.accessibilityFocused`. Assistive-technology focus is not exercisable on
  the simulator; only the write is claimed.
- `TestEnvironmentScenario` / `TestEnvironmentUITests`: `@Environment(\.dismiss)`
  on a `@Shell` sheet content, `@TestEnvironment(\.dismiss)` on its `Core`
  presented in a sheet — `isPresented true, dismiss, isPresented false`, the
  close button gone: the call logged, the REAL `DismissAction` run.
- `GestureStateScenario` / `GestureStateUITests`: `@GestureState(reset:)`
  copied verbatim onto a hosted `Core`, custom reset closure included — a
  drag ends, the reset fires. The scenario's `read` button copies the reset
  count into `resetsSeen`, pressed before and after the drag: pinned log
  `resetsSeen 0, resetsSeen 1`, label `resets 1`. Read on demand, not observed
  through `onChange(of: dragOffset)` as before: that needs a render between
  the drag and its reset, and the press before the drag gives the app a
  pointer event ahead of it.
- `ViewModifierCoreScenario` / `ViewModifierCoreUITests`: a `ViewModifier`
  host's `Core` hosted through `.modifier(Dimmer.Core())` — the copied
  `body(content:)` wraps real content and its `@State` logs (`isDimmed
  true, false`).

## Package-wide invariants

### Syntax, collection, and type inference

Macros receive syntax, not a type checker. Stored-property macros share
`validatedProperties`/`collectStoredProperties`; they do not independently infer
semantic types. The only types inferred from expression syntax are bare `Bool`,
`Int`, and `String` literals (`var isOn = false`, `var count = 0`,
`var label = "x"`), through `inferredLiteralType` in
`StoredProperty.swift`. Calls, identifiers, `nil`, collection literals, and other
expressions require explicit annotations. Native wrappers that determine their
own type, such as `@Namespace`, remain a separate case: a verbatim copy preserves
the wrapper declaration and relies on the same native inference as the host.

Each API keeps its local consequence of this rule: `@Flowable`'s inferred
`let seed = 42` reaches Swift's `let`-reassignment error; `@Shell` needs a known
type only for substituted rows; `@Capability` requires explicit computed-property
result types; `@TestState` accepts an annotation or the same three literals;
and `@LazyQueries` reads a member's function type and the spelling of its
result, so a member with an inferred literal type is refused as not a query.

### Ownership and access

Non-private stored properties are caller-supplied data. Private wrapped
properties are runtime-owned state or machinery. Plain private storage
(`private var cache = 0`) is refused with `plainPrivatePropertyNotAllowed`:
opaque state that neither flows in nor belongs to a runtime wrapper has no role
in this model.

The source-of-truth wrappers `@State`, `@FocusState`, `@AppStorage`,
`@SceneStorage`, and `@Query` must be private
(`sourceOfTruthMustBePrivate`). Caller-supplied `@Binding` and `@ViewBuilder`
must not be private (`callerSuppliedWrapperMustNotBePrivate`, through
`property.isCallerSuppliedWrapper` in `StoredProperty.swift`). `private(set)` and
`fileprivate(set)` deliberately follow the same diagnostics; setter-restricted
stored data has no separate role. Unknown wrappers carry no package-wide privacy
rule, because `@Shell` must preserve wrappers it does not understand.

### Diagnostics before rendering

Invalid user shapes diagnose during collection or throw from expansion. Never
silently skip a malformed declaration that could compile as unmanaged stored
state. Renderer assertions are developer tripwires only; the user-facing path
must already have produced a diagnostic. Diagnostic locations anchor at the
relevant property or attribute, not an arbitrary generated line. Each macro's
section retains its exact diagnostic and the local reason the malformed shape is
dangerous.

### Parsed fields and verbatim syntax

Parsed `StoredProperty` fields drive generated declarations and initializers;
raw `varDecl`/`binding` nodes drive verbatim copies. Never reconstruct a
verbatim declaration from parsed pieces. Everything lives in one macro module,
so shared collectors and renderers need no cross-target `public` API and no
extra target wiring—the reason reuse is frictionless rather than merely
possible.

### Generated-code verification

`assertMacroExpansion` locks emitted syntax and whitespace only. Real
compilation is required for overload resolution, synthesized initialization,
macro stacking, isolation, SDK interface parity, and generated-member usability.
Runtime tests own logging order, binding write-through, lifecycle, focus,
scenarios, and UI behavior. On a formatting-only snapshot failure, compare with
the actual expansion; never repair generated output by intuition. Diagnostic
specs anchor `line`/`column` at the property's name, not the line start.

## `@Flowable`

### Contract

`member` macro that writes a memberwise `init` at the type's own access
level, for a struct, class, or actor — plus `makeFlow(_:)`, a static
factory building `Self` from the same properties bundled as one *unlabeled*
tuple, spelled inline in the signature (deliberately no typealias naming
it), and `InFlow`, the labeled tuple typealias naming the shape (readable,
`Mirror`-reflectable). Entry point:
`Sources/CoreFlowMacros/FlowableMacro.swift`. Rendering: all three —
`renderFlowable` (the init), `renderMakeFlowFactory`, and
`renderInFlowTypealias` — live in
`Sources/CoreFlowMacros/FlowableRendering.swift`; the last two are called
from inside the first, so one expansion always produces all three together
(or just the bare init, with zero properties to alias/build from).

### Stored-property eligibility

The package-wide syntax and ownership invariants define collection. For
`@Flowable`, non-private stored properties participate; computed and
`static`/`class` members are skipped; stored properties with only
`willSet`/`didSet` observers participate. A property needs an explicit type or
one of the three bare literal defaults. The local edge case remains important:
`let seed = 42` passes the missing-type check because `Int` is inferable, then
fails with Swift's own `let`-reassignment error. Use `static let` for constants.

Plain private storage, non-private source-of-truth wrappers, and private
caller-supplied `@Binding`/`@ViewBuilder` declarations retain the shared
diagnostics above. Other private wrappers are excluded from the initializer and
remain runtime-owned.

### Generated initializer

The initializer mirrors the attached type's access and works uniformly for a
struct, class, or actor—including an `@Observable final class` that Swift would
not otherwise give a memberwise initializer.

- **Function-typed properties get `@escaping`**, attributed types included
  (`@MainActor () -> Void`, `@Sendable (Int) -> Void`). Optional closures
  (`(() -> Void)?`) get no `@escaping`—they are already escaping, and adding the
  attribute is a compile error.
- **Optional `var` gets a `nil` parameter default** for both `T?` and `T!`,
  mirroring Swift's synthesizer: the property is implicitly nil-initialized, so
  no explicit `= nil` is required. The IUO case is deliberate and contrasts with
  `@UnstructuredTask`, which rejects `T!`.

### SwiftUI fields
- **`@Binding` is the kept exception:** threaded as a projected `Binding<T>`, assigned
  `self._x = x`.
- **`@ViewBuilder` has two forms, and must be a `let`.** Stored closure
  `let vb: () -> Content` → `@ViewBuilder vb: @escaping () -> Content`,
  `self.vb = vb`. Stored value `let vb2: Content` → `@ViewBuilder vb2: ()
  -> Content`, `self.vb2 = vb2()` — the init *calls* the builder. A
  `@ViewBuilder var` is refused (`viewBuilderMustBeLet`, shared
  collection, so it fires under `@Shell` too): builder content is
  caller-supplied through the generated init and never reassigned.
### `makeFlow(_:)`

The factory is a `static func` (not a second `init`) building
`Self` from the same property collection as the init above, bundled into one
unlabeled tuple parameter spelled inline in the signature:
- **A static func, not a delegating `init`, specifically to work uniformly across
  struct/class/actor.** A second `init` calling `init(...)` needs the
  `convenience` keyword on a class/actor and drags in Swift's designated/convenience
  init rules; `Self(...)` inside a plain static function sidesteps that entirely.
- **The parameter is an *unlabeled* tuple** — `(T, U)`, not `(x: T, y: U)` —
  **carrying no typealias that names it**: a second name for the shape earns
  nothing (`InFlow` below feeds the parameter with no conversion and is the
  better spelling for storing/diffing, and generic code can't constrain on a
  generated member typealias — no protocol declares one).
- **Why unlabeled: verified directly, both ways.** A tuple *value* already bound
  with different labels (`let t = (xxx: 1, yyy: 2)`) fails to convert into a
  *labeled* tuple type of the same shape (`error: cannot convert value of type
  '(xxx: Int, yyy: Int)' to expected argument type '(x: Int, y: Int)'`), but
  succeeds once the target is unlabeled (`(Int, Int)`) — Swift only enforces label
  agreement between two labeled tuple types, not into an unlabeled one. A labeled
  tuple *literal* (`(x: 1, y: 2)`) converts into an unlabeled target either way, so
  this loses nothing for a caller constructing the value fresh — only a
  pre-existing, differently-labeled variable needed the loosening. Real cost: with
  no labels, the type checker no longer catches two same-typed fields swapped in
  the wrong order.
- **Exactly one property collapses the parameter to the bare field type, not a
  1-tuple.** Swift has no 1-tuples — `(x: T)` as a type collapses to plain `T`,
  no `.x` accessor — and `flow` is then the one field's value directly, no
  positional index: `Self(value: flow)`. This single-field collapse is also the
  one case that needs `@escaping` (the closure becomes a direct function
  parameter; inside a real tuple a closure is already escaping, and `@escaping`
  on the tuple parameter would be ill-formed).
- **Zero properties** → no factory — nothing to build from, and the init
  above already covers the zero-property case on its own (`init() {}`).
- **No per-field defaults.** Tuple element types can't carry `= default`, so an inline
  `var` default and optional-implies-`nil` are both *dropped* here — unlike the init,
  which keeps them.
- **`@ViewBuilder` wrapping is ignored in the parameter.** A stored-value field
  (`@ViewBuilder let footer: Content`) keeps its own type (`Content`) in the
  tuple, *not* the `() -> Content` builder the init uses right above it. The init
  wants that wrapping — it's what buys trailing-closure syntax at the call site. That
  reason doesn't exist for a tuple type (no parameter position for a trailing closure
  to attach to), and a closure isn't `Equatable` or comparable.
  `baseTypeText` (in `FieldRendering.swift`) takes a `wrapViewBuilder` flag for
  exactly this — the init's own rendering passes `true` (the default), the flow
  rendering passes `false`. `makeFlow(_:)` re-wraps the plain value back into a
  trivial closure for the init: `footer: { flow.2 }`.
- **Forwards each field directly** — `Self(x: flow.0, y: flow.1)` — not
  the `[layout].map(Self.init).first!` trick an *unapplied* `Self.init` reference
  needs to accept a tuple positionally. The macro already knows every field's
  position, so it just spells out the call. Fields are read positionally
  (`flow.0`, `flow.1`, … in field order), since the tuple is unlabeled.
- **Positional, unlabeled parameter (`_ flow:`)** — a deliberate naming
  choice: the factory is spelled `makeFlow(_:)`, called as
  `Type.makeFlow(someFlow)`.

### `InFlow`

The typealias is `makeFlow(_:)`'s parameter shape, labeled, same
collapse/zero rules and same `wrapViewBuilder: false`:
- **Exists for readable spelling and real `Mirror` support.** Verified
  directly: `Mirror(reflecting:)` reports each field's actual name over a
  *labeled* tuple, only positional labels (`.0`, `.1`) over an *unlabeled*
  one — the unlabeled parameter alone can't support generic field
  reflection (see `Reflector` below), `InFlow` can.
- **Feeds `makeFlow(_:)` with no conversion** — an `InFlow` value converts
  into the unlabeled parameter like any differently-labeled tuple (see "Why
  unlabeled" above).

Deliberately NOT generated: an accessor reading an instance back out into an
`InFlow` (data flows in at construction; nothing needed the backward
read), a field-names member (`Reflector.fieldNames(of:
SomeType.InFlow.self)` already reports any generated tuple's field names),
and any state-snapshot member wider than `InFlow`
(a tuple over private wrapper state can't conform to protocols or host
live; `@Shell`'s `Core` is the one snapshot story, over this same field
set — see below).

### Zero-, one-, and many-field shapes

| Participating fields | Initializer | `makeFlow(_:)` | `InFlow` |
|---|---|---|---|
| zero | `init() {}` | absent | absent |
| one | one parameter | bare field type | bare field type |
| many | memberwise parameters | unlabeled tuple | labeled tuple |

The table summarizes the shapes; the mechanism and edge cases above remain the
source of truth.

## `@Shell`

### Contract

`@Shell` is a separate `member` macro, not a mode of `@Flowable`; either or
both may be attached. It collects through the shared `validatedProperties`
path. `Sources/CoreFlowMacros/ShellMacro.swift` is the entry point;
`renderShell` in `Sources/CoreFlowMacros/ShellRendering.swift` owns rendering.

The macro generates an always-internal nested `Core`, never annotated with
`@Flowable`: the host's runnable twin, or functional core to its imperative
shell (Bernhardt/Wlaschin/Seemann; links in the README References). The
masterclass teaches the same split by hand. The host keeps its hand-written
implementation; tests and scenarios construct `Core` directly. No generated
`core` property captures a live host.

`Core` is a testing/preview seam, never part of the host's public API—even
when the host itself is public. Consumers need only the host; the twin belongs
to the defining module and its tests through same-module access or
`@testable import`. Field access follows the transformation: the `@State`
substitution remains private, `@Binding` and `@QueryResult` substitutions are
internal, and verbatim copies retain their access with `public` erased.

`Core` keeps the same logic while turning runtime boundaries into test
boundaries: owned state logs writes, external sources become supplied data, and
effects remain closures. Supplying external storage and fetched data also
severs their event channels: no storage change or fetch notification can
trigger a wave mid-test.

`Core` is nominal because a tuple cannot carry copied members, conform to
`View`/`ViewModifier`, or later conform to `Equatable`, `Codable`, or a shared
snapshot protocol. Verified directly: `type '(x: Int, y: String)' cannot
conform to 'Equatable' — only concrete types such as structs, enums and classes
can conform to protocols`. Zero eligible fields still produce `struct Core {}`
with Swift's synthesized empty initializer.

Because `Core` is internal and unreachable from the release product, the
optimized release binary pays zero bytes for its code, metadata, and conformance
record.

### Stored-property transformation

`renderShell` applies two rules in order: substitute only the explicit
`isSubstitutedOnCore` whitelist, then copy every other declaration from its raw
syntax. Unknown wrappers are never guessed.

| Host declaration | `Core` declaration | Why |
|---|---|---|
| private `@State` | private `@TestState`, inline default retained | Node-owned state stays sealed; writes become evidence. |
| private `@FocusState` | private `@TestFocusState` | No public focus-binding initializer exists; instrument the real hosted peer. |
| private `@AccessibilityFocusState` | private `@TestAccessibilityFocusState` | The same wrapper for assistive-technology focus; same treatment. |
| private `@Environment(\.kp)` on the key-path whitelist (`\.dismiss`, `\.openURL`) | private `@TestEnvironment(\.kp)` | An environment action becomes a logged call through the REAL value: a live instrument, nothing to inject. |
| private `@AppStorage` / `@SceneStorage` | `@Binding` | External storage becomes caller-supplied; persistence keys disappear because the twin does not persist. |
| private `@Query` | `@QueryResult` | Fetched data becomes a bare supplied value without a SwiftData stack. |
| every other declaration, wrapped or plain | verbatim copy, with `public` erased | Preserve caller data or runtime machinery where no designed substitution exists. |

The whitelist is the only wrapper set this package knows. Each substitution
buys a log, an injectable boundary, or a bare value. The shared `isPrivate`
check matches the `private` keyword regardless of its `(set)` detail, so
`private(set)` and `fileprivate(set)` deliberately follow the same diagnostics.

### Substituted wrappers

- **The mapped rows, and what each substitution buys.** `@State` →
  `@TestState private`: the drop-in that keeps the field live while
  logging every mutation — ownership unchanged (an internal source of
  truth is never a caller's; moving it up would falsify the component's
  data flow just to observe it), the write site now emits evidence. The host's
  inline default is required by `stateNeedsInlineDefault` in `ShellMacro.swift`:
  the initial value is part of the component's definition, never a test
  parameter. The check uses the carried `binding`; `@Flowable` renders nothing
  from private `@State`, as locked by `FlowableExpansionTests`.
  Private + defaulted means excluded from the memberwise init entirely
  with the init staying internal (verified directly — `makeCore` in
  `ShellTests.swift` constructs without it). `@AppStorage`/`@SceneStorage`
  → `@Binding`: external storage is a dependency, and the binding is the
  mock vehicle — a test supplies the storage and captures every write.
  Legal because the shapes match (verified directly against the real
  SwiftUI interface: `wrappedValue` is `{ get nonmutating set }`,
  `projectedValue` genuinely *is* `Binding<T>`), and needed because a
  binding read off a directly-constructed instance of the real wrappers
  doesn't write through outside a live view render (verified directly for
  `@State` and `@SceneStorage` both), while a caller-supplied
  `Binding(get:set:)` writes through regardless — a getter/setter pair,
  not tied to view identity. (`@Binding` needs no row of its own — its
  verbatim copy already IS the mock vehicle.) `@Query` → `@QueryResult`:
  the fetched result as data — `Core(items: [item], …)` just works, and
  the live wrapper's change-notification channel is gone with it. Every
  mapped stand-in is fabricatable from plain code, which is what makes
  direct `Core` construction work with zero live-view machinery; see
  `makeCore` in `ShellTests.swift`. `@FocusState` → `@TestFocusState`:
  not a mock — none is possible (`FocusState<T>.Binding` is
  `@propertyWrapper` but has NO public initializer, and focus writes no-op
  outside a live view; both verified directly against the real interface) —
  but a live instrument: the substitute holds a REAL `FocusState` peer, so
  hosted behavior is unchanged and every programmatic write logs (see the
  `@TestFocusState` section below). `@AccessibilityFocusState` → `@TestAccessibilityFocusState`:
  an exact `@FocusState` clone interface-wise (verified against the
  swiftinterface: the same `init()` overloads, a `Binding` with a settable
  `wrappedValue` and no public initializer, `.accessibilityFocused(_:equals:)`
  demanding it), so the same macro over the other wrapper. `@Environment` ACTIONS → `@TestEnvironment(\.kp)`
  (`StoredProperty.environmentActions`, a whitelist PER KEY PATH — unlike
  the wrappers, one entry per action: `\.dismiss` → `DismissAction` /
  `() -> Void`, `\.openURL` → `OpenURLAction` / `(URL) -> Void`; the value
  type lets collection accept the usual bare `@Environment(\.dismiss) private
  var dismiss` like `Namespace.ID`, the closure type is what `Core` declares).
  Logging only: the real value is the peer and gets called. Every other
  `@Environment`, a value read or a closure `@Entry` off the list, stays
  verbatim; adding an action is one table entry.
- **The mapped source-of-truth wrappers must be private — enforced with a
  diagnostic, not accommodated.** `sourceOfTruthMustBePrivate`
  (`StoredProperty.swift`, checked in `collectStoredProperties`) rejects
  `@State`/`@FocusState`/`@AppStorage`/`@SceneStorage`/`@Query` declared non-private: they're a view's
  own source of truth, never something a caller supplies (`@Binding` is for
  that). Every renderer downstream can assume the substituted set is always
  private, with no "what if it's also public" case to reason about or test.
  Unknown wrappers carry no privacy rule — copied verbatim either way; a
  non-private one stays a memberwise-init parameter like any other
  non-private field.

### Copied verbatim

- **Every property needs an explicit type or an inferable literal
  default**, enforced in `collectStoredProperties` (`StoredProperty.swift`):
  the substituted rows read `property.type` to declare their stand-in
  field (`@Binding var name: T`). Verbatim copies never reconstruct a
  type — a host line without an annotation (`var flavor = "mild"`,
  `@Namespace private var ns`) copies without one, and compiles on `Core`
  by the same inference/wrapper rules that compiled it on the host.
  `@Namespace` needs *no* annotation at all, since its wrapped type is
  always `Namespace.ID`; see its own note in `StoredProperty.swift`.
- **The verbatim rule: re-render the host's own node** — `p.varDecl` with
  the one `binding`, modifiers filtered, spliced by `renderShell`.
  Whatever behavior lives in the attribute's own arguments (a
  `@GestureState(reset:)` closure, an `@Environment` key path, a
  `@ScaledMetric(relativeTo:)`) rides along byte-for-byte with nothing to
  reconstruct — a rebuilt declaration would silently swap a custom
  `reset:` closure for the default one; the copy can't, since `Core`'s
  field *is* the same declaration (`GestureStateUITests` fires the custom
  reset on a hosted `Core`). The same rule covers attribute
  spellings with no bare wrapper identifier to report
  (`@MyModule.Tracked`) — copied, not mistaken for plain fields. A
  private copy is self-initializing by construction (the
  host compiled without an init assigning it) and so drops out of `Core`'s
  synthesized memberwise init — verified directly for all three
  self-initialization forms: attribute arguments (`@Environment(\.x)`),
  inline default (`@GestureState … = .zero`), and wrapper `init()`
  (`@Namespace`) — and it's
  unreadable from outside `Core` — sealed, the values just
  behave (`@Environment` reads the real environment reactively
  when `Core` is hosted — mock it there via `.environment(...)`, its own
  native story — and the default `EnvironmentValues` outside a live view;
  `@GestureState` starts a fresh gesture at its declared default). A
  *non-private* copy stays a memberwise parameter of the wrapper's own
  type.
- **`@ViewBuilder` rides the verbatim rule like everything else, on BOTH
  its forms** — the stored closure keeps builder syntax at `Core`'s init
  call site, and the stored value keeps the attribute too, meaning
  `Core`'s synthesized init takes that parameter as a builder closure
  rather than a bare value (the synthesis fact above) — the host's own
  call shape, and matching it is the point of a verbatim copy. A
  `@ViewBuilder var` never reaches rendering (`viewBuilderMustBeLet`).
  It's **not** a `@propertyWrapper` — a result-builder attribute, legal
  directly on stored properties (verified directly).

The rule-2 renderer asserts that a plain private field never reached rendering;
the `@State` rename asserts `isPrivate`. These are developer tripwires backed by
`plainPrivatePropertyNotAllowed` and `sourceOfTruthMustBePrivate`; users receive
collection diagnostics, never a macro crash. Privacy stays on verbatim copies:
erasing it would resurface a wrapper-typed memberwise-initializer parameter.
Plain fields retain the host's own `let` or `var`; a defaulted `let` remains a
constant and drops out of `Core`'s memberwise initializer exactly as it does on
the host.

### Copied members and synthesized initialization

Every non-stored member comes from `copiedMemberSources` in `ShellMacro.swift`:
`body`, helpers, methods, `static` members, and nested types. Initializers alone
are not copied because one would suppress Swift's synthesized memberwise
initializer. `testHelpersStaticMembersAndNestedTypesAreCopiedButInitsAreNot`
locks that boundary in the expansion suite.

No hand-written initializer is needed. Verified directly, Swift's memberwise
synthesis gives a wrapper-typed parameter when a wrapper lacks
`init(wrappedValue:)` (`@Binding`), a wrapped-value parameter when it has one
(`@QueryResult`, `@Bindable`), and a builder-closure parameter for a stored
value-form `@ViewBuilder`. Copied members retain their access modifiers; a
`public` member remains legal but is capped by internal `Core`.

- **Zero eligible fields still generates a (near-empty) `Core`** —
  `struct Core {}` — no diagnostic, mirroring `@Flowable`'s own graceful
  zero-property `init()` rather than `@Capability`'s "zero is an error"
  stance (Swift synthesizes the empty `init()` here on its own).

### Host-kind detection and read-surface parity

- **Automatic `View`/`ViewModifier` detection, off the attached type's own
  inheritance clause** (`coreConformance`, in `ShellMacro.swift`, returning `Core`'s
  inheritance clause text): `struct Card: View` or `struct VM: ViewModifier`
  additionally declares `Core: View`/`: ViewModifier` — satisfied by the
  copied `body`/`body(content:)`. `App` and `Scene` hosts are deliberately
  NOT recognized, not a gap: an app has one `App` and mostly one `Scene`;
  whoever needs those tested handles it by hand.
  For `ViewModifier`, the copied `body(content:)`'s `Content` resolves to
  `Core`'s *own* `ViewModifier.Content` — a different concrete type from the
  host's (`typealias Content = _ViewModifier_Content<Self>`, keyed on the
  conforming type itself — verified directly against the real compiler),
  which is fine: each type satisfies the protocol independently.
  - **Syntax-only, not semantic — verified against the exact pinned dependency**:
    `DeclGroupSyntax` (what `ShellMacro.expansion` receives) exposes
    `inheritanceClause` directly, confirmed by reading the actual
    `.build/checkouts/swift-syntax` source at the resolved `603.0.2`. Detection
    reads that clause for a bare `View`/`ViewModifier` identifier — the same
    textual style `propertyWrapperName` already uses for property wrappers. It
    can't see conformance declared in a separate extension, via a typealias or
    protocol composition, or a qualified spelling (`SwiftUI.View`) — a macro
    never gets a type checker. A qualified `@SwiftUI.State` is the same
    story on the wrapper side: no bare identifier to report, so it rides
    rule 2 as an unknown wrapper, consistently unrecognized everywhere.

### Construction and binding strategies

Mocking happens at construction, with no post-construction swapping. Tests back
bindings with `.constant`, `Binding(get:set:)`, or a hand-written, file-scoped
`@Observable @MainActor` model whose `Bindable(model).x` projection produces a
real write-through binding (`handWrittenObservableModelBacksABinding` in
`ShellTests.swift`; `@Observable` cannot attach to a local type). Raw backing
access stays an explicit same-file escape hatch; see `QueryResultTests.FakeCore`.

Generated binding-wiring remains rejected: situational backing belongs at the
use site. See `Rejected designs and dead ends` for the macro-stacking, isolation,
and nested-Observable evidence.

### Preview and cross-expansion limits

The copy is legal because it happens inside `@Shell`'s *own* expansion —
only *cross*-expansion name references are forbidden, the same Swift-level
rule that makes `#Preview` unable to see `Core` or any macro-generated name
(verified directly, five ways). `#Preview { Card() }` works since the
host's `body` is hand-written source, and a mocked `Core` previews through
any hand-written wrapper — `CoreFlowHosted`'s scenarios are exactly that
(`#Preview { GestureStateScenario() }`): the scenario is an ordinary
name, so the cross-expansion rule never triggers. A macro-generated name
also fails in a file-scope TYPE position (`func f() -> DragCard.Core` →
"has no member 'Core'", verified directly) — reference it in expressions
or behind `some View`. It compiles on both types because every
field has read-surface parity — designed in for the mapped ones (`name`
reads the bare value on both sides; `$name` is `Binding<T>` on both, the
`@TestState` substitution generating its own private `$name`), trivially
true for a verbatim copy, because it *is* the same declaration. The
copied text is dedented first (`dedented`, `ShellMacro.swift`) — the
expansion machinery re-shifts every line by the splice position, so without
it copies land double-indented. Members in a separate extension of the host
aren't seen (same syntax-only limitation as host-kind detection).

### Deliberately unmapped: `@StateObject` / `@ObservedObject`

Neither wrapper is on the whitelist, deliberately—not as a gap to fill later.
Both are Combine-era `ObservableObject` wrappers: ViewModel-shaped shared
references whose aliases can mutate state around `Core`'s boundary, exactly the
model this package's plain-data flow avoids. They are copied verbatim and receive
no stand-in; model testable state with the mapped wrappers instead. See the
`data-coupling` skill in sisoje/hypermodular for the broader argument.

### Verification

The copy design stands. Copied-body source coverage is unavailable; tests that
touch a View-conforming host or `Core` must be `@MainActor`. See `Verified
limitations` and `Rejected designs and dead ends` for the compiler evidence and
discarded alternatives.

`Tests/CoreFlowTests/ShellTests.swift` owns direct Core construction and external-
storage write-through. It leaves `Core.body` unevaluated because the copied
`@Environment` would be an uninstalled SwiftUI runtime read.
`Tests/CoreFlowExpansionTests/ShellExpansionTests.swift` owns expansion shape, copy rules
(`testHelpersStaticMembersAndNestedTypesAreCopiedButInitsAreNot`), diagnostics,
host-kind detection, and its separate-extension negative case. `Core` hosted
is `ShellCoreUITests`, `ViewModifierCoreUITests`, and `GestureStateUITests`
in `CoreFlowHosted`.

## `QueryResult`

### Live-wrapper interface parity

`Sources/CoreFlow/QueryResult.swift` defines a plain non-macro
`@propertyWrapper`, the way `Reflector` is a non-macro utility. `@Shell`
substitutes it for `@Query` as `@QueryResult var name: T`.

Verified directly against `_SwiftData_SwiftUI`, the real
`Query<Element, Result>` instance surface is exactly `wrappedValue`,
`fetchError`, and `modelContext`, with **no `projectedValue`**. `QueryResult`
carries those same three members, all public like the live wrapper's — usage
code must read the identical surface on both types — plus one deliberate
superset member the live wrapper lacks: `projectedValue` returning `self`,
with `init(projectedValue:)`. Copied bodies never spell `$x` (the live
wrapper has no projection to copy), so parity holds; what the projection buys
is SE-0293 `$` closure parameters — `QueryView` content can be written
`{ $books in ForEach(books) … }`, re-propertifying the closure argument to
`@Query` ergonomics (compiled and runtime-locked in `QueryViewTests`).
Memberwise synthesis still takes the bare value: with both
`init(wrappedValue:)` and `init(projectedValue:)` present, SE-0258 prefers
`init(wrappedValue:)` (`QueryResultTests` unchanged).

A bare `(wrappedValue:, fetchError:)` tuple was rejected. Copied body text needs
read-surface parity with the live wrapper: `items.isEmpty` and `ForEach(items)`
must still read the supplied array directly, while `_items.fetchError` keeps the
same spelling. A tuple field would force `.items.wrappedValue` on every copied
read.

### Memberwise-initializer behavior

`fetchError` defaults to `nil`, so `QueryResult(wrappedValue: [item])` works.
Because the wrapper has an initializer callable with `wrappedValue` alone,
Swift's synthesized memberwise initializer takes the *bare* fetched value for a
`@QueryResult` field. Tests therefore write
`Core(items: [item], title: "t")` with no `QueryResult` spelling. `QueryResultTests`
lock both bare-value memberwise construction and explicit-wrapper seeding.

### Hosted environment behavior

`modelContext` resolves `givenModelContext ?? defaultModelContext`:
`givenModelContext` is an optional initializer parameter (default `nil`) so
`QueryView` can seed the real `Query`'s context, and
`defaultModelContext` is a private `@Environment(\.modelContext)` field.
`QueryResult` is a `DynamicProperty`, so the environment field installs when
`Core` is hosted and follows SwiftUI's native mocking paths: `.modelContainer`
or `.environment`. Unseeded, it is never read unhosted.

### Test access pattern

Normal tests use the bare-value memberwise initializer. When raw backing access
is genuinely required, a same-file extension can reach `_name`; see
`QueryResultTests`' `FakeCore`. The `@Shell` section retains only the local
construction consequence and this pointer.

### `QueryView`

`Sources/CoreFlow/QueryView.swift` is the live shell feeding a real `@Query`
into `QueryResult`-consuming content, so components take `QueryResult` as plain
data in both worlds. PUBLIC surface, one type with one initializer:
`QueryView<Element, Result, Content>.init(_ query: LazyQuery<Element, Result>,
content: (QueryResult<Result>) -> Content)` (`Result` passes through
VERBATIM). A `LazyQuery` (its own section below) is the only input: a query
from the store with its dependencies, or a result, and `body` switches on which.
For a query from the store it builds the `Query` through the memo (below) and
hands content `QueryResult(wrappedValue:fetchError:givenModelContext:)`,
written inline: the query's value and error, and its own context as
`givenModelContext`. For a result it is `PropertyHostView(property: result,
content: content)`: no `Query` is built and nothing reads the store. The
`QueryResult` is hosted as a view property so that its
`@Environment(\.modelContext)` installs. Probed 2026-11-17 on macOS in an
`NSHostingView`, a scratch copy of these files under a `.modelContainer`:
handed to `content` as a plain value its `modelContext` was NOT the
environment's context, hosted it was.

Two paths for a test. FIRST, a service member set to a fixed result,
`LazyQuery.result`, by name (see `LazyQuery`). SECOND, a seeded
in-memory `ModelContainer` — the REAL query runs against test data, so
sort/filter/section assertions exercise the query's own configuration;
`QueryViewSortScenario` uses this path. The living example is
`QueryViewSortScenario(gated:)` in `CoreFlowHosted/HostApp` (nested `Book`
`@Model`, `@TestState` sort flag and unrelated counter, `@TestLog`-logged
query construction, seeded in-memory container inlined in its own body,
previews `"Gated"` and `"Ungated"`; see `Hosted scenarios`).

REPLACED 2026-11-17 (owner), both shipped through 1.4.1. (1)
`QueryView.init(query:dependencies:content:)`: the query expression as an
autoclosure, `query: Query(sort: …)`, beside a hand-written `dependencies:
[any Equatable]` list, default `[]`. A value the expression read and the
list left out was a change the query did not follow, with no error, the
shape the ruling under `LazyQuery` excludes. A query made in place is now
`LazyQuery.query` bound to a name. (2) `View.mockQuery(_: repeat
QueryResult<each R>)` and the internal seam behind it: `QueryTransforming`
(one `@MainActor` requirement `toResult(_:)` mapping `Query<E, R>` →
`QueryResult<R>`), `DefaultQueryTransform`, the `@Entry` `\.queryTransform`
the body read, and `MockQueryTransform`, a `[ObjectIdentifier: Any]`
registry keyed on `R.self`. A registry hit was returned and an unregistered
shape got the QUERY'S OWN value, read against an empty in-memory container
the modifier installed for that read, since without one SwiftData logs a
runtime issue. That value was empty hosted, and unhosted too: a unit test
read a `Query`, a sectioned one included, uninstalled and got `count 0`, no
trap. Keyed by result type, it gave two queries of one result type
in a subtree the same rows, the ordinary case once a service names several
`[Book]` queries, and its container shadowed any container above the mocked
subtree. A fixed result set as a member has neither limit and needs no
container.
Rejected earlier, all built green: per-Element payload enums (cannot satisfy
the generic), public transforms, a `View.mockContainer` seeding helper (the
native `.modelContainer(for:inMemory:onSetup:)` is already the one-liner).

Sectioned queries (iOS 27) ride the verbatim rule: content receives
`QueryResult<SectionedResults<Element, String>>` and reads Apple's own
surface, zero added cost. Verified against the 27.0 simulator
swiftinterfaces: the `sectionBy:` `Query` inits fix
`Result == SectionedResults<Element, String>`, and `SectionedResults` and
`ResultsSection` expose get-only collection surface with NO public
initializer (beyond `RandomAccessCollection`, only title-keyed
conveniences and `ResultsSection.title`/`id` — the type pair is
`[(title, [Element])]` sealed). Filed as FB24480699. Mapping designs that
flattened sectioned results into a fabricatable twin (user-`map:` inits;
a two-requirement protocol; shape-detecting `Output` overloads with a
`Sectioned` twin, eager then lazy) were ALL built green and rejected:
every variant taxed the production path to fix Apple's sealing. Ruling: no
`map` in the pipeline; do not retry.

Sectioned MOCKING is `SectionedResults.mock(_ elements:sectionBy:sortBy:)`
(`SectionTitle == String`, `@MainActor`; key path `String` or `String?`, a nil
title the empty section, first) in
`Sources/CoreFlow/Experimental/SectionedResults+Mock.swift` — a GENUINE value
from PUBLIC API, nothing fabricated: the elements are inserted into a
throwaway in-memory `ModelContainer`'s context, one `save()`, and a public
`ResultsObserver<Element, String>(sortBy:sectionBy:modelContext:)` sections
them; the mock returns its `sections`. Titles are the elements' own
`sectionBy` values, sections and rows follow `sortBy` (nil: title order,
probed);
the value outlives the observer and the container, and the caller's
instances come back — the observer is built over the SAME context the
elements were inserted into; built over the container it fetches copies
(probed). Non-throwing (`try!`; a mock failing has no recovery); the models
end up managed by the throwaway container. The shape is the price: arbitrary
titles and caller-defined order are not expressible, because the observer
sections by a stored `String` property of the caller's own model — a dummy
model yields `SectionedResults<Dummy, …>`, the wrong type, and writing
titles into the caller's models needs the non-public
`Schema.PropertyMetadata.keypath` and overwrites their data. It is rarely
needed: a seeded in-memory container under the real query (the second
path) covers previews and hosted tests; the value itself is only needed to
construct a `Core` directly or as the fixed result of a sectioned query,
`LazyQuery.result`.
REPLACED 2026-09-18: `mock(_: [(title:elements:)])`, which fabricated the two
init-less shells by writing their stored fields at offsets reported by the
runtime's `swift_reflectionMirror_recursiveCount/ChildMetadata/ChildOffset`
(`@_silgen_name`) — arbitrary titles and caller order, at the cost of three
runtime-private entry points in a shipping library. An earlier version also
hand-built the inner `FetchResultsCollection` and segfaulted on the iOS 27.2
simulator (`EXC_BAD_ACCESS` at `0x10` inside SwiftData under
`ForEach.IDGenerator.makeID`) with the field layout unchanged. Do not return
to fabrication. Deletable the day Apple grants the initializers.

Internal `PropertyHostView` stores the built query as a view property — what
makes SwiftUI install a `DynamicProperty`; passed into a closure it would
never update. The dependencies of a query from the store are the arguments
its member was asked with (see `LazyQuery`), and the built `Query` is
MEMOIZED by them through `MemoView` (its own section below): `body` is
`MemoView(query(), dependencies:) { PropertyHostView(property: $0) { … } }`,
so the memo's `@State` lives one view below `QueryView` — hosted-verified to
change nothing (dependency gating, built-once, live inserts, animation all
unchanged through the extra layer). `Memo<Value>`
(`MemoView.swift`, internal) held in `@State` (a render-phase write to a plain object, the
`_FlowUpClosure` pattern) keeps the last dependencies and query, and `body` asks it
for the query every render — same dependencies, the stored value is handed to
`PropertyHostView` again (what any view holding a `@Query` does each render,
so the installed property keeps updating) and the query expression never runs;
new dependencies, one rebuild. The skip is OUR decision on any build; it replaced
`EquatableByParameterView.equatable()` (2026-09-16), which was the same idea
through SwiftUI's `EquatableView` and which the `xcode-27` runner's betas
honored inconsistently (record under `Hosted scenarios`). Cost: `content`
re-runs on every parent render over already-fetched data. The dependencies
are typed `[any Equatable]` — any mix of `Equatable` values, no `Index` generic, no
`AnyHashable`: `Memo<Value>` takes the array as its key and compares it
pairwise in two private static functions of its own (`isSame`; the element
one is generic over the left value and takes the right as `Any`, `(other as?
Element) == element`, so values of different types differ — typed `any
Equatable` on the right it does not compile, probed) — an array of existentials is itself not `Equatable` (`type 'any
Equatable' cannot conform to 'Equatable'`, probed), so the comparison lives
in the memo. A query asked with no arguments has no dependencies: built once
and kept. Every path goes through the memo: rebuilding a `Query` on every render
is never what a caller wants. What it competes with, both in the README: a
child building `_items = Query(…)` in `init` from a parent value — `init`
runs on every parent evaluation, so a new `Query` each time, the case Apple
DTS confirms (forums thread 816936, a filtered `@Query` re-fetched per
keystroke in the parent) — and `.id(value)` on that child, which changes
nothing while the value is unchanged and destroys the subtree's `@State`
when it changes. Measured hosted with `-com.apple.CoreData.SQLDebug 1` on a
captured `simctl launch --console-pty` (the app's SQL goes to stderr, not
the unified log; the UI test attaches with `XCUIApplication(bundleIdentifier:)
.activate()`): ten unrelated parent re-renders through the memo add ZERO
statements, the two logs identical (54 lines, 10 `SELECT`s, 3 on `ZNOVEL`).
Verified live by
`QueryViewSortScenario`: `QueryView` hosted over a real `Query` over a
scenario-seeded in-memory `ModelContainer`, the sort write rebuilding the
query. The gate's
negative — unchanged dependencies skipping the query rebuild — and the
built-once-and-kept of a query with no arguments are verified live by
`QueryViewSortScenario(gated:)` + `QueryViewSortUITests` in `CoreFlowHosted`
(see `Hosted scenarios`).

Rejected (2026-09-16/17, all compiler-verified): a macro that writes the
dependencies. (1) A `@Query`-shaped ATTACHED macro reading the view: attribute
arguments (`@MemoQuery(order: self.sortDescending ? …)`), a stored-property
initializer (`= self.flag ? 1 : 2`, even under an accessor macro turning the
property into a getter), and a zero-parameter block argument (`{ self.flag ?
1 : 2 }`) all fail with `cannot find 'self' in scope; did you mean to use it
in a type or extension context?` — a stored property's attribute and
initializer are type-checked where no instance exists, and no macro signature
changes that; `{ flag ? 1 : 2 }` fails with `instance member 'flag' cannot be
used on type`. Only a closure taking the instance (`{ (h: Self) in h.flag ? 1
: 2 }`, too odd a spelling) or a hand-written computed property can spell
`self`. (2) The computed-property design — `@MemoQuery private var books:
Query<Book, [Book]> { Query(… self.x …) }` with a generated memoized peer —
was built and dropped: a method and a property cannot share a name (`invalid
redeclaration of 'books'`) and an accessor macro cannot replace a getter the
user wrote, so the memoized value had to be a second name (`$books`, then
`_books` → `books` under `names: arbitrary`) — the ergonomics that killed it.
(3) A freestanding `#QueryView(Query(… self.x …)) { $books in … }`, built
green with hosted proof and removed: it expanded to `{ let a = self.x; return
QueryView(query: Query(… a …), dependencies: [a]) { … } }()`, the list being every
`self.`-rooted chain of the query expression, each read into a local (the
locals also made `self.x` legal inside `#Predicate`, which cannot read
through `self`: `cannot convert value of type '…KeyPath<…Value<V>, Int>>' to
closure result type 'any StandardPredicateExpression<Bool>'`, probed). What
it cost against a hand-written `dependencies: [search, sortDescending]`: a
syntax-only key cannot see members (`context.lexicalContext` carries the
enclosing declarations without them, probed `members=[]`), so every input
had to be spelled `self.` with a diagnostic for any bare identifier — and
swiftformat's default `redundantSelf` strips exactly that outside closures
(`--selfrequired Query` in a `.swiftformat` keeps it; `--selfrequired
QueryView` does nothing); a bare CALLEE reading view state (`order:
currentOrder()`) stayed silently unkeyed, indistinguishable from a global
function; a `$name` projection had to be told apart from `$0`; locals,
parameters and `ForEach` items had no spelling; and one `#QueryView` inside
another's content is the compiler's `recursive expansion of macro`. Both
forms can go stale silently — a forgotten dependency by hand, a bare helper
under the macro — so the macro bought one line (`let search = search` above a
predicate) for ~170 lines and a spelling rule. Do not retry without a way to
see the view's members.

### `LazyQuery`

`Sources/CoreFlow/LazyQuery.swift` removes the stale-dependency hazard
without seeing the caller's members: a query that takes its inputs as
ARGUMENTS has its dependencies by construction. They are the arguments.
PUBLIC surface, one type with two static functions and no public
initializer. `LazyQuery<Element: PersistentModel, Result>` is a struct
holding one INTERNAL field, `source`, an internal enum of two cases:
`.query(dependencies: [any Equatable], query: @MainActor () ->
Query<Element, Result>)`, a query from the store, and
`.result(QueryResult<Result>)`. It cannot be opened outside the package, and
its only initializer is the synthesized internal one over `source`. Each
static makes one case and has its name. `LazyQuery.result(_: Result,
fetchError: (any Error)? = nil)` makes the result case alone, building the
`QueryResult` over the value and the error, so a `Query` is still
never held without its dependencies. `LazyQuery.query(_:)` is generic over
`each Argument: Equatable & Sendable`: it takes `(repeat each Argument) ->
Query<Element, Result>` and returns `(repeat each Argument) -> LazyQuery`,
a closure that appends each argument to the dependency array and defers
`query(repeat each argument)`. It is called on the bare type name,
`LazyQuery.query { … }`: `Element` and `Result` are inferred from the
expression's `Query`, or from the member it is assigned to. `QueryView`
(above) is its only reader. The
function types carried no isolation in 1.4.0, and the caller formed its
closures in a main-actor context; since
1.4.1 the query expression is `@MainActor` (see `@LazyQueries` below). `Query`'s initializers
are `@MainActor @preconcurrency` (the SDK interface of `_SwiftData_SwiftUI`,
SwiftData's cross-import overlay with SwiftUI, where `Query` is declared), so
a closure that builds one compiles in a nonisolated context too, in Swift 6
mode, with the warning `call to main actor-isolated initializer
'init(filter:sort:transaction:)' in a synchronous nonisolated context`, and
with none in a main-actor context (consumer probe, 2026-11-16).

A FIXED RESULT is a `LazyQuery` with no query behind it, the way
`Binding.constant` is a binding with no storage behind it. It is what a
test or a scenario sets a member to, and the documents do not call it a mock
(owner, 2026-11-17: the type holds a result, not test code).
`LazyQuery.result` takes the value the query would answer, and `fetchError:`
for the error branch, `.result([], fetchError: StoreDown())`, and `QueryView`
hands the `QueryResult` built over them to content without
building a `Query`. `Result` is whatever the query answers, so the one
function covers an array, a `SectionedResults` (made by
`SectionedResults.mock`) and any result type Apple adds. It is set as a MEMBER of the service, which is why a member is a
`var`: `.environment(\.bookQueries.sorted) { _, _ in .result([dune])
}` through the entry's key path, or `queries.sorted = { … }` on a copy. The
member's type fixes `Element`, which the result's value alone does not, and it
is what lets the closure write `.result(…)` with no type name: written
with no context, `QueryView(LazyQuery.result([book]))`
or `QueryView(.result(…))`, it is `generic
parameter 'Element' could not be inferred`, and it is spelled
`LazyQuery<Book, [Book]>.result([book])`. A member set to a fixed result ignores its
arguments unless its closure reads them. Members not set keep their queries,
so two queries of one result type get their own rows, and a tree that reads
only such members reads no store and needs no container.

Built and replaced on the way to this shape (2026-11-17, probed in a scratch
copy of these files). (1) A generated `static func mock(sorted: [Book] = [],
by: [Book] = [])` on the service, over a second initializer told apart by a
marker label, `init(mock: (), sorted:by:)`: a factory on the contract, which
the method refuses (no `.live`/`.preview` statics, a mock is constructed),
and nothing a member set does not do. (2) `LazyQuery` holding the query and
an OPTIONAL mock, a mocked one carrying the default `Query()`: the
initializer had to be `where Result == [Element]`, the only place `Query()`
exists, so a sectioned query could not be mocked. (3) Two optional fields,
query and mock, in `LazyQuery` and in `QueryView`: built green, replaced by
the enum, which has no case for neither. (4) `init(mock: Result, fetchError:)`
in a public extension, building the `QueryResult` itself, over cases named
`.store` and `.mock`: refused (owner: awkward as an initializer in an
extension; the same parameters on a static function of the type are fine,
which is `result`). What it holds is a result, the
name the case and the function have; the other case is `.query`. Considered
and not built: a
default of fixed results in place of `defaultQueries`. An empty value exists only for
an array, exactly where `Query()` already exists, and under it a seeded
container would show nothing, since no query would run.

REPLACED 2026-11-17 (owner), shipped through 1.4.2:
`QueryUtilities.lazyQuery(_:)`, the same function as a static in a caseless
enum (the shape of swift-composable-networking's
`ClosureUtilities.unimplemented`), generic over `Element` and `Result` as
well as the arguments. Inside the type the two statics are named for the
cases they make; `LazyQuery.lazyQuery` would have said the name twice. Probed in a scratch copy before the move, and from a scratch
consumer of the package after it: the line the macro
writes, the in-place forms with the parameter typed, untyped and absent, and
a member set to `.result(…)` on a copy and through the key path all compile,
and the two limits recorded here (no context, and called in the same
expression) read the same.

Tried for `result` the same day, each compiled from that scratch consumer.
(1) `result(_: QueryResult<Result>)`, the first static (commit 03c2167), written
`.result(QueryResult(wrappedValue: [dune]))`: too long at every call site
(owner). (2) `QueryResult: ExpressibleByArrayLiteral where Value:
RangeReplaceableCollection` under it: `.result([dune])` compiles, an array
in a variable is `cannot convert value of type '[Book]' to expected argument
type 'QueryResult<Array<Book>>'`, and the error branch stays long. (3) A
wrapped parameter, `result(@QueryResult _ result: Result)`, the rule that
lets a `Core` be built `Core(items: [dune])`: its call sites are those of a
plain `Result` parameter, and the error goes in only as the projected value,
`.result($_: QueryResult(wrappedValue: [], fetchError: StoreDown()))`
(compiled, not run). (4) A form returning the member itself, `<each
Argument>(…) -> (repeat each Argument) -> LazyQuery`, to drop the `{ _, _ in
… }`: `.environment(\.bookQueries.sorted, LazyQuery.result([dune]))`
compiles, but the type name has to be written (`type '(Bool, Bool) ->
LazyQuery<Book, Array<Book>>' has no member`), so it is no shorter.

A query made IN PLACE, with no service, is the same function bound to a name:
`let sorted = LazyQuery.query { (descending: Bool) in Query(…) }`, then
`QueryView(sorted(sortDescending))`. Called in the same expression with an
argument, `LazyQuery.query { … }(sortDescending)`, it does not compile,
`cannot pass value pack expansion to non-pack parameter of type 'Bool'`,
with the parameter typed or not; with no argument it compiles and trips
swiftformat (see `Hosted scenarios`). Bound to a name, a single-expression
closure needs no parameter type (all three probed 2026-11-17). A value such
an expression CAPTURES and does not take as an argument is not a dependency:
`QueryViewSortUITests` pins that query built once and kept across the write.
A service cannot make that mistake, since its expressions are written away
from the view's state.

The contract a consumer writes (README chapter `LazyQuery`, its sample
probe-compiled verbatim; the same shape is `LazyQueryTests`' `SongQueries`):
a struct under `@LazyQueries` whose members are named closure types answering
`LazyQuery`, `var sorted: (_ byArtist: Bool, _ descending: Bool) ->
LazyQuery<Song, [Song]>`. The definition is bare closures returning `Query`,
and the use is `QueryView(queries.sorted(byArtist, descending)) { $songs in …
}`. Written by hand, the service's initializer takes the plain query
expressions and assigns `self.sorted = LazyQuery.query(sorted)`, which
writes each member three times, the member, the initializer parameter and the
`LazyQuery.query` line, and lets two members of one signature be crossed in that line
with no error. `@LazyQueries` (next section) writes it.

Ruling (2026-11-16): whoever provides the arguments gets the equatable
dependency array back for free, and the solution is to be error free. That
excludes every shape in which a dependency list is written by hand, in the
service or at the call site, and every shape in which a caller can hold the
`Query` without its dependencies. Hence the opacity.

Verified: `LazyQueryTests` (compiled, `@testable`, the service built by the
initializer `@LazyQueries` writes): `sorted(true, false)` has the
dependencies `true, false`; calling the member runs the expression zero
times and its query once; a member with no arguments has none; both call
forms typecheck in a body; a member set to a fixed result carries its result
and its error and has no query, while the members not set keep theirs; one
set through the environment key path typechecks in a body; and, on OS 27, a
sectioned member carries a `SectionedResults.mock`. Hosted:
`LazyQueryScenario` / `LazyQueryUITests`, which calls `LazyQuery.query`
directly, and `MockQueryResultsScenario` / `MockQueryResultsUITests` for the
fixed result (see `Hosted scenarios`).

Rejected along the way (2026-11-16), built green unless noted. (1) A free
function `lazyQuery { … }`, refused as a spelling; a static in an enum
replaced it, `QueryUtilities.lazy`, renamed `lazyQuery` on 2026-11-17 (owner:
`lazy` is too short a name; the enum was not named `Lazy`, too common a
word), and moved into the type the same day (above). (2) A
callable struct `QueryFactory<Element, Result, each Argument: Equatable>` with
`callAsFunction` as the member's type: the member reads `QueryFactory<Book,
[Book], Bool, Bool>`, so the argument names leave the contract, and the
definition writes `.init { … }` or `QueryFactory { … }`. (3) Members answering
a plain `Query`, with a `QueryView` initializer taking the member and a pack of
arguments, `QueryView(queries.books, sortByAuthor, descending)`: one line per
query in the contract, but a caller could still call the member itself and
hand the then `QueryView(query:dependencies:)` a list of its own, the error
the ruling excludes. (4) A public pack initializer on `LazyQuery`, written inside each
member, `LazyQuery(sortByAuthor, descending) { Query(…) }`: the list is by
hand again. (5) NOT buildable: a `@dynamicMemberLookup` wrapper over a struct
of plain query closures, to keep the contract at one line per query without a
macro. A subscript over `KeyPath<Queries, (repeat each Argument) ->
Query<Element, Result>>` fails at `queries[keyPath: keyPath]` with `cannot
fully abstract a value of variadic function type '(repeat each Argument) ->
Query<Element, Result>' because different contexts will not be able to
reliably agree on a calling convention; try wrapping it in a struct` (Swift
6.4.2), and wrapping it in a struct is (2).

### `@LazyQueries`

`member` macro on a query service: it writes the initializer that takes each
member's plain query expression, and `defaultQueries`, the service whose
every member answers the default query. Declaration:
`Sources/CoreFlow/LazyQuery.swift`, `@attached(member, names: named(init),
named(defaultQueries))`. Implementation, whole:
`Sources/CoreFlowMacros/LazyQueriesMacro.swift`, holding `LazyQueriesMacro`
(entry), `LazyQueryMember` (the type rule) and `renderLazyQueries`. It
collects through `validatedProperties`, so the shared diagnostics name
`@LazyQueries`, and it leaves private wrapped properties out as `@Flowable`
does.

Generated inside the README's `BookQueries` (`sorted` over two arguments, `by`
over one). The listing is the `LazyQueriesExpansionTests` snapshot:

```swift
init(
    sorted: @escaping @MainActor (_ byAuthor: Bool, _ descending: Bool) -> Query<Book, [Book]>,
    by: @escaping @MainActor (_ author: String) -> Query<Book, [Book]>
) {
    self.sorted = LazyQuery.query(sorted)
    self.by = LazyQuery.query(by)
}

static var defaultQueries: Self {
    Self(
        sorted: { _, _ in
            Query()
        },
        by: { _ in
            Query()
        }
    )
}
```

- **The member rule.** Every non-private stored property is a query: a
  `FunctionTypeSyntax`, so no attributes, no parentheses and not optional,
  whose result is an `IdentifierTypeSyntax` named `LazyQuery`. The parameter
  is the member's own function type with that one token renamed `Query`;
  argument labels and generic arguments are copied as written. Anything else
  is `notALazyQuery` (in `DataTypeMacroDiagnostic`), one per offending
  property, anchored at its name, and then nothing is generated, so no member
  is ever left out of an initializer. A qualified (`CoreFlow.LazyQuery<…>`)
  or aliased result is not seen, the package's syntax-only rule. The message:

  ```text
  'limit' is not a query. Every stored property of a @LazyQueries type is a function type with no attributes whose result is spelled LazyQuery<…>, such as `(_ title: String) -> LazyQuery<Book, [Book]>`.
  ```
- **An attributed function type is refused because the lifted line could not
  compile.** What `LazyQuery.query` returns is a plain function. Assigned
  to a `@MainActor` or a `@Sendable` member it is `converting non-Sendable
  function value to '@MainActor @Sendable (Bool) -> LazyQuery<Book, [Book]>'
  may introduce data races` (the `@Sendable` case reads the same without
  `@MainActor`), measured with the lifted initializer written by hand.
- **No default is carried.** A member's inline default is a function
  answering `LazyQuery`, not the query expression the parameter takes, so the
  parameter stays required and the initializer assigns. On a `let` that is
  Swift's own reassignment error, as with `@Flowable`.
- **`defaultQueries` exists when every query answers an array.** Each member
  gets `{ _, _ in Query() }`, one `_` per argument and none for a member with
  no arguments. `Query()` is `init(filter:sort:transaction:)` on its
  defaults, which the SDK declares `where Result == [Element]`; every
  sectioned initializer takes `sectionBy:`, so a sectioned query has no
  default. The macro reads the last generic argument of `LazyQuery<…>` and
  writes the static only when each is an `ArrayTypeSyntax`. `Array<Book>`
  spelled out is not seen. The argument's type is read as the first child of
  the argument node, not through `GenericArgumentSyntax.argument`, which is a
  `TypeSyntax` in swift-syntax 600 and an enum of a type or an expression
  from 601, both inside the supported range.
- **The query expression is `@MainActor`, the service is not** (1.4.1,
  2026-11-16). `LazyQuery.query` takes `@escaping @MainActor (repeat
  each Argument) -> Query<…>`, the query a `LazyQuery` holds is `@MainActor () ->
  Query<…>`, and the generated initializer's parameters carry the same
  attribute. A closure literal passed for one takes the isolation from the
  parameter, so `defaultQueries` has no attribute and `@Entry var songQueries
  = SongQueries.defaultQueries` compiles in a module with no default
  isolation (`LazyQueryTests`, which is one). The arguments are captured by
  the isolated closure, so they are `Equatable & Sendable`; with `Equatable`
  alone the capture is the warning `task or actor-isolated value cannot be
  sent`. In 1.4.0 `defaultQueries` was `@MainActor` and the function types
  plain, which made the entry's module take the main-actor default; an app
  whose data layer took it had to mark its plain values `nonisolated`.
- **The formatter splits the default closures.** The renderer writes `{ _, _
  in Query() }` on one line and swift-syntax's `BasicFormat` puts the body on
  its own line. The snapshot is the actual expansion.
- **One query per line** in both members, unlike `renderFlowable`: a query
  expression's type is long and a service holds several. With no stored
  property the macro writes the bare `init()` and `Self()`.
- **Access mirrors the type** through the shared `accessLevel(of:)`. A
  file-scope `private` service therefore gets `private` members, unreachable
  from the rest of its file, as recorded for `@Flowable`: `'Hidden'
  initializer is inaccessible due to 'private' protection level` and
  `'defaultQueries' is inaccessible due to 'private' protection level`.
  `LazyQueryTests` declares its services and their model internal for that
  reason.
- **The file imports SwiftData and SwiftUI.** Both members name `Query`,
  which the overlay declares. With either import missing, or both, the
  expansion fails with `cannot find type 'Query' in scope` followed by
  `'@escaping' only applies to function types`.

Ruling (2026-11-16): the macro writes `defaultQueries`, a static, by the
owner's word. It is what an environment entry defaults to.

Consumer probe of 1.4.0, superseded for the entry default by 1.4.1 above
(2026-11-16; a scratch package against this checkout, Swift 6
mode, `public` service in one module and its use in others; not a test
suite). In modules carrying `.defaultIsolation(MainActor.self)`: the service,
`@Entry var queries = Queries.defaultQueries`, a feature reading
`@Environment(\.queries)` into `QueryView(queries.books(sortByAuthor,
descending))`, a root injecting `Queries(books: { … Query(sort: …) })` and
another module passing `.defaultQueries` all compile with no diagnostic. In
modules with no default isolation the service and a root forming its closures
in `body` compile with no diagnostic, and an `@Entry` default does not: with
`Queries.defaultQueries` it is `main actor-isolated static property
'defaultQueries' can not be referenced from a nonisolated context`, and with
the service written out, `Queries(books: { _, _ in Query() })`, it is `main
actor-isolated default value in a nonisolated context`.

Rejected (2026-11-16). (1) Other stored properties as ordinary memberwise
parameters by `@Flowable`'s rules, the per-parameter rule extracted from
`renderFlowable` into a shared `initParameter`; built green. Dropped when
`defaultQueries` arrived: a default for the whole service cannot be written
when a member is not a query, a service of queries has no use for another
member, and an attributed member taken that way could not be filled from
`LazyQuery.query` either (the same conversion error at the call site).
(2) `defaultQueries` without `@MainActor`: it builds, with the warning above
for each query. (3) Default arguments on the initializer in place of the
static, `books: … = { _ in Query() }`: in a module with no default isolation
the initializer does not compile, `main actor-isolated default value in a
nonisolated context`, so the macro would be unusable there, where the static
only limits where it is read.

Verification: `LazyQueriesExpansionTests` (the README's service as listed
above, a public service with a query of no arguments, a sectioned member
leaving the initializer alone, an inline default not carried, `notALazyQuery`
on a value, an attributed type, a qualified result and an optional closure,
the empty service, the shared `notADataType`). `LazyQueryTests`, compiled: the
generated initializer taking bare query expressions, `defaultQueries` keeping
the arguments as dependencies and building its `Query`, and, on OS 27, a
sectioned service through the initializer. The README sample is probe-compiled
verbatim.

## `MemoView`

`Sources/CoreFlow/MemoView.swift`: public `MemoView<Value, Content>` —
`init(_ value: @autoclosure @escaping () -> Value, dependencies: [any
Equatable] = [], @ViewBuilder content: (Value) -> Content)` — over the
internal `Memo<Value>` class kept in the view's own `@State`; `body` is
`content(memo.value(for: dependencies, build: value))`. React's `useMemo` as
a view: same word, same argument order, the caller lists the dependencies —
the values that take part in building the value, THOSE AND ONLY THOSE;
`content` is not gated. Public as a VIEW on purpose: the raw `Memo` class was
considered for `public` and refused — a plain class is only correct when the
caller keeps it in `@State` and touches it during `body`, a contract nobody
can see; the view owns its storage, so it cannot be held wrong. What it is
FOR, and what the hosted scenario pins: a value that depends on an input.
`@State` builds once at first appearance and ignores every later input;
`.id(input)` repairs that by destroying the subtree's state.
`MemoView` rebuilds the value when a dependency changes, keeps the SAME
instance otherwise — an `@Observable` model's own state survives unrelated
parent re-renders. The value is derived, not a source of truth: nothing
writes it through `MemoView`. `MemoViewScenario` / `MemoViewUITests`: a
parent `seed` handed to two children building `Doubler(seed:)`, an
`@Observable` class — `StateChild` through `State(wrappedValue:)` in its
`init`, `MemoChild` through `MemoView(build(), dependencies: [seed])`, the
build logged. Pinned: `memo 2 taps 0`; a tap on the model → `taps 1`, still
`taps 1` after an unrelated parent re-render (same instance); `seed` → 2 →
`memo 4 taps 0` (a new instance) while the `@State` child still shows
`state 2`; exact log `doubler 1, unrelated 1, seed 2, doubler 2` — one build
per dependency value, none for the unrelated render. `MemoViewTests` owns the
compiled surface (both call forms typecheck in a body). Limits: one closure
level per memoized value (a property-wrapper form was discussed, not built);
an `@Observable` instance listed as a dependency compares by whatever its
`Equatable` says — list the inputs, not the model; a changed dependency
replaces the whole value (the pinned `taps 0` after `seed` → 2), so state
that is to survive a change of the input does not belong in it.

## Logged-property family

### Shared contract

`@TestState`, `@TestAction`, `@UnstructuredTask`, and `@TestFocusState` expose
live properties whose component-owned boundary events enter one ordered log.
They are per-property macros: each declaration opts in and hardcodes its own
name, with no type-level key-path selector. Scenarios assert the ordered
execution log, never an effect.

Only deterministic writes and calls log. Getter reads and system-owned focus
changes occur when SwiftUI's scheduler decides, so their counts vary by runtime
and device. One nondeterministic line poisons the all-or-nothing log diff; a test
that needs read evidence uses a predicate-based spy binding instead.

Invalid shapes throw one compile error from accessor expansion. Peer expansion
uses the validated shape or remains silent so the same error is not emitted
twice. Never skip malformed input that could compile as unmanaged state.

| Macro | Property shape | Storage | Init accessor | Payload | Projection |
|---|---|---|---|---|---|
| `@TestState` | stored `var`, any type | `State<T>` peer | yes | described new value | routed `Binding<T>` |
| `@TestAction` | stored closure `var` | closure peer | yes | arguments by arity | none |
| `@UnstructuredTask` | computed optional task slot | `State<_TaskStorage<T>>` peer | no | `task` / `nil` | routed `Binding<T?>` |
| `@TestFocusState` | computed focus slot | `FocusState<T>` peer | no | described programmatic write | native `FocusState<T>.Binding` |
| `@TestAccessibilityFocusState` | computed focus slot | `AccessibilityFocusState<T>` peer | no | described programmatic write | native `AccessibilityFocusState<T>.Binding` |
| `@TestEnvironment(\.kp)` | computed closure over an environment action | `Environment<Value>` peer | no | arguments by arity | none |

### Shared logging seam

`testLog` is a `package` `@Entry`; its `TestLogSink` value is a struct around
the closure, because a bare closure entry warns about invalidation.
`TestLog` is a `DynamicProperty` wrapping the hand-written environment read, and
its `wrappedValue` is the `@MainActor (String, String) -> Void` sink. Global-
actor function values are implicitly Sendable, so all events serialize on the
main actor. `View.uiTestLog()` in `CoreFlowUITestHost`
is the sink's UI-test end: it writes the `package` entry `\.testLog` and
exposes the log as an accessibility element — design
record and evidence under `Hosted scenarios`; its reader is
`CoreFlowUITesting`, see the targets table.

Payloads are `String`, not `Any`: an `Any` containing a class can fail region
isolation inside a generated `@Sendable async` closure, where the caller cannot
repair it. `String(describing:)` freezes ordinary values at the event site;
macros use a stable symbolic payload when a description is nondeterministic.

Generated code stores `private let log_name = TestLog()` explicitly, never
`@Environment(\.testLog)` wrapper sugar. The sugar SILGen/IRGen-crashes swiftc
6.4 with signal 11 while emitting its synthesized getter. Hand-written identical
source compiles; generated `\.self` and `EnvironmentValues` variants also crash,
so the closure-valued entry is not the cause. The explicit field preserves
nested `DynamicProperty` installation, verified by the UI tests.

Outside hosting the environment entry returns its no-op default but SwiftUI
reports an uninstalled read. Unit tests therefore stop at generated surfaces
and closure plumbing — `TestActionTests` locks forwarding for all three
effect shapes with the seam uninstalled — while `CoreFlowHosted` owns
logging (`TestStateUITests`, `TestActionUITests`; every scenario's
`@TestState` writes). `TestStateTests` and `TestActionTests` run `@MainActor`
because their hosts conform to `View`; see `Verified limitations`.

## `@TestState`

- **`@TestState var count: Int = 0` is a drop-in `@State` that logs —
  accessor + peer, the property stays LIVE.** The accessor role rewrites
  the property itself: an init accessor (`@storageRestrictions(initializes:
  count_storage)`) funnels the inline default into the storage, `get`
  reads `count_storage.wrappedValue`, and the single logging point is the
  `nonmutating set`. Peers: `private let count_storage: State<Int>`
  (initialized via the init accessor), `private let log_count = TestLog()`,
  and `` `$count` `` — a `Binding` routed through
  the property itself, so direct writes and binding writes log through the
  same setter. Everything generated is `private` — `$name` included; only
  the host's own `body` wires it. Type from the annotation or the shared
  three-literal inference (`inferredLiteralType`).

Swift's synthesized memberwise initializer supplies both access roles. An
internal defaulted property remains a defaulted parameter across files
(`CounterHost` in `TestStateTests`; likewise `ActionHost(save:)` for an
internal defaulted `@TestAction`); a private defaulted property is
excluded and becomes the sealed source of truth generated by `@Shell` and used
by scenarios.
The init accessor subsumes the storage peer, while `TestLog()` supplies its own
default, so neither peer becomes a parameter. Macro-generated dollar names are
legal through `names: prefixed($), prefixed(log_)[, suffixed(_storage)]`.

## `@TestAction`

- **`@TestAction var save: (Item) -> Void = { _ in }` — the property's own
  getter IS the logged action, no `$name`, no setter.** Accessor + peer:
  an init accessor funnels the inline default into a `save_storage` peer,
  and the getter returns a wrapper closure logging an arity-shaped payload
  — `""` for zero args, `String(describing:)` of bare `a0` for one, of a
  tuple beyond — then
  forwarding with `return`/`try`/`await` each added iff the declared type
  needs it. The getter extracts `log` (the resolved sink closure,
  `@MainActor` hence Sendable) and `storage` into locals first, so the wrapper captures
  two plain values and never `self` — deliberate: no view copy dragged
  into `async`/`@Sendable` action closures, and Environment resolution
  happens at the view copy's install either way (an env change re-renders
  `body`, minting a fresh wrapper — same net freshness as a self-capturing
  read). `var`, not `let` — the compiler refuses accessor expansion on
  `let` (dead ends below); a `let` closure is a thrown compile error like
  any other unspellable shape.

Synchronous wrappers and ordinary async wrappers call the sink directly; adding
`await` to the latter produces the verified unnecessary-await warning because
they inherit host isolation. Only a `@Sendable async` wrapper cannot inherit it,
so it awaits the log in order before forwarding. Never use a fire-and-forget
`Task`, which could reorder action events against synchronous state writes.

The explicit peers and `var` source requirements follow from verified failed
alternatives; see `Rejected designs and dead ends`.

## `@UnstructuredTask`

The third macro in the `@TestState` family (`UnstructuredTaskMacro.swift`;
declaration plus the runtime `_TaskStorage`/`_CancellableTask` in
`Sources/CoreFlow/UnstructuredTask.swift`) — a view-owned slot for a
cancellable unstructured `Task` that logs. Ported from the standalone
`~/dev/TaskState` package (there a runtime `@propertyWrapper` around
`@State`-held class storage); made a per-property macro here specifically
so mutations log the property's ACTUAL name through `\.testLog`, which a
plain wrapper can never know. Named for what it stores — the wrapper's job
is giving an unstructured task the two structure guarantees it lacks
(cancel on replace, cancel on view teardown) — and to keep a
one-letter-apart `@TaskState`/`@TestState` pair out of the API.
Production-safe, not test-only: the uninstalled sink is a no-op.

- **Accessor + peer like `@TestState`, but the property becomes COMPUTED —
  no init accessor, and the task always starts `nil`.** The storage peer
  self-initializes (`= State(wrappedValue: _TaskStorage())`), so the
  property is never a memberwise-init parameter whatever its access level —
  `@TestState`'s internal-vs-private role split doesn't exist here. The
  initial value isn't configurable by design. `validated()` explicitly checks
  `binding.initializer == nil`; the initializer check is real, not delegated to
  the compiler, because a skipped declaration could remain plain, silently
  unmanaged stored state.
  The macro also generates a private `$name: Binding<T?>` whose getter and
  setter route through the logged property, so binding writes share its
  cancellation and logging behavior.
- **Lifecycle lives in the `_TaskStorage` box, one choke point.** A CLASS in
  `State`, not `State<Task?>`: `willSet` cancels the replaced task, `deinit`
  cancels the live one when SwiftUI releases the storage (a value in `State`
  has no teardown hook). VERIFIED LIMIT (hosted, once; see `Hosted scenarios`):
  teardown cancellation reaches only a task whose closure does not capture
  the view. A `Task { … self.x … }` holds the view copy, whose
  `State<_TaskStorage>` still holds the box, so `deinit` cannot run until the
  task ends — use a capture list (`Task { [log] in … }`). The `willSet`
  is equality-guarded — `Task`'s
  stdlib `Equatable` is identity — so a self-reassignment (binding
  round-trip, defensive `x = x`) is not a cancel; that's why
  `_CancellableTask` refines `Equatable` (locked through the wrapper, hosted:
  `UnstructuredTaskUITests` reassigns the live task, then clears — exactly
  one `cancelled`, from the clear). `@Observable` (with `willSet` and `deinit` — both
  fire under the macro, `UnstructuredTaskUITests`) so a `body` reading the
  property re-renders on task change.
- **The storage element is the annotation minus its `?`, never a parsed
  `Task<Success, Failure>`.** `_TaskStorage<T: _CancellableTask>` (public
  protocol: `cancel()` + `Equatable`, conformance on `Task` itself) means
  the macro only unwraps `OptionalTypeSyntax` — a typealiased task type
  (`VoidTask?`) works, and there's no generic-argument parsing to get
  wrong. Only the sugared `T?` counts: anything else — IUO (`T!`),
  long-form `Optional<T>`, a missing annotation, `let`, a written
  default — is a thrown compile error (family policy; the written-default
  case is the reason it can't be left to the compiler — see the
  `@TestFocusState` section). Both types public: generated code lands in
  the consumer's module.
- **Payload is `"task"`/`"nil"`, not `String(describing:)`.** A described
  `Task` isn't snapshot-stable, and one nondeterministic line poisons the
  all-or-nothing log diff — same criterion as the getters-don't-log rule.
- **Under `@Shell` it's deliberately NOT whitelisted**: it rides rule 2 as
  an unknown wrapper — the verbatim copy re-expands the macro on `Core`
  (locked by `UnstructuredTaskTests`), and the computed property stays out
  of the memberwise init on both types, so the twin cancels and logs
  identically with nothing to substitute.

## `@TestFocusState`

The fourth macro in the `@TestState` family (`TestFocusStateMacro.swift`;
declaration in `TestSupport/TestFocusState.swift`) — a drop-in `@FocusState` that logs,
and `@Shell`'s substitution for `@FocusState` on `Core` (the `@State →
@TestState` rename treatment exactly: wrapper token renamed on the host's
own line, private required via `sourceOfTruthMustBePrivate`).

`@TestAccessibilityFocusState` (`TestAccessibilityFocusStateMacro`, same
file; declaration in `TestSupport/TestAccessibilityFocusState.swift`) is the
same expansion over `AccessibilityFocusState` — one shared accessor/peer
implementation parameterized by the wrapper name — and `@Shell`'s
substitution for a private `@AccessibilityFocusState`. Locked by
`TestAccessibilityFocusStateExpansionTests` and the Shell rename test; hosted
by `TestAccessibilityFocusStateScenario` / `TestAccessibilityFocusStateUITests`
(the programmatic write logs `isFocused true`; assistive-technology focus
itself is not exercisable on the simulator, so nothing about it is claimed).

- **Computed over a self-initialized REAL `FocusState<T>` peer** (`private
  let name_storage: FocusState<T> = FocusState()`) — accessor + peer like
  the family, but no init accessor: `@FocusState` has no
  `init(wrappedValue:)`, so a host line never carries a default and there
  is nothing to funnel; the property is never a memberwise-init parameter
  whatever its access level (same shape as `@UnstructuredTask`). **Bad
  shapes are refused by the macro itself — expansion THROWS**
  (`MacroExpansionErrorMessage`, a compile error at the attribute) on
  `let`, an inline default, a missing annotation, or a
  non-single-stored-instance-var shape — now the family-wide policy (this
  macro set it; `@TestState`/`@TestAction`/`@UnstructuredTask` follow the
  same `validated` throw pattern), because a silent skip can COMPILE:
  `@TestFocusState var focus = false` skipped is a plain, unmanaged
  stored property that never logs, and the compiler accepts macro-added
  `get`/`set` accessors on an initialized `var` without complaint
  (verified directly — the "variable with accessors can't have an initial
  value" error does NOT fire for macro-added accessors on this toolchain,
  so "let the compiler catch it" cannot work; the same fact is why
  `@UnstructuredTask` refuses a written default itself). The accessor
  role throws, the peer role stays silent
  (`try?`) so the error reports once. `FocusState()` exists only for
  `Bool` and optional values, so any other annotation still fails in the
  compiler's own words on the generated peer, exactly like the live
  wrapper.
- **`$name` forwards the REAL `FocusState<T>.Binding`**
  (`name_storage.projectedValue`) — `.focused(_:equals:)` demands that
  exact nominal type, and it cannot be wrapped or fabricated: verified
  directly against the SDK swiftinterface, `FocusState.Binding` is
  `@frozen @propertyWrapper` exposing exactly `wrappedValue`
  (`nonmutating set`) and `projectedValue` (itself), with NO public
  initializer. Deliberate consequence: writes through the binding — the
  SYSTEM moving focus on tap, keyboard dismissal, … — don't log; only
  programmatic property writes do. **The property logs, the projection
  wires.** Same criterion as getters-don't-log: scheduler-owned timing has
  no place in an all-or-nothing snapshot diff. (This is the one family
  member whose `$name` can NOT route through the property the way
  `@TestState`'s does — the projection must be the native type.)
- **Receiving-side support remains rejected.** A child cannot receive an
  interceptable stand-in without changing its declaration or body shape;
  focus stays owner-side and `.focused` attaches at the owner's use site. See
  `Rejected designs and dead ends` for the sealed-setter evidence.
- **Unhosted, reads return the wrapper's reset value and writes no-op**
  like the live wrapper's own — and the setter's sink call reaches only
  `\.testLog`'s no-op default, since the one installer is
  `uiTestLog()` in `CoreFlowUITestHost`: asserting focus intent through the log
  requires a hosted scenario with the sink installed, like every other
  logged event. Package tests stop at the lifecycle
  boundary — no unit test evaluates unhosted wrapper behavior; what's
  locked here is the expansion shape (`TestFocusStateExpansionTests`) and the
  substitution + the non-private diagnostic (`ShellExpansionTests`);
  read/write/projection parity holds by type identity (`name` reads the
  bare value on both sides, `$name` is the same nominal
  `FocusState<T>.Binding` on both). Live focus movement and logging are
  `TestFocusStateUITests` in `CoreFlowHosted`.

## `@TestEnvironment`

The fifth macro in the `@TestState` family (`TestEnvironmentMacro.swift`;
declaration in `TestSupport/TestEnvironment.swift`):
`@TestEnvironment(\.dismiss) private var dismiss: () -> Void` — a logged call
through a REAL environment value, and `@Shell`'s substitution for an
`@Environment` action on `Core` (see the transformation table). A live
instrument, not a mock, the `@TestFocusState` shape: the peer is
`private let name_storage = Environment(\.kp)` (an explicit field, never
generated wrapper sugar — the SILGen crash), the getter returns
`@TestAction`'s wrapper closure (`wrapperClosure` in `TestSupportMacros.swift`,
shared; arity payloads, `try`/`await` mirrored, the `@Sendable async` hop)
over `name_storage.wrappedValue` as `storage`, so `dismiss()` reads the same on
the host and on `Core`. Hosted, the actual `DismissAction`/`OpenURLAction` runs after
the log; unhosted the environment's default runs
(a no-op for these sealed actions). A user's own closure `@Entry` is
deliberately NOT in scope: it is theirs to inject with `.environment`, and
the mock is where its log goes. Required shape (thrown, family policy; peer
role stays silent): a stored instance `var`, a function-type annotation, no
initializer, and the key-path argument. Limit: anything callable without
labels forwards; a labeled action (`openWindow(id:)`) has no closure spelling
and stays verbatim on `Core`. `@Shell` substitutes only the key paths in
`StoredProperty.environmentActions` (`\.dismiss`, `\.openURL`); `keyPathArgument`
reads the attribute's argument as written. Locked by `TestEnvironmentExpansionTests` (two shapes),
the Shell test `testEnvironmentActionsBecomeTestEnvironmentOnCore` (the two
whitelisted key paths, a closure `@Entry` off the list and a value read left
verbatim), and
`TestEnvironmentTests` (the three shapes typecheck on a View and forward
unhosted). Hosted by `TestEnvironmentScenario` / `TestEnvironmentUITests`: a
`@Shell` sheet content whose `Core` dismisses itself — log
`isPresented true, dismiss, isPresented false, isPresented false` (the
sheet binding written back by SwiftUI after the REAL dismiss, twice as the
sheet finishes — identical on the 27.0 simulator and CI, so pinned) and the
close button gone.

## `@FlowUp`

### Contract

`@FlowUp var handleUrl: (URL) async throws -> Void`, attached inside a
user-written `extension EnvironmentValues` (the `@Entry` idiom — a macro
cannot introduce an extension, so the user writes it), declares an upward
closure flow: `.onFlow(\.handleUrl) { url in … }` registers a listener up a
preference channel, an ancestor's `.collectFlow(\.handleUrl)` collects every
listener below it into the environment, and `@Environment(\.handleUrl)`
reads one combined closure calling them all in order. Implementation:
`FlowUpMacro.swift` (accessor + peer roles, `validated`-throw family
policy); declaration plus the runtime in `Sources/CoreFlow/FlowUp.swift`.

### Runtime and generated surface

Runtime (stable, generic): `_FlowUpClosure<Closure>` — the listener box,
`===`/ObjectIdentifier equality, `internal(set)` payload array,
`@unchecked Sendable`; `_FlowUpCaller<Closure>` — one per collector, the
collector's single environment value for its whole life, holding the
current listener boxes (`internal(set)`), `===` equality,
`@unchecked Sendable`; `_FlowUpID<Tag, Closure>` — public init, internal
keypath to the caller; internal `FlowUpPreferenceKey<Tag, Closure>` (bare
wrapper-array value, append reduce), internal `FlowUpRegistration` and
`FlowUpAccumulator` modifiers — the accumulator keeps ONE caller in
`@State`, sets it into the environment on every pass, and writes the
collected boxes into it on a preference change; public `View.onFlow(_:_:)` / `collectFlow(_:)`
generic over a metatype-rooted keypath
(`KeyPath<EnvironmentValues.Type, _FlowUpID<Tag, Closure>>`, SE-0438).

Generated per flow, all in the anchor's expansion: the anchor's accessor —
the consumer surface, a genuine closure looping every listener with
`try`/`await` mirrored from the declared type (the forwarding loop's only
home; arity from the function-type syntax as `a0, a1, …`). Deliberately NO
logging in the combined closure: `@FlowUp` is production plumbing, and a
sink read plus a main-actor assumption on every call would make a test seam
part of the runtime contract (built, reverted 2026-09-15); a caller logs its
own `send` line where it wants evidence; a key enum that
is BOTH the `EnvironmentKey` and the per-name preference tag (one
`defaultValue` witnesses only `EnvironmentKey` — the preference key is the
runtime generic — and is a stored `static let` of one empty
`_FlowUpCaller`, legal because the caller is `@unchecked Sendable`, and
shared by every tree with no collector, which nothing writes; until
2026-11-15 the value was the bare wrapper array, whose default had to be a
*computed* static, a stored `static let` of the non-Sendable array being a
strict-concurrency error, verified); the
fileprivate settable entry over that key; and a same-named `static`
returning `_FlowUpID` — legal because static and instance members may share
a name, resolved without ambiguity in both keypath positions (verified
directly). The anchor's access level is copied onto the key enum and the
static (the static's return type names the key), so a public anchor
exports the flow; the entry stays fileprivate — keypaths carry the access
rights of where they were formed. A public key makes
`self[key.self]` writable by consumers; accepted — the accumulator
sets its own caller again on every pass.

The type in every generic position, the key's `_FlowUpCaller<…>`, the entry
and the static's `_FlowUpID<Key, …>`, is the LISTENER type and not the
declared one: the declared type without `@MainActor`, and without a
`@Sendable` beside it (`listenerType` in `FlowUpMacro.swift`). The anchor
keeps the declared type, so the closure a caller reads is still
`@MainActor`. A type without the bare name `MainActor` among its attributes
rides whole. See "The listener type of a main-actor flow" below.

### Semantics

- Registration is identity-stable: `.on`'s modifier holds ONE
  `_FlowUpClosure` in `@State` (class-box-in-`State`, the `_TaskStorage`
  pattern) and refreshes its payload each body — a render-phase write to a
  plain object. The preference value compares equal across waves; only a
  registration appearing/disappearing (including a structural identity
  reset — a genuine re-registration) fires the accumulator. Publishing is
  `transformPreference` append, so chained same-flow `.on` on one view
  keeps both registrations under either nested-preference semantics.
- The combined closure captures the collector's caller and reads its
  listener list, and each payload, at call time — never stale. A closure
  held longer than one pass (a `.task`, a delegate, a stored callback)
  reaches a listener registered later and stops reaching one that left.
  Until 2026-11-15 it captured the listener ARRAY at read time, so such a
  holder called the listeners of that pass forever; measured in a hosted
  app, a `.task` created on the first pass emitted to nobody. Measured
  with the caller, same app: that task is heard, from a cold launch too;
  listeners removed and put back twice, the held closure reached each new
  set and nothing while there was none; `FlowUpHeldUITests` pins it. The
  caller is one object for the collector's life, so a registration
  appearing no longer changes the environment value. Whether the readers
  of a flow are recomputed less for it was not measured. Zero listeners,
  or no accumulator installed, is the no-op.
- Nested collectors of one flow are the user's responsibility (owner,
  2026-11-15). The README states the intent, nesting shadows and the
  nearest wins; nothing checks it and no test covers it, before the
  caller object or after, on purpose.
- A flow is collected at the top of the app (owner, 2026-11-18,
  hypermodular F119): every `.collectFlow` in the `App`'s `body`, after
  the modifiers that set the dependencies, so each of them sits inside
  every collector. The README's event-bus section and the skill's table
  say so. A caller that is not under a flow's collector reads the no-op.
- Non-`Void` returns are diagnosed (no single combined result); first
  thrown error aborts remaining listeners; `async` runs sequentially in
  registration order; sibling order is preference-traversal order,
  documented as unspecified.
- Main-actor contract: register and invoke on the main actor.
  `_FlowUpClosure` and `_FlowUpCaller` are `@unchecked Sendable` backed by
  that contract, and
  the claim is REQUIRED: a `@MainActor`-typed flow makes the accessor's
  returned closure isolated, and sending the array into it is a
  region-isolation error without Sendable (found by a compiled probe that sent the array into a `@MainActor` flow). Per-flow enforcement is on
  the caller's side: a flow declared `@MainActor (URL) -> Void` hands a
  caller a `@MainActor` closure, and a call from a function that is not on
  the main actor is `call to main actor-isolated function in a synchronous
  nonisolated context` (consumer probe, 2026-12-20). A listener carries no
  annotation, see the next section.
- Required shape (thrown, family policy; peer role stays silent): stored
  instance `var`, function-type annotation (found under type attributes),
  `Void` return, no initializer, no accessors. A lexical-context check
  refuses attachment inside an extension of anything but
  `EnvironmentValues`; empty lexical context (top level) falls through to
  the compiler's own errors on the generated `static`.

### The listener type of a main-actor flow

Since 2026-12-20 a listener of a flow declared `@MainActor` is a plain
function, `(URL) -> Void`, and the closure a caller reads stays
`@MainActor (URL) -> Void`. Through 1.4.3 the declared type rode verbatim
into every generic position.

What that cost, measured with Swift 6.4.4 in a scratch consumer package.
`onFlow` takes the listener as the generic `Closure`,
so a closure literal is typed as a plain function first and then converted
to `Closure`. To a `@MainActor` type the conversion is the warning

```text
converting non-Sendable function value to '@MainActor @Sendable (CGFloat, Double) -> ()' may introduce data races
```

at every listener written as a plain closure: with a capture list too, for
an `async throws` flow and for one with no arguments, in a module with the
main-actor default (`.defaultIsolation(MainActor.self)`) and in one without.
A listener that spelled the isolation, `{ @MainActor offset, duration in … }`,
and a method reference, `.onFlow(\.run, layers.move)`, were clean. A flow
declared with no `@MainActor` never warned. This package's own
`.onFlow(\.flowMain) { _ in }` in `FlowUpTests` carried the warning.

A plain listener type has nothing to convert. Measured after the change,
same toolchain:

- `FlowUpTests.swift` builds with no warning. Built against the macro of
  1.4.3, the same file has four, at the three plain closures on a main-actor
  flow and at `{ @MainActor in try await target.save($0) }` on the flow
  declared `@MainActor @Sendable`, and `aMainActorFlowHasAPlainListenerType`
  fails with three issues.
- A scratch consumer, the flows `public` in one module and the listeners in
  another, compiles with no warning from the flows in both isolation modes:
  a plain closure with and without a capture list, `async throws`, no
  arguments, a flow declared `@MainActor @Sendable`, a listener that still
  spells `@MainActor`, the method references `layers.move` and `layers.save`,
  and a stored `@MainActor (CGFloat, TimeInterval) -> Void` value. The two
  spellings that were clean on 1.4.3 keep compiling.

Why it is safe. Measured: `onFlow` is main actor-isolated, as a method in
an extension of `View`. Called from a `nonisolated` function it does not
compile, `non-Sendable 'some View'-typed result can not be returned from
main actor-isolated instance method 'onFlow' to nonisolated context`. So a
listener is registered on the main actor. Read off the code: the one place
a listener is called is the combined closure, which is `@MainActor` for
such a flow, and a closure literal written in a `body` takes the main actor
from where it is written, so it may touch the view's state. Hosted:
`FlowUpMainActorUITests`, a plain closure that writes a `@TestState`.

Only the bare name `MainActor` is dropped. Another global actor rides
whole. Dropped, its listeners would be plain closures that take the main
actor from the `body` they are written in, and the combined closure would
call them from the other actor. The boxes are `@unchecked Sendable`, so
nothing would report that race. A qualified
`@_Concurrency.MainActor` is not seen, the package's syntax-only rule, and
rides whole with the warning (measured, 2026-12-20).

`@Sendable` beside `@MainActor` goes with it, since a main-actor function
type is `Sendable` already. Left alone on the listener type it breaks both
spellings, measured on a flow declared `@Sendable (Int) -> Void`: a plain
closure that writes main-actor state gets `converting non-Sendable function
value to '@Sendable (Int) -> ()' may introduce data races` and `main
actor-isolated property 'count' can not be mutated from a Sendable closure`,
and a listener that spells `@MainActor` does not compile, `converting
function value of type '@MainActor @Sendable (Int) -> ()' to '@Sendable (Int)
-> ()' loses global actor 'MainActor'`. A flow declared `@Sendable` alone is
not changed and keeps those diagnostics.

### Rejected shapes and dead ends (all compiler-verified)

- Actor-aware overloads of `onFlow`, in place of the listener type
  (2026-12-20). One overload over a parameter pack, `_ closure: @escaping
  @MainActor (repeat each Argument) -> Void`, does not compile where it
  hands the closure to the generic registration: `cannot fully abstract a
  value of variadic function type '@MainActor @Sendable (repeat each
  Argument) -> ()' because different contexts will not be able to reliably
  agree on a calling convention; try wrapping it in a struct`, the error
  recorded under `LazyQuery`. Overloads of a fixed argument count compile,
  resolve with no ambiguity against the generic `onFlow`, and are clean
  (three were built: no arguments, two arguments, and one argument `async
  throws`). They take one overload per argument count and per effect,
  sixteen for up to three arguments, and a flow past the last one gets the
  warning back with nothing to say why.
- The main-actor default on the consumer's module does not remove the
  warning (same four warnings with `.defaultIsolation(MainActor.self)` as
  without, measured on the macro of 1.4.3). The `body` is on the main actor
  either way. The warning is about the closure's type.
- Anchoring in `extension View` (named per-flow funcs) is impossible: a
  generated peer *type* there fails — `type 'X' cannot be nested in
  protocol extension of 'View'` — and the environment entry cannot be
  generated from any anchor (`macro expansion cannot introduce
  extension`), while a second invocation could not name the first's
  generated declarations (cross-expansion rule).
- Delegating storage to native `@Entry` fails at compile time: `'@Entry'
  macro can only attach to var declarations inside extensions of
  EnvironmentValues, …` — an expansion buffer's lexical context lacks the
  original enclosing extension, so any inner macro that inspects its
  surroundings refuses. Hand-rolled key + entry is the design.
- A `FlowUpClosures` protocol and a per-name container struct were built
  and removed: once the container is pure data, `_FlowUpID`'s generic
  parameters carry identity + closure type with zero contract surface, and
  the tag merged into the environment key enum.

### Verification

`FlowUpExpansionTests` owns expansion snapshots (effects, zero-arg, public
access copy, a `@MainActor` type, `@Sendable` beside it, and a `@Sendable`
type that rides whole) and the five diagnostics. `FlowUpTests` owns
the PUBLIC surface compiled, nothing more: every flow shape's empty default
is a no-op (`EnvironmentValues().flowX(…)`), `.onFlow`/`.collectFlow`
typecheck in a body for `(Int)`, `()`, `async throws`, `@MainActor`, and
`public` flows, every spelling of a listener on a main-actor flow typechecks
(`MainActorListeners`: a plain closure, one that spells `@MainActor`, a
method, each sync and `async throws`), and the listener type of a main-actor
flow is the plain function type, read through the generic signature `onFlow`
has. A warning does not fail a test, so "no warning" is read off the build
log of that file. The earlier compiled behavior tests built `_FlowUpClosure`
boxes and wrote the internal keypath — implementation-detail tests, removed;
behavior is hosted: `FlowUpUITests` (order, a late listener, and isolation —
a same-shaped second flow whose `other` leaf stays silent) and
`FlowUpThrowsUITests` (the first listener logs and throws, the second is
never called — first-throw-aborts and, by the same evidence, sequential
execution), `FlowUpHeldUITests` (a closure a `.task` holds from its
first pass reaches the listeners that are there when it calls, through
their removal and return), and `FlowUpMainActorUITests` (a plain closure
hears a `@MainActor` flow and writes the view's state). Measured once in a scratch hosted app on the iOS 27.2
simulator, not locked in `CoreFlowHosted`: a listener in a
`NavigationStack`'s first screen is called by an emit from a screen pushed
over it, a listener in the first `TabView` tab by an emit from the second,
and a root modifier `.onChange(of: scenePhase) { scenePhaseChanged($1) }`
below the accumulator delivered `active, inactive, background, inactive,
active` to a listener across a Home press and return, and `.onOpenURL {
deeplink($0) }` in the same modifier delivered a link the system opened, with
the app running and from a cold launch. The README's "System
events" section rests on these: one forwarding modifier at the root for
`.onOpenURL` and `scenePhase`, the handling in a listener a scenario can
drive. Payload-read-at-call-time is a design fact (the registration
refreshes its payload each body), not locked. Consumers reading the flow
re-render on every collector render (closure value, never equal); see
`Hosted scenarios` for what is and is not measurable.

## `@Capability`

### Contract and generated surface

This `member` macro generates a `Capability` typealias and a computed
`capability` property containing exactly the operations a consumer may use, not
the whole source object—Scott Wlaschin's capability-based design ("Designing
with capabilities", fsharpforfunandprofit.com/cap). Entry, collection, and
rendering all live in `Sources/CoreFlowMacros/CapabilityMacro.swift`.

Capability does not use `StoredProperty`: it collects computed properties and
methods, while that shared model describes stored declarations. This difference
also explains why Capability works on an extension as well as a struct, class,
or actor; extensions may declare computed members but never stored properties,
so the same attachment would give Flowable nothing to collect.

### Eligible members

| Declaration | Result |
|---|---|
| computed property with explicit result type | value of that type |
| instance method | closure with labels removed, effects retained, omitted return becoming `Void` |
| `private`/`fileprivate`, `static`/`class` | skipped |
| stored property, including observer-only storage | skipped |
| initializer or subscript | skipped |
| `mutating` method | skipped |

Computed properties need explicit types because the macro sees syntax, not type
information. Mutating methods are excluded because Swift cannot form the needed
closure reference: `error: cannot reference 'mutating' method as function
value` (verified directly).

### Shape and evaluation rules

Multiple members form a labeled tuple; one collapses to its bare type/value
because Swift has no one-tuples. Zero emits the package diagnostic—there is no
useful empty capability. `collectCapabilityMembers` walks
`decl.memberBlock.members`, appending eligible bindings and methods as visited;
the renderer maps that array unchanged, so tuple fields and values follow source
order.

The getter evaluates computed properties when building the capability, while
method closures remain connected to the source instance. Verified at runtime:
after incrementing the source, a cached capability's `doubled` stayed `0`; a
fresh `counter.capability.doubled` returned `2`. Re-read the property when current
computed values matter.

### Sendability

Generated closure fields deliberately omit `@Sendable` — verified directly,
both ways. Adding it unconditionally rejects non-Sendable captures: `error:
converting non-Sendable function value to '@Sendable () -> Void' may introduce
data races`. Omitting it
still permits cross-task/actor use when Swift 6 region checking proves the tuple
construction safe; that check happens where the capability value is built,
independent of the field's declared closure type. This is not an unconditional
Sendable guarantee.

### Generic-method limit and verification

Generic methods work when contextual inference specializes the reference
without exposing a placeholder in the tuple field type. A signature whose
emitted type text needs that placeholder outside its scope is an unguarded
limitation, not specially diagnosed.

`CapabilityExpansionTests` owns expansion and diagnostic coverage, including
extension attachment, effects, one/many/zero shapes, and access;
`CapabilityTests` compiles a `@Capability` class and locks the
cached-versus-fresh behavior above.

## `#pick`

### Contract and overload model

`#pick(from: value, \.a, \.b)` is an expression macro. One `PickMacro`
implementation backs arity-generic overloads for one, two, and three sources;
each reads a flat argument list whose repeated, predeclared `from:` labels mark
source-pack boundaries. Implementation lives in `PickMacro.swift` and
`KeyPathPick.swift`.

### Labels, renaming, and order

The expansion constructs a labeled tuple in written order, but the parameter-
pack return type cannot carry element labels. Callers therefore read a multi-
pick result positionally (`.0`, `.1`), even though expansion output contains
labels.

An arbitrary argument label such as `total:` cannot rename one pack element:
argument labels
match declared parameters, and a pack is one parameter. The `=>` operator
instead creates a real expression of the same KeyPath type; the macro reads its
rename syntax without evaluating it. `from:` is different because it is part of
the declared overload and separates source packs.

Each distinct source expression is bound once as `__v0`, `__v1`, … in order of
first appearance, even when reused across groups. Output fields follow the
written pick order, not the source type's declaration order.

### Toolchain and nesting limits

Bare tuple sources work because tuple KeyPaths are live on the pinned toolchain;
older Swift versions require verification. Tests also lock heterogeneous tuple
paths, including the ordinary
`WritableKeyPath<(a: Int, b: String), Int>` shape.

Two nested calls resolving to the same declared overload fail with `error:
recursive expansion of macro 'pick(from:_:)'`; split them into statements.
Different-arity nesting works. The recursion guard keys on resolved-overload
identity, not macro spelling or shared implementation type.

### Diagnostics and verification

Duplicate labels diagnose as `#pick: duplicate field label 'limit' — rename
this pick` with Fix-It `rename to "limit2"` (the concrete label varies). Parser
diagnostics also reject non-KeyPath picks and non-literal rename operands; keep
their exact source-tested spelling in `PickExpansionTests`.

`PickExpansionTests` owns expansion, ordering, renames, tuple sources, diagnostics,
and Fix-Its. `PickTests` owns compiled overload resolution, positional
results, tuple KeyPaths, and nesting behavior.

## `Reflector`

### Contract and implementation

`Reflector` is ordinary runtime Swift, not a macro. The enum in
`Sources/CoreFlow/Experimental/Reflector.swift` exposes one function,
`public static func fieldNames<T>(of: T.Type) -> [String]`, because field-name
reflection naturally complements Flowable's generated `InFlow`.

The caller supplies only `T.self`. The function allocates one uninitialized
`T`, reflects `p.pointee`, collects `children.compactMap(\.label)`, and
deallocates the pointer without initializing or deinitializing its pointee.

### Safety boundary

Current Mirror behavior obtains field labels from metadata, and Reflector never
requests a child's `.value`. This has been verified for value types containing
class references, closures, and arrays. The function still reflects storage
that was never initialized: treat it as an implementation-dependent runtime
technique, not a general Swift memory-safety guarantee.

The top-level value-type requirement is enforced at runtime with
`precondition(!(T.self is AnyClass), ...)`. Swift has no generic “not a class”
constraint, and a marker protocol cannot include tuples. The same language gap
allows a final class to conform to `View`; “views are structs” is convention,
not compiler enforcement.

A top-level class traps because Mirror attempts a `CustomReflectable` cast using
an invalid uninitialized reference. The guard concerns `T` itself, not its
fields: structs containing class, closure, or array fields succeeded in direct
verification under the implementation-dependent caveat above.

### Flowable relationship and access

`Reflector.fieldNames(of: Point.InFlow.self)` reports real names because
`InFlow` is labeled. An unlabeled tuple reports positional labels (`.0`, `.1`)
rather than failing; `InFlow` is the intended field-name target.

A top-level private or fileprivate Flowable type restricts its generated
members. In particular, `InFlow` on a private `Point` is accessible only inside
Point or its extensions, not generally from elsewhere in the file. Same-file
external access requires a non-private Point (or a reference inside Point/an
extension).

`ReflectorTests` owns runtime labels for structs, one-field values, labeled and
unlabeled tuples, and Flowable integration. Direct source inspection owns the
public signature; the top-level class and reference-containing-field behavior
come from the recorded direct probes.

## Verified limitations

### Main-actor isolation of SwiftUI types

Any test suite touching a `View`-conforming type's members—including generated
`Core`—must be `@MainActor`. Verified directly through a real crash: `View`
conformance implicitly isolates the complete type to the main actor, so a
nonisolated swift-testing `@Test` crossing that boundary traps with `SIGTRAP`
under Swift 6 strict concurrency, even just reading a computed property.
`ShellTests.swift` demonstrates the requirement; the logged-property family's
generated-surface tests follow it too.

### Macro-expansion name visibility

One macro expansion cannot name a declaration introduced by another expansion;
same-expansion copies are legal. The Shell preview section owns the five-way
evidence and control case. A generated nested type fails in an ordinary file-
scope type position, while the verified hand-written extension position
`extension Card.Core` resolves it. Put generated names behind expressions or
`some View`, and preview Core through an ordinary hand-written scenario.

### Syntax-only host and wrapper detection

Macros receive syntax, not semantic conformance information. Shell recognizes
bare `View`/`ViewModifier` inheritance and bare known wrapper identifiers; it
cannot see extension conformance, typealiases or protocol compositions, or
qualified spellings such as `SwiftUI.View` and `@SwiftUI.State`. Qualified and
unknown wrappers therefore follow the verbatim fallback. Package-wide
invariants and Shell retain `coreConformance`, the pinned swift-syntax `603.0.2`
evidence, and local consequences.

### Macro-generated code coverage

Verified directly on this toolchain: Swift emits NO coverage instrumentation
for functions in macro-expansion buffers. `Core.body` has zero counters in the
profile data under every filename, so copied host logic cannot receive source-
line coverage credit. The gate is compiler emission, not source mapping; see the
rejected `#sourceLocation` recovery attempt below.

### Reflector's runtime boundary

Reflector obtains labels from uninitialized storage under current Mirror
behavior. Its verified value-type cases are implementation-dependent
observations, not a general Swift memory-safety guarantee, and a top-level class
is rejected at runtime. The Reflector section owns the full evidence and
overcorrection guard.

## Rejected designs and dead ends

### Delegating the host through `Core`

The delegation redesign was built, run green, and abandoned. It made Core the
single implementation: fields generated, logic hand-written in
`extension Host.Core`, and the host body generated as memberwise delegation
`Core(items: items, isPinned: $isPinned, …)`. The intended gain was exact line
coverage because executed logic would be hand-written source.

One important part worked: `extension Card.Core` compiles, so a hand-written
extension resolves the generated nested type even though an ordinary file-scope
type position does not. The complete design still failed:

- production Core carries `@TestState`, making host `@State` a dead template and
  the declaration a lie;
- the host has no visible body;
- live channels that do not fit memberwise construction silently disappear—for
  example, a bare QueryResult input cannot carry Query's `fetchError`, so
  production Core would read nil;
- hoisting all truth to the shell unravels on sealed `FocusState.Binding`,
  unhoistable `@GestureState`, and lost Core-owned logging.

Ruling: production keeps its hand-written host logic; `@Shell` copies that logic
onto the test twin. Exact copied-body coverage awaits compiler instrumentation
of expansion buffers.

### Generating an extension or mirror macro

A mirror macro is impossible in every attempted form. The exact compiler error
is `macro expansion cannot introduce extension`, barring any macro role from
emitting the required `extension Host { ... }`. No expansion has both necessary
powers: the one that sees extension members cannot emit the host extension, and
one that could emit the relevant declaration cannot see sibling source.

Ruling: do not retry a mirror or composite-extension design. The verified
success of a hand-written `extension Card.Core` does not imply a macro can emit
that extension.

### Recovering copied-body coverage with `#sourceLocation`

Wrapping copied logic in `#sourceLocation(file:line:)` was tried around the
member and inside its braces, with `formatMode: .disabled` and dump-verified
anchors. The directive was accepted and remapped locations correctly but did
nothing to coverage: there were no emitted regions or counters to remap.

Ruling: do not retry from macro code. Compiler-side coverage instrumentation for
expansion buffers is the prerequisite.

### Generating binding-wiring models

Generating a binding model was rejected because the few situational lines belong
at the test's use site. Verified constraints if revisited:

- attached macros expand inside another macro's generated code — UNLESS the inner macro inspects its lexical context: an expansion buffer's lexical context does not contain the original file's enclosing declarations, which is why native `@Entry` refuses to expand from generated code (see `@FlowUp`);
- a generated model class needs explicit `@MainActor` because a nested type does
  not inherit the enclosing View-conformance isolation;
- the observable class must be a sibling of Core, not nested inside it;
- doubly nested `@Observable` type-checks but fails at link with a missing
  Observable conformance descriptor—one level of macro-generated nesting is the
  compiler's limit in this verified shape.

Ruling: tests write `.constant`, `Binding(get:set:)`, or a file-scoped
`@Observable @MainActor` model shaped by that test.

### Intercepting receiving-side focus bindings

PROBED (2026-09-15, 27.0 simulator) — a fabricated `FocusState<Value>.Binding`:
the type is `@frozen` with one stored `_binding: Binding<Value>`, so
`unsafeBitCast` from a `Binding(get:set:)` is layout-guaranteed and reads/
writes through the backing binding (unit-probed). Hosted it
is inert: with a child's `.focused(fake)`, a system tap never calls the setter
(nothing logged, twice), and a programmatic write through it moves no focus
(`typeText` found no keyboard focus). The modifier drives focus through
`FocusState`'s location, not the binding's accessors. Consequences: a
fabricated `$name` on `@TestFocusState` could not log system focus either,
and a `Core` holding a fabricated binding could only ever be unhosted. Not
kept. `$name` on `@TestFocusState` stays the REAL projection, and passing it
to a child IS the receiving-side story: `FocusBindingScenario` /
`FocusBindingUITests` hand `$isFocused` to a `FocusReceiver` declaring
`FocusState<Bool>.Binding` — a system tap and the child's writes through the
binding move focus both ways (typed text lands) and log nothing, the owner's
property write moves focus and logs `isFocused true` (passed twice, 27.0).

Receiving-side support for a host storing `FocusState<T>.Binding` was designed
and dropped. A native binding mutation (`name.wrappedValue = x`) executes inside
Apple's sealed type after the getter returns it; no macro role can intercept a
foreign member setter. Every parity-surface stand-in changes the declaration
type, construction label, or body spelling.

Ruling: focus instrumentation is owner-side only. A child needing focus receives
`.focused` at the owner's use site.

### Logged-property accessor and storage alternatives

Three alternatives were verified and rejected:

1. Accessor macros on `let` fail with `cannot expand accessor macro on variable
   declared with 'let'`; no macro role bypasses it.
2. Generated `@State` sugar on a storage peer breaks
   `@storageRestrictions(initializes:)` subsumption: the wrapper's own backing
   appears as an extra memberwise parameter.
3. An init-accessor property's inline default runs at the start of EVERY
   initializer, so a `let` storage peer double-initializes.

Ruling: use a `var` source, explicit `State<T>` peer, and the current init-
accessor design. All three observations were verified directly.

## Verification map

### Evidence levels

Use the lowest layer that can prove a claim, but never substitute a lower layer
for a higher one:

1. Source inspection proves implementation shape only.
2. Macro-expansion snapshots prove emitted syntax, whitespace, package
   diagnostics, and Fix-Its.
3. Real compilation proves type checking, overload resolution, synthesized
   initialization, isolation, macro stacking, and generated-member usability.
4. Runtime tests prove mutation, forwarding, cancellation, reflection, and
   ordering outside SwiftUI installation.
5. Hosted scenarios/UI tests prove DynamicProperty installation, environment
   injection, focus, gestures, lifecycle, and real interaction.
6. Binary, SDK, consumer-package, and compiler probes prove optimizer
   elimination, interface parity, dependency identity, and toolchain limits.

Plausible expansion is not compilation; compilation is not hosted SwiftUI
behavior.

### Claim-to-owner map

| Claim | Required evidence | Current owner |
|---|---|---|
| emitted syntax/formatting | expansion snapshot | the macro's syntax/expansion suite |
| diagnostic text, anchor, Fix-It | exact expansion diagnostic | the macro's syntax suite |
| generated declarations compile | real compiled test | the API's end-to-end suite |
| synthesized memberwise initialization | compiled probe/test | `ShellTests`, `QueryResultTests`, `TestStateTests`, `TestActionTests` |
| overload resolution and tuple KeyPaths | compiled end-to-end test | `PickTests` |
| wrapper SDK parity | pinned swiftinterface inspection plus compiled use | Shell/QueryResult evidence |
| logging order, focus, environment installation | hosted scenario/UI test | `CoreFlowHosted` (`TestStateUITests`, `TestActionUITests`, `TestFocusStateUITests`, `TestAccessibilityFocusStateUITests`, `ShellCoreUITests`, `TestEnvironmentUITests`, `ViewModifierCoreUITests`) |
| MemoView rebuild-on-dependency and keep-otherwise, QueryView dependency gating, a `LazyQuery`'s arguments gating its query, a query set to a fixed result by name with no container, sectioned live/mock rendering, live `modelContext`, FlowUp end to end, task teardown, hosted `Core` (`@TestState` + `@AppStorage`→`Binding` write-through), `@TestAction` logging, `@TestFocusState`, `@GestureState(reset:)` on `Core` | hosted scenario/UI test | `CoreFlowHosted` (one `*UITests` per scenario) |
| binding write-through | compiled/runtime test | `ShellTests`, `ShellCoreUITests` |
| task replacement and teardown | hosted scenario/UI test | `UnstructuredTaskUITests` (assign, clear-to-`nil` cancels, teardown cancels) — the box is never tested directly, only through its wrapper |
| reflection labels | runtime test | `ReflectorTests` |
| package identity | scratch consumer resolution | recorded SwiftPM resolve probe—not a test suite |
| release elimination | optimized binary inspection | recorded release probe—not a test suite |
| compiler limitation/dead end | minimal direct probe and exact output | `Verified limitations` / `Rejected designs and dead ends` |

Exact API owners:

- `FlowableExpansionTests` owns Flowable expansion and diagnostics;
  `FlowableTests` (compiled) calls the generated `init`, `makeFlow(_:)`, and
  `InFlow` for the many- and one-field shapes.
- `ShellExpansionTests` owns Shell expansion/diagnostics; `ShellTests` owns compiled
  Core behavior; `QueryResultTests` owns query parity and initialization;
  `QueryViewTests` owns the QueryView surface compiled (the init
  typechecking in a body over a query made in place and over a fixed result, `$`
  closure re-propertification);
  `LazyQueryTests` owns the LazyQuery surface compiled (a member's
  arguments as its dependencies, the expression deferred until asked, both
  call forms typechecking in a body, a member set to a fixed result), its
  hosted behavior is `LazyQueryUITests`, and a fixed result's is
  `MockQueryResultsUITests`/`QueryViewSectionedUITests`;
  `LazyQueriesExpansionTests` owns the `@LazyQueries` expansion and
  diagnostics, and `LazyQueryTests` what it writes compiled (the generated
  initializer, `defaultQueries`, a sectioned service);
  `MemoViewTests` owns the MemoView surface compiled, its behavior is
  `MemoViewUITests`;
  `SectionedResultsMockTests` owns the sectioned-mock runtime behavior
  (sort order, title subscript, instance identity, seeding a `QueryResult`).
- `TestStateExpansionTests`/`TestActionExpansionTests`/`TestFocusStateExpansionTests`/`TestAccessibilityFocusStateExpansionTests`
  own the family's expansion;
  `TestStateTests` owns compiled seed/binding behavior; `TestActionTests`
  owns compiled action forwarding;
  `TestEnvironmentExpansionTests` owns `@TestEnvironment` expansion and
  `TestEnvironmentTests` its compiled surface; behavior is
  `TestEnvironmentUITests`;
  `UnstructuredTaskTests` owns task-macro and Shell re-expansion;
  `FlowUpExpansionTests` owns FlowUp expansion and diagnostics; `FlowUpTests`
  owns the public surface compiled (empty defaults, typechecking); behavior
  is `FlowUpUITests`/`FlowUpThrowsUITests`/`FlowUpHeldUITests`/
  `FlowUpMainActorUITests`.
- `CapabilityExpansionTests` owns Capability expansion and diagnostics;
  `CapabilityTests` (compiled) owns the runtime shape: computed values
  freeze at capture, method closures stay live on a class.
- `PickExpansionTests` owns pick expansion, diagnostics, and Fix-Its;
  `PickTests` owns compiled overloads, nesting, and tuple KeyPaths.
- `ReflectorTests` owns reflection runtime behavior.

XCTest and Swift Testing coexist in `CoreFlowTests`; `CoreFlowExpansionTests`
is XCTest only. `swift test --filter CoreFlowExpansionTests` runs every
snapshot, `--filter CoreFlowTests` every compiled suite. Filters match substrings;
report raw and relevant counts when a filter selects extra suites.

### Expansion and diagnostic comparison

1. Run the focused expansion test.
2. Copy actual expansion output; never reconstruct it by intuition.
3. Compare whitespace, access modifiers, and generated member order exactly.
4. Compare complete normalized diagnostics, including `error:` when the recorded
   form includes it.
5. Record deliberate normalization such as location, severity, or identifier
   omission.
6. Verify diagnostic line/column anchors at the relevant property or attribute.
7. Apply a Fix-It in a compiled probe when claiming that the fix compiles.
8. Run the real compiled owner whenever expansion changes affect callable shape.

Displayed generated-code blocks match locked expansions except for explicit
normalization. Compiler-output fences are quoted evidence, not prose to tighten.

## Maintenance checklists

### Change a stored-property macro

Start with `Repository map` → `Shared implementation and adding a macro`; that
section owns file, registration, and shared-renderer steps. Additional checks:

1. Put the rule in shared collection, parsed rendering, or verbatim rendering at
   the correct level.
2. Use `validatedProperties`/`collectStoredProperties`; do not fork collection.
3. Preserve raw `varDecl`/`binding` for verbatim paths.
4. Diagnose before rendering; assertions remain developer tripwires.
5. Update exact expansion/diagnostic tests and add real compilation for type or
   initializer behavior.
6. Run the Flowable, Shell, and LazyQueries owners when shared collection
   changes.
7. Run `CoreFlowHosted` for wrapper or generated-View changes.

### Change `@Shell`

1. Classify the declaration with the five-row transformation table.
2. Add a substitution only when it buys a log, injectable boundary, or bare
   value while preserving copied-body read surface.
3. Verify the live wrapper's SDK interface, ownership, initializer behavior,
   projection parity, hosted behavior, and event-channel consequence.
4. Preserve privacy diagnostics and `isPrivate` `(set)` behavior; unknown
   wrappers stay verbatim.
5. Test expansion, direct Core construction, synthesized initialization,
   write-through, zero-field Core, and copied members including static members.
6. Run hosted scenarios for focus, gestures, environment, or lifecycle changes.
7. Read the limitations and rejected designs before reviving an old approach.

### Change the logged-property family

1. Specify stored/computed shape, init accessor, storage peer, log peer,
   projection, access, and memberwise-init role.
2. Use explicit `TestLog()` storage; never generated Environment wrapper sugar.
3. Validate in accessor expansion and suppress duplicate peer errors.
4. Define deterministic payload text and exact logging point; never snapshot-log
   scheduler-owned getters or system focus movement.
5. Preserve action capture avoidance, effects, and ordered await behavior.
6. For tasks, verify replacement, self-assignment, and deinit cancellation.
7. For focus, preserve native projection and owner-side instrumentation.
8. Run syntax, compiled, lifecycle, Shell substitution, and hosted UI owners as
   required; keep View-touching suites `@MainActor`.

### Change an independent API

- **Capability:** keep collection separate from `StoredProperty`; verify source
  order, one/zero/many shape, effects, diagnostics, cached-versus-fresh values,
  and both sides before adding Sendable constraints.
- **FlowUp:** keep the anchor in `extension EnvironmentValues` and every
  per-name reference inside the one expansion; preserve the stable-wrapper
  registration, append-publishing, `@unchecked Sendable`, the stored
  `defaultValue`, and the listener type (only `@MainActor`, with a
  `@Sendable` beside it, leaves the generic positions; rebuild `FlowUpTests`
  and read its log for warnings); any change to the ID/keypath surface
  re-verifies metatype
  keypath inference and same-name static/instance resolution; hosted
  accumulator behavior is `FlowUpUITests` in `CoreFlowHosted` — rerun it.
- **Pick:** verify all source arities, expansion labels versus positional static
  results, rename non-evaluation, one-time source binding, written order, tuple
  KeyPaths, both nesting cases, diagnostics, and Fix-Its.
- **Reflector:** preserve the value-type precondition; run struct, tuple, and
  InFlow labels; any safety claim needs a direct probe and the implementation-
  dependent non-guarantee.

### Change a displayed expansion or diagnostic

Follow `Expansion and diagnostic comparison` above. Probe-compile every touched
Swift sample against the package; generated listings must match real expansion,
and diagnostic fences must match recorded output with normalization stated.

### Update the toolchain or dependencies

1. Update manifest ranges intentionally; run `swift package dump-package` and
   resolve the actual swift-syntax version.
2. Recheck pinned swift-syntax APIs and SwiftUI/SwiftData swiftinterfaces.
3. Re-run recorded limitations: generated-Environment crash, cross-expansion
   visibility, tuple KeyPaths, coverage counters, `#sourceLocation`, Observable
   nesting, and strict-concurrency isolation.
4. Run full package tests and `CoreFlowHosted`.
5. Change a limitation only when new evidence supersedes it; record both
   toolchains.

### Prepare a release

1. Run `swift build` and full `swift test`.
2. Run `sh test.sh` on each destination.
3. Re-run the recorded scratch-consumer resolution with
   `.product(name: "CoreFlow", package: "swift-core-flow")`.
4. Verify supported tools, tags/version instructions, and displayed dependency
   snippets.
5. Re-run optimized-binary inspection for unreachable internal Core: zero code,
   metadata, and conformance record.
6. Run README/AGENTS/SPEC consistency checks.
7. Confirm no temporary probes, generated drift, or review artifacts are tracked.
