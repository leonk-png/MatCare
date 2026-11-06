import { defineConfig } from "vitest/config";
import { cloudflareTest } from "@cloudflare/vitest-plugin";

export default defineConfig({
  plugins: [cloudflareTest({ configPath: "./wrangler.jsonc" })],
  test: { include: ["tests/**/*.test.ts"] },
});
