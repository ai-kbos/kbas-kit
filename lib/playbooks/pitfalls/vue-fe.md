# Pitfalls — Vue (Vite / Nuxt / Pinia)

> Author: Gautam V · Version: 1.0.0

- **Mixing Options API and Composition API** in one file without intent.
- **`reactive()` losing reactivity** when destructured — use `toRefs`.
- **`watch` with deep on large objects** — perf hit.
- **`v-html` with user input** — XSS.
- **`v-for` without `:key`** — reconciliation breaks.
- **Pinia stores with mutation logic in components** — keep mutations in actions.
- **Nuxt: server-only secrets exposed via `useRuntimeConfig().public`**.
- **Nuxt: `useFetch` in `setup` without `await`** — hydration mismatch.
- **Slot prop typing weak** — define types.
- **Composables that hide side effects** — name them with `use*` and document.
- **Global event bus** — usually a sign of missing state.
- **CSS scoped + deep selectors** abused.
- **Vite `define` for runtime values** — they're build-time substituted.
