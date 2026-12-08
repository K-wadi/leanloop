import { describe, it, expect } from "vitest";
import * as path from "../src/utils/internal/path.ts";

const mod = path as Record<string, unknown>;

describe("bench 01: rename canonicalPathname -> decodeUnreservedEscapes", () => {
  it("exports the new name and not the old one", () => {
    expect(typeof mod.decodeUnreservedEscapes).toBe("function");
    expect(mod.canonicalPathname).toBeUndefined();
  });

  it("keeps the original behavior", () => {
    const fn = mod.decodeUnreservedEscapes as (p: string) => string;
    expect(fn("/%41b%2Dc")).toBe("/Ab-c");
    expect(fn("/%7euser")).toBe("/~user");
    expect(fn("/a%2Fb")).toBe("/a%2Fb");
    expect(fn("/caf%C3%A9")).toBe("/caf%C3%A9");
    expect(fn("/plain")).toBe("/plain");
  });
});
