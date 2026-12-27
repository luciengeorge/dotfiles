---
name: lighthouse
description: Measure and improve Lighthouse or PageSpeed performance on production builds, compare a PR with its base on mobile and desktop, investigate Core Web Vitals regressions, and protect the design and critical interactions.
---

# Lighthouse

Identify the deployed revision, route, framework and lockfile versions. Pick representative entry pages and interactions with the user’s existing test suite. Target a median Performance score of 100 on each device. Report any remaining gap and evidence. Keep accessibility, best practices, SEO, appearance, keyboard access, motion, copy and behavior intact.

## Establish a baseline

- Follow project instructions and isolation rules. Use synthetic fixtures, local services and a production build on loopback. Never send private URLs to external tests, use live credentials in audits, or record real user content. For sensitive projects use their approved offline CI fixtures only. On the VM use t3-box at the project root for all project commands. Its network is disabled. Prefer an existing Lighthouse CI workflow if dependencies are unavailable there.
- The bundled runner requires Node 24+, Chrome and the locked dependencies in scripts. On a trusted local machine copy scripts to a scratch directory, run `npm ci --ignore-scripts` there and set CHROME_BIN to the local Chrome executable. Use the same versions and synthetic state for both revisions. Run from that directory with the production server ready.
- Run `node audit.mjs record http://127.0.0.1:4173/ 'main' baseline`. Replace the route and selector with a visible, useful page element. The runner allows only same-origin local traffic and returns an error on unexpected content. It saves full-page screenshots and compact audit evidence in a new directory. Keep these private. Repeat on unchanged code with a fresh output directory to check stability. Fix nondeterministic fixtures before comparing. Keep the original baseline.
- Exercise critical journeys separately with real keyboard and pointer input in isolated Playwright tests. Include failed submissions, navigation, auth boundaries and responsive layouts where relevant. Check animation with normal motion in addition to frozen screenshots.
- Use three fresh navigations per device, compare the median runs and record actual LCP, blocking, layout shift, category scores and highest estimated savings. Lighthouse lab metrics and real visitor percentiles are separate signals. For a genuinely public marketing URL also use `node pagespeed.mjs https://example.org/` to check PageSpeed Insights on mobile and desktop, with user permission to share the URL. Respect quotas and document any blocked comparison.

## Iterate

1. Inspect the biggest measured opportunity and its underlying resource. Check official documentation for the installed version. Prioritize visible content discovery, render-blocking CSS, initial script work, font and image delivery. Keep analytics and consent semantics intact. Never special-case audit clients or delay useful content to improve a score.
2. Change one thing and repeat the production build. Run `node audit.mjs record http://127.0.0.1:4173/ 'main' candidate` then `node audit.mjs compare baseline candidate --strict`. Strict mode flags over 0.1% changed pixels with a 12-level channel tolerance. Review the report and the original screenshots, rerun interaction tests and verify no category slipped. Investigate noise with repeat trials. Keep changes only when evidence supports the improvement. Avoid waiving the original design check.
3. Record before and after results, device, route, relevant code and residual costs in the PR. After repeated inconclusive attempts, profile the main thread and inspect the LCP request chain. If improvement requires a design, privacy, pricing or behavior decision, report that trade-off.
4. Use the normal reviewed PR process. CI compares base and head on the same runner. Production monitoring should retain passing baselines, retry confirmed regressions and suggest fixes. Never merge, spend or enable a paid feature without authorization.
