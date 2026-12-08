# Changelog

All notable changes to this project will be documented in this file.

## [0.8.0] - 2026-12-08

### Added
- **Deadline Overview**: Added a deadline overview to the backlog. (#165)
- **Home Deadline Indicator**: Added a deadline indicator to the home screen. (#173)
- **Tag Suggestions**: Pressing tab now selects the highlighted tag suggestion. (#164)
- **Floating Header Search**: Added a floating search to the backlog and projects headers. (#177)
- **Project Details**: Show a project's deadline and labels beside its name. (#179)
- **Command Queue**: Undoable commands now run through a queue and execute transactionally. (#166, #167)

### Changed
- **Task List Width**: Constrained the task list width. (#176)
- **Dependency Updates**: Bumped the Android build group. (#169)

### Fixed
- **Auto Scheduling**: Auto scheduling now works between days. (#175)
- **Parent Task Confirmation**: A parent task whose subtasks are planned now shows the confirm dialog. (#174)
- **Home Loading Indicator**: Switching to the home screen no longer always shows a loading indicator. (#172)
- **Done Column Animation**: Fixed an awkward animation in the done kanban column and centralised animation speeds. (#171)
- **Backlog Label Tabs**: Moved the label tabs below the filters. (#178)

### CI
- **Dependabot**: Added the Gradle ecosystem, hardened the config and ignored incompatible `google_fonts` majors.
- **Dependency Updates**: Bumped the GitHub Actions group. (#168)

## [0.7.2] - 2026-11-30

### Changed
- **Architecture Refactor**: Introduced a task domain boundary, moved task and history ownership and history loading into providers, created the `flutter_ext` workspace, improved refresh and async correctness and split files over the 300 line limit. (#150, #151, #152, #154, #155, #157, #158, #159, #160)
- **Dependency Updates**: Bumped `window_manager` to 0.6.0, `build_runner` and `freezed`. (#161, #162)

### Fixed
- **History Screen**: The history screen no longer modifies a provider while the widget tree is building. (#163)

### CI
- **Flutter CI**: Bumped the shared Flutter CI to v0.4.0.

## [0.7.1] - 2026-11-24

### Changed
- **Riverpod 3**: Migrated to Riverpod 3. (#144)
- **Freezed Models**: Moved the data models to freezed. (#145)
- **Analysis Rules**: Adopted `very_good_analysis` lint rules. (#142)
- **Dependency Updates**: Bumped the storage-system group. (#143)

### Fixed
- **Project Dragging**: Dragging a project to the second or last position no longer jumps it to the top. (#140)
- **Project Reload**: Dragging a project no longer reloads the whole page. (#141)

### CI
- **Security**: Integrated the dotactions security workflow. (#147)
- **Coverage**: Added a coverage report. (#146)

## [0.7.0] - 2026-11-17

### Added
- **Extended History Metrics**: Added more metrics to the history view.

### Changed
- **Filter Passthrough**: Polished filter passthrough behavior.
- **Refactor**: Moved generic components to the `flutter_ext` directory and simplified error handling in `getById` methods.

## [0.6.1] - 2026-11-09

### Added
- **Deadline Colors**: The due date label is now color coded. (#131)
- **Complete Parent Prompt**: Completing the last child task now prompts to complete the parent. (#128)

### Changed
- **Dependency Updates**: Bumped `toastification`. (#127)

### Fixed
- **In Progress Scheduling**: Moving a task to in progress now schedules it. (#130)
- **Task Project Removal**: Removing the project from a task works again. (#129)

### CI
- **Shared Actions**: Replaced the custom workflows with `dotsem/actions`. (#133)
- **Dependency Updates**: Bumped `github/codeql-action/upload-sarif`. (#126)

## [0.6.0] - 2026-10-29

### Added
- **Drag-and-Drop Polish**: Added swing animations, placeholder indicators, extended list drag boundaries, and right-click cancellation for tasks and projects.
- **Sub-task Linking**: Support linking existing standalone tasks into parent tasks as sub-tasks.
- **Form Shortcuts**: Added keyboard shortcuts for faster task and project creation and editing.
- **Task Modes**: Added filter modes for tasks.
- **Animation Controls**: Added an option in settings to disable animations across the application.

## [0.5.0] - 2026-09-20

### Added
- **Split Backlog By Labels**: Split backlog into separate lists based on labels.

### Changed
- **Desktop Overhaul**: Optimize desktop UI layout and interaction models.
- **Dialog Overhaul**: Streamline modals and integrate more controls into sidebars.

## [0.4.1] - 2026-08-03

### CI
- **Release Pipeline**: Fixed the failing release pipeline. (#56)

## [0.4.0] - 2026-08-03

### Added
- **Undo & Redo**: Undo and redo system for task actions.
- **Sub-tasks**: Hierarchical sub-task support and cascade completion.
- **Tags**: Support adding tags to tasks with inline autocomplete.
- **Grouped Settings**: Category-based settings navigation in a dedicated sidebar.

### Changed
- **Sorting Overhaul**: LexoRank continuous drag-and-drop sorting.
- **Architecture Refactor**: Modularized task provider into domain services.

## [0.3.0] - 2026-06-16

### Added
- **Widget Testing**: Initial test suite for major UI components.

### Changed
- **Migrate to Riverpod**: Replaced Provider/ChangeNotifier with Riverpod providers.
- **Core Logic Decoupling**: Moved repository and logic out of providers.
- **Improved Performance**: Implemented granular rebuilds for complex lists.
- **Unit Testing**: Increased coverage for core logic.

## [0.2.1] - 2026-05-27

### Added
- **Bulk Planning Bar**: Added a bar for planning several tasks at once. (#30)
- **Shortcut Navigation Menu**: Improved the shortcut navigation menu. (#29)
- **Keyboard Shortcuts**: Enhanced keyboard shortcuts. (#31)
- **Project Filter Indication**: Project screens now show when a project filter doesn't apply. (#28)
- **Overdue Prioritization Setting**: Added a setting to enable prioritization of overdue tasks. (#26)

### Fixed
- **Overdue Label**: A task before its due date no longer receives an overdue label. (#33)
- **Archived Projects**: Archived projects no longer show up in the project picker, and their tasks are hidden from the backlog and today view. (#32, #25)
- **Shortcut Overlay**: The esc key now works on the shortcut overlay. (#27)

## [0.2.0] - 2026-05-11

### Added
- **History**: View completed tasks and history overview across time ranges.
- **Statistics**: Analytics and statistics about task completion.
- **Dynamic Theming**: Manual toggle and system-based dark mode.

### Changed
- **Personalization**: Enhanced app customizability.

## [0.1.2] - 2026-04-27

### Added
- **Dynamic Window Title**: The window title now reflects the current screen.
- **Choice Dialogs**: Added destructive and warning dialogs.
- **App Icon & Title**: Added the app title and icon, plus a Linux desktop file install.

### Fixed
- **Task Duplication**: Fixed tasks being duplicated, including when a blocker with several blocked tasks is planned. (#14, #12)
- **Deadline Prioritization**: A task with a deadline is prioritized on top again. (#13)
- **Task Hierarchy**: Fixed a task hierarchy bug. (#11)
- **Unschedule Button**: Unscheduling a task now works and removes its status.
- **Linux & iOS Config**: Fixed icon lookup, installation mode detection and app config errors on Linux and iOS.
- **Window Subtitle**: The base subtitle is always shown.

### CI
- **Release Pipeline**: Fixed the failing release pipeline.

## [0.1.1] - 2026-04-15

### Added
- **Shared Filters**: Filters are now synced across pages, with an improved filter shortcut.
- **Unschedule Button**: Added an unschedule task button to the context menu.
- **Blocked Indicator**: Show an indicator when a task is blocked by a task located elsewhere.
- **Project Search**: Added a search bar to the project screen.
- **Deadline Inheritance**: A blocked task inherits the deadline from its blocker.

### Fixed
- **Navigation Keys**: Improved reliability of navigation keys in the backlog and projects screens.
- **Filter Dialog**: The filter dialog now inherits the sized dialog, and an applied filter no longer has a stray x padding.
- **Selected Date**: The selected date now updates when the day changes, and weeks start on Monday.
- **Completion Timer**: The task completion timer persists across screens.
- **Disposed Focus Node**: Fixed a focus node being disposed twice.
- **Windows Build**: Fixed the Windows build failing.

## [0.1.0] - 2026-03-20

### Added
- **Core Task Management**: Add, complete, and delete tasks.
- **Categories**: Organise tasks by projects.
- **Local Storage**: SQLite implementation for persistent data.
- **Basic UI**: Material Design implementation.
