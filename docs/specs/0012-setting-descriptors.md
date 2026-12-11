---
status: approved
pr: []
depends: []
supersedes: []
superseded_by: []
---

# 0012: Setting descriptors

## Why

- **Adding a setting touches 3 places in 2 files.** A `defaultX` const, a `keyX` const, a getter in `SettingsState` and a setter in `SettingsNotifier`, tied together only by naming. Forgetting or mistyping one compiles fine.
- **Key, default and type drift apart.** `defaultFilterInteractionMethod` is dead because its getter hardcodes `cycle`, and several other defaults are repeated inline. The wrong default is invisible to the compiler.
- **`settings_provider.dart` is near the 300-line limit**, and almost all of it is per-setting boilerplate.

## Scope

In:

- A typed `Setting<T>` descriptor (key, default, decode, encode) with one factory per value type in use.
- One file defining every setting as a static member of a holder class.
- Generic `SettingsState.get` and `SettingsNotifier.set` that replace every per-setting getter and setter.
- Migrate all call sites and tests, delete the per-setting getters, setters and constants.

Out:

- Registering all settings in a list (reset to defaults, export, uniqueness check). Nothing needs it today.
- Renaming or changing any persisted key, default or stored string format.
- Moving `Absorption` and `RightPanelPresentation` out of `settings_constants.dart`.
- Settings UI, the `settings` table and `IKeyValueRepository`.
- Code generation of any kind (`CLAUDE.md` bans it).

## Design

### Descriptor with typed factories, not codegen or `noSuchMethod`

Dart cannot synthesize a getter and setter per setting without codegen or giving up type safety. A descriptor carries the type instead: `state.get(Settings.compactMode)` returns `bool`, and `notifier.set(Settings.compactMode, 'x')` does not compile.

`Setting<T>` lives in `lib/features/settings/domain/setting.dart`. It is built only through static factories, each fixing `T`:

| Factory | `T` | Used by |
|---|---|---|
| `Setting.boolean(key, fallback)` | `bool` | flags such as `compactMode` |
| `Setting.integer(key, fallback)` | `int` | `maxPlanningDays`, `firstDayOfWeek`, `historyRetention`, `taskCompletionDelay` |
| `Setting.decimal(key, fallback)` | `double` | `taskGradientWidth` |
| `Setting.text(key, fallback)` | `String` | `defaultStatsPeriod` |
| `Setting.optionalText(key)` | `String?` | `defaultProjectId` (fallback is `null`) |
| `Setting.enumerated(key, values, fallback)` | `E extends Enum` | `ThemeMode`, `FilterInteractionMethod`, `Absorption`, `RightPanelPresentation` |

- Enums need their `values` to decode, so `enumerated` takes the list. A runtime `switch (T)` was rejected because it cannot decode enums.
- Decoding reuses `KeyValueMapUtils` (`getBool`, `getInt`, ...) so the parsing rules stay in one place. Encoding stays as today: strings as-is, enums by `name`, everything else `toString()`.
- Factories are `static` methods, so the settings are `static final`, not `const`.

### Definitions in a separate file from the type

`Setting<T>` is the mechanism. The settings are data. They live in `lib/features/settings/domain/settings.dart` as `abstract final class Settings`, one `static final` line each, with the existing key string and fallback. Adding a setting is one line in that file, plus its UI.

### Generic get and set

- `SettingsState.get<T>(Setting<T>)` decodes from the in-memory map and returns the fallback when the key is missing or invalid.
- `SettingsNotifier.set<T>(Setting<T>, T)` keeps today's behaviour: update state first, then write through the per-key serial queue.
- For `Setting<String?>`, setting `null` deletes the key. The separate `_delete` path folds into `set`.
- `SettingsState.taskPrefs` stays: it is derived from three settings, not a setting itself.

## Risks

- R1: A migrated key string or fallback differs from today's, silently resetting or changing users' stored settings.
- R2: Setting a `String?` setting to `null` stores the string `"null"` instead of deleting the row.
- R3: Per-key write ordering (the `_writeQueues` logic) regresses in the move to a generic `set`.
- R4: A fallback is changed by accident while collapsing the inline defaults (`Absorption` decodes unknown values to `replace` but defaults to `append`).

## Plan

1. test(settings): `Setting` factories decode, fall back and encode per type, including enum and `String?` null-deletes (`test/features/settings/domain/setting_test.dart`)
2. feat(settings): add `Setting<T>` with all six factories (`lib/features/settings/domain/setting.dart`)
3. test(settings): pin every setting's key and fallback in one explicit list (`test/features/settings/domain/settings_test.dart`)
4. feat(settings): define all settings, carrying over every current key and fallback (`lib/features/settings/domain/settings.dart`)
5. feat(settings): add generic `get` and `set` (`settings_provider.dart`)
6. refactor(settings): migrate call sites and tests to `get(Settings.x)` and `set(Settings.x, v)`, delete the per-setting getters, setters and constants, keep the two enums (`settings_constants.dart`, `settings_provider.dart`, all callers)

## Verification

- R1: the pin test in step 3 lists every key string and fallback explicitly, compared against the pre-migration values.
- R2: the `Setting` test in step 1 and a notifier test that `set(optionalText, null)` removes the row.
- R3: existing notifier write-queue tests keep passing unchanged; add one if none covers same-key ordering.
- R4: the pin test covers each fallback, including `Absorption.append`, `FilterInteractionMethod.cycle` and `ThemeMode.system`.

## Assumptions

- No list of all settings is needed. The pin test is an explicit list, which also exposes duplicate keys.
- The call-site churn (`s.compactMode` becomes `s.get(Settings.compactMode)`) is accepted, so no thin getters are kept.
- `Setting` and `Settings` go in a new `domain/` folder under `features/settings`, matching other features.
