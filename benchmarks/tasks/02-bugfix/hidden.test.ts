import { describe, it, expect } from "vitest";
import { getQuery, mockEvent } from "../src/index.ts";

describe("bench 02: '+' in query strings decodes to a space", () => {
  it("in values", () => {
    expect(getQuery(mockEvent("/?q=hello+world"))).toEqual({ q: "hello world" });
  });

  it("in keys", () => {
    expect(getQuery(mockEvent("/?first+name=Ada"))).toEqual({ "first name": "Ada" });
  });

  it("in both, with other params", () => {
    expect(getQuery(mockEvent("/?a+b=c+d&x=1"))).toEqual({ "a b": "c d", x: "1" });
  });
});
