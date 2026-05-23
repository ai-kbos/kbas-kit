# Pitfalls — Svelte / SvelteKit

> Author: Gautam V · Version: 1.0.0

- **`$:` reactive blocks** with side effects masking complexity.
- **`{@html ...}` with user input** — XSS.
- **Stores leaking across requests on the server** — request-scoped state.
- **`+page.server.ts` shared state** — same risk.
- **`load` returning unserializable data** — hydration crash.
- **`form actions` with no CSRF awareness.**
- **`onMount` doing data fetching** that should be in `load`.
- **Transitions on long lists** — perf collapse.
- **`bind:value` on inputs without typing.**
- **CSS `:global()` overuse.**
