# Pitfalls — Angular

> Author: Gautam V · Version: 1.0.0

- **`subscribe` without `unsubscribe`** — memory leaks. Use `takeUntilDestroyed` or `async` pipe.
- **Default change detection** on heavy components — switch to `OnPush`.
- **`*ngIf` with side effects** in template expressions.
- **`HttpClient` calls outside services.**
- **`Subject` used where `BehaviorSubject` is needed** — late subscribers miss values.
- **`ngOnChanges` doing heavy work** — push to memoized inputs.
- **Forms (Template-driven vs Reactive) mixed without convention.**
- **`providedIn: 'root'`** for things that should be feature-scoped.
- **NgModules vs Standalone Components** mixed without plan.
- **Strict mode disabled in `tsconfig.json`.**
- **Bundle size: lazy-load feature modules; verify with `webpack-bundle-analyzer`.**
- **`zone.js` patches making async tests flake** — fakeAsync / async helpers.
