# Pitfalls — React (Vite / Next.js / Remix / CRA)

> Author: Gautam V · Version: 1.0.0
> Read by `fedev`, `fsdev`, `reviewer`, `security` when FE family resolves to react-fe.

## State

- **`useState` for derived data** — derive in render or with `useMemo`.
- **Lifting state too high** — colocate; only lift when actually shared.
- **Multiple `useState` for related fields** — use a reducer or single object.
- **Effects that "sync" props to state** — usually a smell; render directly.
- **`useState(props.value)` initial state** — won't update when prop changes.

## Effects

- **`useEffect` for things that aren't side-effects** (computation belongs in render).
- **Missing dependency array values** — eslint rule must be on.
- **Effects that fetch data and never cancel** — abort on unmount.
- **Effects that run on every render** because of object/array dep identity churn.

## Performance

- **`React.memo` on every component** — measure first.
- **Inline objects/functions** in props of memoized children.
- **Heavy work in render** — move to `useMemo` or out of the component tree.
- **Lists without stable `key`s** — index keys break reconciliation.
- **No code-splitting per route** — first JS payload too big.
- **Image optimization missing** — use modern formats + responsive sizes.

## Forms

- **Uncontrolled inputs without `defaultValue`** — React warns.
- **Validation only on the client** — server must re-validate.
- **`onChange` doing API calls per keystroke** — debounce.
- **`react-hook-form` + Zod** is the project pattern (commonly); align.

## Routing

- **Route-level data fetching tangled with components** — use a loader pattern (Remix / Next App Router / TanStack Router).
- **Client-side redirects without server-side fallback.**
- **404 / error boundaries missing.**

## Auth (FE)

- **Token stored in `localStorage`** — XSS = full token theft. Prefer HTTP-only cookies + auth library secure storage (e.g., MSAL secure cache).
- **Manually decoding JWT for auth checks** — server is source of truth.
- **Refresh-token logic in component code** — centralize in an interceptor.

## Server-authority anti-pattern

- **FE-computed totals / pricing / permissions** — server is authoritative; render what the server returns.
- **Confirming "is admin" by inspecting JWT claims** — call the server.

## Async / data

- **`fetch` without abort on unmount.**
- **No caching layer** — RTK Query / TanStack Query / SWR.
- **Fetching in a parent then prop-drilling** — colocate or use context selectors.
- **Stale data shown after invalidation** — choose a policy (refetch on focus, on mount, manual).

## A11y

- **Buttons styled as anchors and vice versa.**
- **Inputs without `<label>`** — `aria-label` only is a fallback.
- **Focus traps** in modals not implemented.
- **`onClick` on a `<div>`** — use `<button>` or add role + key handlers.
- **Color-only state indicators** — also use icons / text.
- **Heading hierarchy skips levels.**

## Styling

- **Tailwind class soup** without a design-token layer — extract reusable components.
- **CSS-in-JS shipping styles to client** when the project uses utility classes.
- **Inline styles for theming** — use design tokens.

## TypeScript in React

- **`React.FC` legacy quirks** — prefer explicit prop types.
- **`children: any`** — `children: React.ReactNode`.
- **`as` casting refs.**
- **Polymorphic components without `as` prop typing.**

## Testing

- **Snapshot-only tests** for behavior — assert specific text / role / aria.
- **`@testing-library/react`** is the convention; avoid `enzyme`.
- **Mocking entire libraries** — prefer MSW for network, real component behavior.
- **Async assertions without `await waitFor`.**

## Bundle / build

- **`vite build` without `--mode`** properly set per environment.
- **Source maps shipped to clients in production** — ship to error tracker only.
- **Polyfills for browsers the project doesn't support.**
- **`process.env` references in browser code** at runtime — use Vite's `import.meta.env`.

## i18n / l10n

- **Hardcoded user-facing strings** when the project supports multiple locales.
- **Plural / gender rules bolted on string concat.**
