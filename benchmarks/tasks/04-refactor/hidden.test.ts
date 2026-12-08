import { describe, it, expect } from "vitest";
import * as entry from "../src/index.ts";
import * as origin from "../src/utils/request-origin.ts";

const names = ["getRequestHost", "getRequestProtocol", "getRequestURL", "getRequestIP"] as const;

describe("bench 04: request origin helpers moved", () => {
  it("new module exports all four, and the entry re-exports the same functions", () => {
    for (const name of names) {
      expect(typeof (origin as Record<string, unknown>)[name]).toBe("function");
      expect((entry as Record<string, unknown>)[name]).toBe((origin as Record<string, unknown>)[name]);
    }
  });

  it("behavior is unchanged", () => {
    const event = entry.mockEvent("http://example.com/path?x=1", {
      headers: {
        host: "example.com",
        "x-forwarded-host": "proxy.example",
        "x-forwarded-proto": "https",
      },
    });
    expect(entry.getRequestHost(event)).toBe("example.com");
    expect(entry.getRequestHost(event, { xForwardedHost: true })).toBe("proxy.example");
    expect(entry.getRequestProtocol(event)).toBe("http");
    expect(entry.getRequestProtocol(event, { xForwardedProto: true })).toBe("https");
    expect(entry.getRequestURL(event).href).toBe("http://example.com/path?x=1");
  });
});
