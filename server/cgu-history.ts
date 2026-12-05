import type { Locator, Page } from 'playwright'

export class HistoryError extends Error {}

const termPattern = /^\s*(\d{3})\s*[-–/／]\s*([123])\s*$/

export function termFromLabel(label: string): string | null {
  const match = termPattern.exec(label)
  return match ? `${match[1]}-${match[2]}` : null
}

type History = { term: string; rows: string[][] }
type TermChoice = { term: string; value: string }

async function termControl(page: Page): Promise<Locator | null> {
  const named = page.getByRole('combobox', { name: '開課學期' })
  if (await named.count() === 1 && await named.isVisible()) return named

  const controls = page.locator('select:visible, [role="combobox"]:visible, [aria-haspopup="listbox"]:visible')
  for (const control of await controls.all()) {
    const label = await control.evaluate((element) => element instanceof HTMLSelectElement
      ? element.selectedOptions[0]?.textContent ?? ''
      : element.textContent ?? '')
    if (termFromLabel(label)) return control
  }
  return null
}

function catalogPage(page: Page) {
  const url = new URL(page.url())
  return url.origin === 'https://catalog.cgu.edu.tw' && url.pathname.replace(/\/$/, '') === '/stucourse'
}

export async function readHistory(page: Page): Promise<History | null> {
  if (!catalogPage(page)) return null
  const control = await termControl(page)
  if (!control) return null
  const term = termFromLabel(await control.evaluate((element) => element instanceof HTMLSelectElement
    ? element.selectedOptions[0]?.textContent ?? ''
    : element.textContent ?? ''))
  if (!term) return null

  const table = page.locator('table:visible').filter({ hasText: '開課序號' }).filter({ hasText: '科目代號' })
  if (await table.count() === 1) {
    const rows = await table.locator('tr:visible').evaluateAll((items) => items.map((row) =>
      Array.from(row.querySelectorAll('th, td'), (cell) => cell.textContent?.trim() ?? ''),
    ))
    if (rows.some((row) => row.length >= 6 && row[0] && !row.includes('開課序號'))) return { term, rows }
  }

  const empty = page.getByText(/^(查無(修課)?資料|查無修課紀錄|無修課紀錄|沒有修課紀錄|目前(無|沒有)資料)[。！]?$/).first()
  return await empty.isVisible() ? { term, rows: [] } : null
}

async function getChoices(page: Page, control: Locator): Promise<TermChoice[]> {
  const native = await control.evaluate((element) => element instanceof HTMLSelectElement
    ? Array.from(element.options).filter((option) => !option.disabled).map((option) => ({ value: option.value, label: option.textContent ?? '' }))
    : null)
  const options = page.getByRole('option').filter({ hasText: termPattern })
  let labels = native
  if (labels === null) {
    await control.click()
    try {
      await options.first().waitFor({ state: 'visible', timeout: 5_000 })
      labels = (await options.allTextContents()).map((label) => ({ value: label.trim(), label }))
    } finally {
      await page.keyboard.press('Escape')
    }
  }
  return labels.flatMap(({ value, label }) => {
    const term = termFromLabel(label)
    return term ? [{ term, value }] : []
  })
}

async function selectTerm(page: Page, control: Locator, choice: TermChoice) {
  if (await control.evaluate((element) => element instanceof HTMLSelectElement)) {
    await control.selectOption(choice.value, { timeout: 5_000 })
  } else {
    await control.click()
    await page.getByRole('option', { name: choice.value, exact: true }).click({ timeout: 5_000 })
  }
}

export async function collectHistory(page: Page, onTerm: (term: string, index: number, total: number) => void): Promise<History[]> {
  const control = await termControl(page)
  let previous = await readHistory(page)
  if (!control || !previous) throw new HistoryError('找不到修課清單或開課學期選單。')
  const choices = [...new Map((await getChoices(page, control)).map((choice) => [choice.term, choice])).values()]
  if (!choices.some(({ term }) => term === previous?.term)) throw new HistoryError('無法確認完整的開課學期清單。')

  const records: History[] = []
  for (const [index, choice] of choices.entries()) {
    onTerm(choice.term, index + 1, choices.length)
    if (choice.term === previous.term) {
      records.push(previous)
      continue
    }

    await selectTerm(page, control, choice)
    const signature = JSON.stringify(previous.rows)
    const deadline = Date.now() + 15_000
    let next: History | null = null
    while (Date.now() < deadline && !page.isClosed()) {
      const current = await readHistory(page)
      if (current?.term === choice.term && JSON.stringify(current.rows) !== signature) {
        next = current
        break
      }
      await new Promise((resolve) => setTimeout(resolve, 200))
    }
    if (!next) throw new HistoryError(`無法確認 ${choice.term} 學期的修課清單已更新。請重新同步。`)
    records.push(next)
    previous = next
  }
  return records
}
