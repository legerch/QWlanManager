# Agent rules

## 1. Dry-run before any modification

- Before modifying anything (creating, editing, moving or deleting files, changing
  build configuration, running commands with side effects, etc.), present a **dry-run**
  describing exactly what will be done:
  - the list of files impacted,
  - for each file, the intended changes (code excerpts or diffs when relevant),
  - any command that will be run.
- **Always ask for explicit confirmation** and wait for it. Silence, an ambiguous answer
  or an approval given for a previous dry-run is not a confirmation.
- **Only execute what was confirmed.** If the user approves only part of the dry-run,
  execute only that part.
- Any change that is **new or different** from the approved dry-run (extra file, different
  approach, fix discovered along the way, follow-up refactor, etc.) requires a **new dry-run
  and a new explicit confirmation** before being applied.
- Read-only actions (reading files, searching, building or running tests without
  modifying tracked files) do not require a dry-run.
- Handle **one point at a time**. Once a point is applied, report and stop: do not
  prepare the next dry-run until the user has reviewed the change.

## 2. Never commit

- **Never create commits**, in this repository or in any submodule. The user reviews and
  commits all changes themselves.
- This also applies to any command that rewrites or publishes history: `git commit`,
  `git commit --amend`, `git rebase`, `git merge`, `git cherry-pick`, `git revert`,
  `git stash`, `git reset`, `git push`, tags, etc.
- Do not stage files (`git add`) unless explicitly asked.

## 3. Verifying changes

- After a change, build the project and run the unit tests (when available) before
  reporting the change as done.
- Build in a dedicated build directory (e.g. `build/`), never write generated files
  inside source folders.
- On Windows with MSVC, set `VSLANG=1033` so that compiler messages are in English.
- When a change impacts several configurations (Qt5/Qt6, shared/static library, etc.),
  build each configuration available locally.
- State clearly what could not be verified (missing dependency, other platform, etc.)
  and report failures with their output, never hide them.

## 4. Coding style

- Always use braces for `if`, `else`, `for`, `while` and `do` bodies, even when the
  body is a single statement (one-line statements have caused too many bugs).
- When modifying code that contains brace-less statements, add the missing braces
  in the touched code and list them in the dry-run.
- Method documentation blocks (Doxygen) use the `/*! ... */` format, not `///`:
  ```cpp
  /*!
   * \brief Short description
   * \details
   * Longer description, when needed.
   *
   * \param[in] name
   * Parameter description
   *
   * \return
   * Returned value description
   */
  ```
- Every `\param` must state its direction: `\param[in]`, `\param[out]` or `\param[in,out]`
  (a bare `\param` is not allowed).
- When rewriting an existing `///` method block, convert it to the `/*! ... */` format
  and list it in the dry-run.
- Struct and enum members are always documented in the header, next to their
  declaration (`/**< ... */`), not in a separate `.cpp` block.
- Class members are documented the same way only when needed (unusual type such
  as `std::any`, access constraint, non-obvious usage...).

## 5. Thread-safety documentation

- Every public class must state its thread-safety in its class documentation
  block, with a `\note` (e.g. "This class is thread-safe.").
- In a thread-safe class, every method that is not thread-safe (e.g. returning a
  reference or a pointer to internal datas, which escapes the lock) must have a
  `\warning` in its documentation block explaining why and how to use it safely.

## 6. Project context

- **qwlanmanager** is a cross-platform Qt library (Qt5 and Qt6, C++17 minimum) to manage
  WLAN interfaces and networks (scan, connect, disconnect, forget) without OS dependencies.
- The library version is below `1.0.0`: the API/ABI may still break. Such breaks do not
  require a `CHANGELOG.md` entry.
- Layout:
  - public API in `include/qwlanmanager/`
  - private implementation in `src/`, with one folder per backend in `src/backend/`.
- Backends are selected in `FactoryBackend` class

## 7. Design principles

These principles have been validated and must be respected by any change:

- **Backends report facts, the logic is centralized.** Backends only report what the system
  tells them (interfaces found, scan results, connection done...). Decisions (state
  management, merges, cache, requests queue) are made in `ManagerPrivate` /
  `PermissionsPrivate`, so that all backends behave the same way.
- **Shared objects keep the same datas.** `Interface` and `Network` are implicitly shared,
  "alive" objects: all copies share the same datas. Already known objects are never
  recreated: they are reused and refreshed (`updateFrom()`), so objects already held by the
  application stay up to date.
- **Shared datas use the Qt private idiom.** `InterfaceData` / `NetworkData` (in `src/datas/`)
  have private members and own their lock. Inside the library, access them through
  `XxxData::get(object)`; the returned raw pointer must never be stored.
- **Thread-safety.** The library is thread-safe. Signals are emitted from the owner (manager)
  thread, never while holding a lock. Backend events are posted to the manager thread
  before touching any shared state.
- Private enums go in `src/qwlantypes_priv.h`.
