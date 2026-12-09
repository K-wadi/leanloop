Rename the internal helper `canonicalPathname` to `decodeUnreservedEscapes` everywhere it appears in `src/` and `test/`. Keep its behavior exactly the same. Make sure the full test suite and the type check still pass.

Dependencies are installed and there is no network access. Run tests with `pnpm vitest --run` and the type check with `pnpm typecheck`.
