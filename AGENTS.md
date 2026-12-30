# Enershift Infrastructure

Shared infrastructure and project templates for Enershift, built for the HackHeroes competition. This guide is for both contributors and coding agents. `CLAUDE.md` is a symlink to this file, so edit only `AGENTS.md`.

## Templates

Templates are starting points that you copy into a new repository. Later changes here do not reach repositories that were already created from them.

| Template                                       | Use It For                     | Includes                                                                                 | CI Checks                             |
| ---------------------------------------------- | ------------------------------ | ---------------------------------------------------------------------------------------- | ------------------------------------- |
| [`templates/common`](templates/common)         | Any repository                 | Issue forms, release categories, base CI, Dependabot, Hadolint, Git defaults             | None; add the project's own steps     |
| [`templates/python`](templates/python)         | Python 3.14 applications       | uv, Ruff, mypy, pytest, Lefthook, CI, Dependabot                                         | Formatting, lint, types, tests        |
| [`templates/typescript`](templates/typescript) | TypeScript applications on Bun | Oxfmt, Oxlint, TypeScript, Bun tests, Lefthook, commitlint, CI, Dependabot, coding guide | Formatting, lint, types, tests, build |

- When combining `common` with a language template, keep the language template's version of any overlapping file.
- The TypeScript template has its own `AGENTS.md` with a `CLAUDE.md` symlink. Keep the symlink when you copy the template.
- The TypeScript template mirrors root configuration such as `oxfmt.config.ts`, `oxlint.config.ts`, and `.lefthook.jsonc`. When a change applies to both, update both.

## Infrastructure

Compose files are in `infrastructure/`. They are combined into one Compose project and share networks, so most of them do not work on their own. See the [API deployment guide](infrastructure/backend/README.md) for setup and the full command.

| Service     | Compose File                           | Needs                                                                                                                   | Networks                                        |
| ----------- | -------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------- |
| Caddy       | `docker-compose.yaml`                  | `.env` with domains, upstreams, and `CADDY_NETWORK`; an existing external Docker network; DNS records; ports 80 and 443 | `proxy`                                         |
| Frontend    | `frontend/docker-compose.yaml`         | `FRONTEND_IMAGE`, `frontend/.env`                                                                                       | `proxy`                                         |
| Backend     | `backend/docker-compose.yaml`          | `BACKEND_IMAGE`, `backend/.env`, healthy PostgreSQL and DragonflyDB, an R2 bucket with access keys                      | `proxy`, `backend_private`, `analytics_private` |
| PostgreSQL  | `backend/docker-compose.database.yaml` | `backend/.env.postgres`, the `postgres_data` volume                                                                     | `backend_private`                               |
| DragonflyDB | `backend/docker-compose.cache.yaml`    | No environment file; cached data is not persisted                                                                       | `backend_private`                               |
| ML service  | `ml-service/docker-compose.yaml`       | `ML_IMAGE`, `ml-service/.env`                                                                                           | `analytics_private`                             |

- Image variables and `CADDY_NETWORK` are set in `infrastructure/.env`.
- The `backend_private` and `analytics_private` networks are internal. Only Caddy publishes ports on the host.

## Contributing

1. Create a branch from an up-to-date `main`.
2. Install dependencies and Git hooks:

    ```sh
    bun install
    bun run lefthook
    ```

3. Make the change and keep it focused.
4. Run the checks:

    ```sh
    bun run format:check
    bun run lint
    bunx tsc --project tsconfig.json
    bun run test
    ```

    If you changed a template, also run the checks from its `.github/workflows/CI.yaml` in that template's directory.

5. Open a pull request that explains what changed and why, and wait for CI to pass.

### Commits

Use [Conventional Commits](https://www.conventionalcommits.org/), which commitlint enforces: `type(scope): summary`. Common scopes are `infrastructure`, `templates`, `ts-starter`, `python-starter`, and `deps`. Keep one logical change per commit.

```text
feat(python-starter): add uv-based Python 3.14 starter
```

### Secrets

Never commit real credentials. Commit only `.env.example` and `.env.*.example` files, with placeholders such as `CHANGE_ME`. Add every new variable to the matching example file.

## Style

- **Language:** write comments, documentation, workflow names, and commits in English.
- **Comments:** use full sentences that end with a period. Explain the purpose or a non-obvious constraint, not what the line already says.
- **YAML:** start with the `yaml-language-server` schema comment, add a one-line description where useful, then `---`.
- **TypeScript configuration:** describe the file in JSDoc with `@summary`, `@description`, and `@see`.
- **Titles:** use Title Case for headings, workflow names, issue form names, and field labels. Labels phrased as questions stay in sentence case.
- **Job and step names:** use imperative sentence case without a trailing period, such as `Install dependencies`.
- **Formatting:** use 4 spaces and LF line endings. Oxfmt and Ruff handle the rest.

```yaml
# yaml-language-server: $schema=https://json.schemastore.org/github-workflow.json
# Checks the TypeScript project with Bun.
---
name: Continuous Integration
```
