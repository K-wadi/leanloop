Add an optional fourth parameter to `withServerTiming`: an options object `{ desc?: string }`.

- When `desc` is given, the `Server-Timing` entry that `withServerTiming` appends must include the description, formatted the same way `setServerTiming` formats it.
- The entry stored in `event.context.timing` must include `desc` too.
- Behavior without the new parameter must not change.

Add tests for the new behavior. Make sure the full test suite and the type check pass.

Dependencies are installed and there is no network access. Run tests with `pnpm vitest --run` and the type check with `pnpm typecheck`.
