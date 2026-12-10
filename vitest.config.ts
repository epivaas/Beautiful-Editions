import { fileURLToPath } from "node:url";
import { defineConfig } from "vitest/config";

// Only the "@/..." import alias of tsconfig.json, so tests can import modules that use it.
export default defineConfig({
  resolve: {
    alias: { "@": fileURLToPath(new URL(".", import.meta.url)) },
  },
});
