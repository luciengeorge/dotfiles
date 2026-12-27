import { mkdir, readFile, writeFile, appendFile } from 'node:fs/promises'
import { join } from 'node:path'
import { strict as assert } from 'node:assert'
import lighthouse from 'lighthouse'
import desktop from 'lighthouse/core/config/desktop-config.js'
import puppeteer from 'puppeteer-core'

const [command, first, second, third] = process.argv.slice(2)
const profiles = { mobile: [390, 844], desktop: [1440, 900] }
const chrome = () =>
  puppeteer.launch({
    executablePath: process.env.CHROME_BIN || '/usr/bin/google-chrome',
    pipe: true,
    headless: true,
    args: [
      '--no-sandbox',
      '--disable-dev-shm-usage',
      '--disable-background-networking',
      '--disable-extensions',
      '--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost',
    ],
  })
const categories = ['performance', 'accessibility', 'best-practices', 'seo']
const metric = (r, id) => {
  const value = r.audits[id]?.numericValue
  assert(Number.isFinite(value), 'Missing ' + id)
  return value
}
function summarize(r) {
  assert(!r.runtimeError, r.runtimeError?.code)
  const scores = Object.fromEntries(
    categories.map((id) => {
      const value = r.categories[id]?.score
      assert(Number.isFinite(value), 'Missing ' + id)
      return [id, Math.round(value * 100)]
    }),
  )
  const opportunities = Object.values(r.audits)
    .flatMap((a) => {
      const ms = Math.round(
        Math.max(a.metricSavings?.LCP ?? 0, a.metricSavings?.FCP ?? 0, a.metricSavings?.TBT ?? 0),
      )
      return ms > 0 && a.score !== null && a.score < 1 ? [{ id: a.id, ms }] : []
    })
    .sort((a, b) => b.ms - a.ms)
    .slice(0, 5)
  return {
    ...scores,
    lcp: Math.round(metric(r, 'largest-contentful-paint')),
    tbt: Math.round(metric(r, 'total-blocking-time')),
    cls: Number(metric(r, 'cumulative-layout-shift').toFixed(3)),
    opportunities,
  }
}
async function record(url, selector, dir) {
  const target = new URL(url)
  assert(
    target.protocol === 'http:' &&
      ['localhost', '127.0.0.1'].includes(target.hostname) &&
      !target.username &&
      !target.password &&
      !target.search &&
      !target.hash,
    'Use an isolated local production build',
  )
  await mkdir(dir, { mode: 0o700 })
  const browser = await chrome()
  const report = {}
  try {
    for (const [device, [width, height]] of Object.entries(profiles)) {
      const runs = []
      let traceRetries = 0
      for (let i = -1; i < 3; i++) {
        const context = await browser.createBrowserContext()
        const page = await context.newPage()
        await page.setRequestInterception(true)
        page.on('request', (r) => {
          const allowed = r.url().startsWith(target.origin + '/') || /^(data:|blob:)/.test(r.url())
          void (allowed ? r.continue() : r.abort('blockedbyclient')).catch(() => {})
        })
        if (i === -1) {
          await page.setViewport({ width, height })
          const response = await page.goto(url, { waitUntil: 'load', timeout: 35000 })
          assert(
            response?.ok() && new URL(page.url()).pathname === target.pathname,
            'Unexpected HTTP response or redirect',
          )
          await page.waitForSelector(selector, { visible: true, timeout: 10000 })
          await page.addStyleTag({
            content:
              '*,*::before,*::after{animation-duration:0s!important;animation-delay:0s!important;transition:none!important;caret-color:transparent!important}',
          })
          await page.evaluate(async () => {
            await document.fonts.ready
            for (let y = 0; y < Math.min(document.documentElement.scrollHeight, 30000); y += 500) {
              scrollTo(0, y)
              await new Promise((r) => setTimeout(r, 60))
            }
            scrollTo(0, 0)
            await Promise.all(
              [...document.images]
                .filter((el) => el.currentSrc && el.getClientRects().length)
                .map((el) => el.decode()),
            )
            await document.fonts.ready
          })
          await new Promise((r) => setTimeout(r, 600))
          await page.screenshot({ path: join(dir, device + '.png'), fullPage: true })
          // Screenshots use a separate storage partition from the scored navigation.
          await context.close()
          continue
        }
        const result = await lighthouse(
          url,
          { logLevel: 'error', output: 'json', onlyCategories: categories, maxWaitForLoad: 30000 },
          device === 'desktop' ? desktop : undefined,
          page,
        )
        if (result?.lhr.runtimeError?.code === 'NO_NAVSTART' && traceRetries++ < 2) {
          console.warn('No navigation trace. Retrying with a fresh profile.')
          await context.close()
          i--
          continue
        }
        assert(
          result && new URL(result.lhr.finalDisplayedUrl).pathname === target.pathname,
          'Lighthouse reached a different page',
        )
        await page.waitForSelector(selector, { visible: true, timeout: 5000 })
        const data = summarize(result.lhr)
        runs.push(data)
        console.log(device, i + 1, JSON.stringify(data))
        await context.close()
      }
      report[device] = runs
    }
  } finally {
    await browser.close()
  }
  await writeFile(join(dir, 'report.json'), JSON.stringify(report, null, 2), {
    mode: 0o600,
    flag: 'wx',
  })
}
async function difference(page, dirs, device) {
  const images = await Promise.all(
    dirs.map(async (dir) => (await readFile(join(dir, device + '.png'))).toString('base64')),
  )
  return page.evaluate(async (pngs) => {
    const [a, b] = await Promise.all(
      pngs.map(async (bytes) => {
        const image = new Image()
        image.src = 'data:image/png;base64,' + bytes
        await image.decode()
        const c = document.createElement('canvas')
        c.width = image.width
        c.height = image.height
        const ctx = c.getContext('2d')
        ctx.drawImage(image, 0, 0)
        return ctx.getImageData(0, 0, c.width, c.height)
      }),
    )
    if (a.width !== b.width || a.height !== b.height) return 1
    let diff = 0
    for (let i = 0; i < a.data.length; i += 4) {
      if ([0, 1, 2].some((k) => Math.abs(a.data[i + k] - b.data[i + k]) > 12)) diff++
    }
    return diff / (a.width * a.height)
  }, images)
}
async function compare(base, head, strict) {
  const dirs = [base, head]
  const reports = await Promise.all(
    dirs.map(async (dir) => JSON.parse(await readFile(join(dir, 'report.json'), 'utf8'))),
  )
  const browser = await chrome()
  const lines = [
    '## Lighthouse medians',
    '',
    '| Device | Performance | LCP (ms) | Blocking (ms) | CLS | Accessibility | Best practices | SEO | Pixels changed |',
    '|---|---|---|---|---|---|---|---|---|',
  ]
  const notes = [],
    failures = []
  try {
    const page = await browser.newPage()
    for (const device of Object.keys(profiles)) {
      const [a, b] = reports.map((r) => r[device])
      assert(a.length === 3 && b.length === 3)
      const med = (runs, k) => runs.map((x) => x[k]).sort((x, y) => x - y)[1]
      const diff = await difference(page, dirs, device)
      const metrics = ['performance', 'lcp', 'tbt', 'cls', ...categories.slice(1)]
      lines.push(
        '| ' +
          [
            device,
            ...metrics.map((k) => med(a, k) + ' → ' + med(b, k)),
            (100 * diff).toFixed(3) + '%',
          ].join(' | ') +
          ' |',
      )
      if (diff > 0.001) (strict ? failures : notes).push(device + ' · review the visual difference')
      for (const k of categories) {
        const drop = med(a, k) - med(b, k)
        if (drop > 0)
          (drop >= 10 || (strict && k !== 'performance') ? failures : notes).push(
            device + ' · ' + k + ' fell ' + drop + ' points',
          )
      }
      const main = [...b].sort((x, y) => x.performance - y.performance)[1]
      for (const item of main.opportunities.slice(0, 3))
        notes.push(device + ' · ' + item.id + ' · estimated ' + item.ms + ' ms')
    }
  } finally {
    await browser.close()
  }
  lines.push('', ...failures.map((x) => '- **Investigate** ' + x), ...notes.map((x) => '- ' + x))
  const summary = lines.join('\n') + '\n'
  console.log(summary)
  if (process.env.GITHUB_STEP_SUMMARY) await appendFile(process.env.GITHUB_STEP_SUMMARY, summary)
  if (failures.length) process.exitCode = 1
}
if (command === 'record') await record(first, second, third)
else if (command === 'compare') await compare(first, second, third === '--strict')
else throw Error('Use record URL selector directory or compare base candidate [--strict]')
