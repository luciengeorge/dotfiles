// Use only with a public URL the user has authorized for submission.
const site = new URL(process.argv[2])
if (
  site.protocol !== 'https:' ||
  site.username ||
  site.password ||
  site.search ||
  site.hash ||
  site.hostname === 'localhost' ||
  site.hostname.endsWith('.local') ||
  !site.hostname.includes('.') ||
  /^[\d.]+$/.test(site.hostname)
)
  throw Error('Expected a public HTTPS page')
for (const strategy of ['mobile', 'desktop']) {
  const api = new URL('https://www.googleapis.com/pagespeedonline/v5/runPagespeed')
  api.search = new URLSearchParams({ url: site.href, strategy }).toString()
  const response = await fetch(api, { signal: AbortSignal.timeout(120000) })
  if (!response.ok) {
    console.error(strategy, 'PageSpeed HTTP', response.status)
    process.exitCode = 1
    continue
  }
  const result = (await response.json()).lighthouseResult
  if (!Number.isFinite(result?.categories?.performance?.score) || result.runtimeError)
    throw Error('Missing PageSpeed reading')
  console.log(strategy, Math.round(100 * result.categories.performance.score))
}
