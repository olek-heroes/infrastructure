# TypeScript Project Guide

Coding rules for contributors and coding agents. `CLAUDE.md` is a symlink to this file, so edit only `AGENTS.md`.

## Start Here

1. Look at the closest existing feature and follow its structure and naming. The rules below are defaults for when the project has no established pattern.
2. Decide which layer owns the behavior before choosing a file.
3. Create a directory only when a change needs it.
4. Before finishing, run `bun run format:check`, `bun run lint`, `bun run typecheck`, and `bun run test`. Report any check you could not run.

## Commands

Use Bun for packages and scripts. Commit `bun.lock` with every dependency change.

| Command                                  | Purpose                                     |
| ---------------------------------------- | ------------------------------------------- |
| `bun install`                            | Install dependencies                        |
| `bun run lefthook`                       | Install Git hooks                           |
| `bun run dev`                            | Run `src/Main.ts`                           |
| `bun run build`, then `bun run start`    | Bundle to `dist/Main.js` and run the bundle |
| `bun run format`, `bun run format:check` | Format files, or only check formatting      |
| `bun run lint`, `bun run lint:fix`       | Lint files, or lint and apply fixes         |
| `bun run typecheck`                      | Check types in the source and tests         |
| `bun run test`                           | Run tests                                   |

## Project Layout

The template ships only with `src/Main.ts` and `tests/TestEnvironment.ts`. Put new code in these locations:

```text
src/
├── Main.ts                      # Entry point: validate configuration, wire dependencies, start.
├── App.ts                       # App construction, separate from startup so tests can use it.
├── api/
│   ├── routes/<version>/<feature>/  # Routers, handlers, and request validators.
│   ├── middlewares/<purpose>/   # Shared middleware, such as security/ or headers/.
│   └── helpers/                 # Reusable HTTP-only utilities.
├── commands/                    # CLI or bot commands.
├── components/templates/        # Reusable email, message, or web templates.
├── services/<feature>/          # Use cases.
├── repositories/
│   ├── database/<domain>/       # Database records.
│   ├── cache/                   # Cached records.
│   └── external/                # Records from an external provider.
├── models/
│   ├── <feature>/               # Split into interfaces/, types/, and enums/.
│   ├── builders/                # Payload and response builders.
│   └── globals/databases/entities/<domain>/<table>/  # Contracts for one table.
└── globals/
    ├── clients/                 # microservices/ for internal services, external/ for providers.
    ├── configuration/           # Validated, read-only settings.
    ├── managers/                # Focused capabilities, in data/ or security/.
    └── databases/
        ├── schemas/data/<domain>/  # One schema file per table.
        └── utilities/           # Connection, ORM setup, and shared schema helpers.
tests/
├── TestEnvironment.ts           # Shared setup, preloaded through bunfig.toml.
├── data/                        # Reusable fixtures, grouped by feature.
└── internal/                    # Test suites that mirror src/.
environments/                    # development/ and deployment/ service definitions.
public/                          # Distributable assets. Treat the contents as public.
scripts/                         # Operational scripts, such as health checks.
tooling/                         # Contributor scripts and tool configuration.
```

Name files after their main export in PascalCase, such as `CancelOrderService.ts` or `IOrder.ts`.

## Layer Boundaries

The usual flow is `router → handler → service → repository`. Commands and workers call the same services from their own entry points.

| Layer      | Owns                                                                                    |
| ---------- | --------------------------------------------------------------------------------------- |
| Router     | Paths, methods, and which middleware applies                                            |
| Middleware | Behavior shared across requests, such as authentication                                 |
| Handler    | Validating input shape, calling a service, and mapping results and errors to a response |
| Service    | One use case: permissions, decisions based on state, and coordination                   |
| Manager    | One reusable capability, such as parsing metadata or hashing passwords                  |
| Repository | Loading, saving, and mapping one kind of record                                         |
| Client     | The connection or protocol of a database, cache, or provider                            |
| Model      | Data and the rules that keep it valid                                                   |

- **Dependencies:** wire services, repositories, and clients at the entry point. Keep request objects, response objects, and status codes out of services.
- **Validation:** check input shape at the entry point, permissions in the service, and invariants in the model.
- **Errors:** repositories translate storage errors into application errors. Handlers or a central error handler translate those into public responses.
- **Transactions:** when several writes must succeed together, the service defines the transaction scope.

Keep related roles together while one small module handles them clearly. Split them when they change for different reasons or need to be reused.

## Code Design

