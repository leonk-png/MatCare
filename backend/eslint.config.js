import eslint from "@eslint/js";
import tsParser from "typescript-eslint";

export default [
  eslint.configs.recommended,
  ...tsParser.configs.recommended,
  { files: ["**/*.ts"], languageOptions: { globals: { console: "readonly", crypto: "readonly", fetch: "readonly", Request: "readonly", Response: "readonly", URL: "readonly", TextEncoder: "readonly" } }, rules: { "@typescript-eslint/no-explicit-any": "error" } },
];
