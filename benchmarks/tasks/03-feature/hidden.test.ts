import { describe, it, expect } from "vitest";
import { mockEvent, withServerTiming } from "../src/index.ts";

type Timing = { name: string; dur?: number; desc?: string };

describe("bench 03: withServerTiming desc option", () => {
  it("adds desc to the header", async () => {
    const event = mockEvent("/");
    const result = await (withServerTiming as any)(event, "db", () => 1, { desc: "Load users" });
    expect(result).toBe(1);
    expect(event.res.headers.get("server-timing")).toMatch(/^db;desc="Load users";dur=\d/);
  });

  it("escapes desc like setServerTiming", async () => {
    const event = mockEvent("/");
    await (withServerTiming as any)(event, "db", () => 1, { desc: 'say "hi"' });
    expect(event.res.headers.get("server-timing")).toMatch(/^db;desc="say \\"hi\\"";dur=/);
  });

  it("stores desc in event.context.timing", async () => {
    const event = mockEvent("/");
    await (withServerTiming as any)(event, "db", () => 1, { desc: "Load users" });
    const timing = (event.context as { timing: Timing[] }).timing;
    expect(timing).toHaveLength(1);
    expect(timing[0]).toMatchObject({ name: "db", desc: "Load users" });
    expect(typeof timing[0].dur).toBe("number");
  });

  it("is unchanged without the option", async () => {
    const event = mockEvent("/");
    await withServerTiming(event, "db", () => 1);
    expect(event.res.headers.get("server-timing")).toMatch(/^db;dur=\d/);
  });
});