- Put operations in classes. Write a standalone function only for a utility used across the codebase.
- Use static methods when no instance state or injected dependency is needed.
- Default to a `private constructor`. Use `protected` for base classes, and `public` only when callers must create instances directly.
- Write an access modifier on every constructor, field, method, and accessor, including `public`.
- Keep mutable state private and expose a small set of ready-to-use methods.
- Prefer composition. Use inheritance only when subclasses honor the full contract of the base class.
- Declare first and export at the end of the file, with any default export last. Tool configuration files and `RawDatabaseSchemas.ts` may export inline.

```typescript
import type { IOrder } from "../../models/globals/databases/entities/sales/orders/IOrder"
import { OrderRepository } from "../../repositories/database/orders/OrderRepository"

/**
 * @summary Provides order use cases.
 */
class OrdersService {
    /**
     * @summary Prevents instantiation.
     */
    private constructor() {}

    /**
     * @summary Finds an order that belongs to the caller.
     * @param id - The ID of the order.
     * @param callerId - The ID of the authenticated caller.
     * @returns The order, or null if it is missing or belongs to someone else.
     */
    public static async getOwnedOrder(id: string, callerId: string): Promise<IOrder | null> {
        const order = await OrderRepository.getOrderById(id)
        return order?.ownerId === callerId ? order : null
    }
}

export { OrdersService }
```

## Models and Persistence

- Keep one reusable model per file.
- Give each table its own directory with separate contracts: `IOrder`, `IOrderRaw`, `IOrderCreatePayload`, and `IOrderUpdatePayload`.
- Declare every field explicitly and mark it `readonly`. Do not derive these contracts from each other with `Pick`, `Omit`, or `Partial`, and do not import ORM types into them.
- Only entities extend `IBaseEntity`, which holds the ID and timestamps. Raw rows and payloads declare their own fields.
- In update payloads, an omitted field stays unchanged and an explicit `null` clears a nullable field.
- Leave values generated by the database out of create payloads.
- When a write uses a builder, the service calls `toCreatePayload()` or `toUpdatePayload()` first, so invalid input fails before any repository call.
- Repositories map raw rows to entities and return application values, never ORM rows.
- Paginate in a deterministic order, and apply the same filters to the items and the total count.
- Rely on database constraints for uniqueness, and on conditional updates for state that concurrent requests can change.
- End schema filenames with `Schemas.ts`. Export table wrappers through `DatabaseSchemas.ts` and raw ORM definitions through `RawDatabaseSchemas.ts`.

## HTTP and Runtime

These rules apply to projects that expose an API or run as a service.

- Validate parameters, bodies, and external payloads at the boundary, and pass only validated values inward.
- Return plain JSON when the resource is the whole response. When endpoints share an envelope, use `success: true` with `data`, or `success: false` with `error`.
- Report all field errors together. Keep internal details out of public responses.
- Validate required configuration before accepting traffic. Read credentials from the environment or a secret store.
- Log failures with a request or job ID, without credentials or sensitive payloads.
- Set a deadline on every outbound call. Retry only transient failures of operations that are safe to repeat.
- On shutdown, stop accepting work, finish what is in flight, then close clients and connections.

If the project uses Express:

- Give each feature a router class with a private constructor, private static handlers, and `public static readonly ROUTER: Router` as its only public member.
- Mount routers in `App.ts`, for example `app.use("/health", HealthRouter.ROUTER)`.
- Register the central error handler after all routers, and keep its four parameters. If `response.headersSent` is true, pass the error to `next(error)`.
- Keep per-request state in local variables or `response.locals`, never in class fields.

## JSDoc

Document new and changed declarations and members.

- Start with `@summary`, and always use the multiline form, even for a single tag.
- Add `@description` only for behavior, constraints, or lifecycle that the summary does not cover.
- Document every parameter as `@param name - Description.`
- Use `@template` for generics, `@returns` for meaningful results, and `@throws` for failures callers should handle.

```typescript
/**
 * @summary The default number of orders per page.
 */
const DEFAULT_PAGE_SIZE = 25
```

## Testing

- Write automated tests only when they are explicitly requested. Always run the existing tests that cover your change.
- Use the smallest scope that can catch the failure: unit, then integration, contract, and end-to-end.
- Put suites in `tests/internal/` as `*.test.ts`, and reusable fixtures in `tests/data/`.
- Assert observable results. Use fixed inputs for time and randomness, and disposable resources for real integrations.
- Each test must pass on its own and as part of the suite.

## Commits and Secrets

- Use [Conventional Commits](https://www.conventionalcommits.org/), such as `feat(orders): add cancellation`. Commitlint checks every message.
- Never commit credentials. Commit only `.env.example` and `.env.*.example` files with placeholder values.
