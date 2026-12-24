import { defineConfig } from "oxfmt"

/**
 * @summary Configuration of Oxfmt.
 * @description Formats all TypeScript, JSON and Markdown files.
 * @see {@link https://oxc.rs/docs/guide/usage/formatter}
 */
export default defineConfig({
    semi: false,
    useTabs: false,
    tabWidth: 4,
    printWidth: 120,
    singleQuote: false,
    trailingComma: "all",
    arrowParens: "always",
    bracketSpacing: true,
    sortPackageJson: false,
    overrides: [
        {
            files: ["**/*.{json,json5,jsonc}"],
            options: {
                trailingComma: "none",
                printWidth: 80,
            },
        },
        {
            files: ["**/*.{yml,yaml}"],
            options: {
                tabWidth: 2,
                printWidth: 80,
            },
        },
    ],
    ignorePatterns: [
        "/.idea/",
        "/.vscode/",
        "/.vs/",
        "/.cursor/",
        "/**/node_modules/",
        "/**/dist/",
        "/**/out/",
        "/**/build/",
        "/**/*.tsbuildinfo",
        "/**/*.js",
        "/**/*.cjs",
        "/**/*.mjs",
        "!/**/postcss.config.js",
        "/**/*.env*",
        "!/**/.env.example",
        "/apps/",
        "/**/*.DS_Store*",
        "/**/*.ini*",
    ],
    endOfLine: "lf",
})
