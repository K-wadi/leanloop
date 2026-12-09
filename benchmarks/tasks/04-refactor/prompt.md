Move `getRequestHost`, `getRequestProtocol`, `getRequestURL` and `getRequestIP` out of `src/utils/request.ts` into a new module, `src/utils/request-origin.ts`. Move any private helpers that only they use along with them.

Keep the public API identical: all four must still be exported from `src/index.ts`. Update every import that needs it. Do not change behavior. Make sure the full test suite and the type check pass.

Dependencies are installed and there is no network access. Run tests with `pnpm vitest --run` and the type check with `pnpm typecheck`.
