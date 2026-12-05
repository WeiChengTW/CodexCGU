import test from 'node:test'
import assert from 'node:assert/strict'
import { DatabaseSync } from 'node:sqlite'
import { assignDomains, buildAudit, loadRules, normalizeName, type Rules } from './audit.ts'

test('assigns cross-domain courses to satisfy the most domains, and respects user choices', () => {
  const rule = { domains: ['系統', '網路', '應用'], minCount: 2, minCredits: 6 }
  const items = [
    { key: 'A', credits: 3, options: ['系統'] },
    { key: 'B', credits: 3, options: ['系統', '網路'] },
    { key: 'C', credits: 3, options: ['網路'] },
    { key: 'D', credits: 3, options: ['網路', '系統'] },
  ]
  const auto = assignDomains(items, rule, {})
  assert.equal(auto.totals.get('系統'), 6)
  assert.equal(auto.totals.get('網路'), 6)
  const manual = assignDomains(items, rule, { B: '網路', D: '網路' })
  assert.equal(manual.totals.get('網路'), 9)
  assert.equal(manual.assignment.get('B')?.source, 'user')
  assert.equal(assignDomains(items, rule, { B: '不存在的領域' }).assignment.get('B')?.source, 'auto')
})
import type { AuditCourse } from '../src/sync-types.ts'

const map = (rows: [string, number, string][]) => new Map(rows.map(([name, credits, category]) => [normalizeName(name), { name, credits, category }]))

const rules: Rules = {
  departmentName: '測試學系',
  graduationCredits: 20,
  caps: { required: 6, elective: 3, external: 3, english: 2, core_arts: 2, core_civic: 2, core: 0, whole_person: 0, multi: 4, honors_advanced: 0, free: 1 },
  dept: map([['體育', 0, 'required'], ['必修甲', 3, 'required'], ['必修乙', 3, 'required'], ['選修甲', 3, 'elective'], ['選修乙', 3, 'elective'], ['選修丙', 3, 'elective']]),
  general: map([['基礎英文（A）', 2, 'english'], ['藝術課', 2, 'core_arts_humanities'], ['社會課', 2, 'core_civic_social'], ['人文多元', 2, 'multi_humanities_arts'], ['自然多元', 2, 'multi_natural_sciences']]),
  honors: map([['批判性思考：品德與幸福', 3, 'common_required']]),
  otherDept: new Set(),
  externalLimited: true,
  domainRule: null,
  honorsEnabled: true,
  notes: [],
}

const course = (name: string, credits: number, status: AuditCourse['status'] = 'passed', term = '113-1'): AuditCourse =>
  ({ term, code: name.startsWith('批判') ? 'HN0001' : 'XX0000', name, credits, status })

test('an outside internship does not complete the same-named radiology requirement', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const rules = loadRules(db, { entryYear: 112, departmentId: 20, honors: false })
    const chemicalInternship = { ...course('校外實習', 4), code: 'CE4042', provider: '化材系' }
    const audit = buildAudit(rules, [chemicalInternship], false)
    assert.equal(audit.buckets.find(({ key }) => key === 'external')?.counted, 4)
    assert.equal(audit.buckets.find(({ key }) => key === 'required')?.counted, 0)
    assert.ok(audit.missingRequired.some(({ name }) => name === '校外實習'))
    const ambiguous = { ...chemicalInternship, provider: '', code: '' }
    const needsCheck = buildAudit(rules, [ambiguous], false)
    assert.deepEqual(needsCheck.unclassified, [ambiguous])
    assert.ok(needsCheck.missingRequired.some(({ name }) => name === '校外實習'))
  } finally {
    db.close()
  }
})

test('mechanical engineering checks both required PE terms for each grade', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const rules = loadRules(db, { entryYear: 112, departmentId: 2, honors: true })
    const records = ['112-1', '112-2', '113-1', '113-2'].map((term, index) => ({
      ...course(`體育大${index < 2 ? '一' : '二'}(${index % 2 + 1})`, 0, 'passed', term),
      code: ['SP1001', 'SP1002', 'SP2003', 'SP2004'][index], provider: '機械系',
    }))
    const missingPE = (courses: AuditCourse[]) => buildAudit(rules, courses, false).missingRequired
      .filter(({ name }) => name.startsWith('體育')).map(({ name }) => name)
    assert.deepEqual(missingPE(records), [])
    assert.deepEqual(missingPE(records.slice(0, 3)), ['體育(二)'])
    assert.deepEqual(missingPE(records.map((item, index) => index === 0 ? { ...item, status: 'failed' } : item)), ['體育(一)'])
    assert.deepEqual(missingPE(records.map((item, index) => index === 1 ? { ...item, term: '114-2' } : item)), [])
    assert.deepEqual(missingPE(records.map((item, index) => index === 3 ? { ...records[1], term: item.term } : item)), ['體育(二)'])
  } finally {
    db.close()
  }
})

test('112 honors recommends every eligible advanced course and tracks the mechanical internship once', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const profile = { entryYear: 112, departmentId: 2, honors: true }
    const rules = loadRules(db, profile)
    const suggestions = buildAudit(rules, [], false).suggestions.find(({ label }) => label === '榮譽學程：進階專業')
    assert.equal(suggestions?.courses.length, 11)
    assert.ok(suggestions?.courses.some(({ name }) => name === '校外實習'))
    assert.ok(!loadRules(db, { ...profile, entryYear: 113 }).honors.has('校外實習'))
    const internship = { ...course('校外實習', 4, 'in_progress', '115-1'), code: 'ME4861', provider: '機械系' }
    const honors = (result: ReturnType<typeof buildAudit>) => result.buckets.find(({ key }) => key === 'honors_advanced')
    assert.equal(honors(buildAudit(rules, [internship], false))?.counted, 0)
    const projected = buildAudit(rules, [internship], true)
    assert.equal(honors(projected)?.inProgress, 3)
    assert.equal(honors(projected)?.items[0]?.name, '校外實習')
    assert.equal(projected.graduation.counted, 4)
    assert.equal(projected.buckets.find(({ key }) => key === 'elective')?.counted, 4)
    assert.equal(honors(buildAudit(rules, [{ ...internship, code: 'CE4042', provider: '化材系' }], true))?.counted, 0)
    assert.equal(honors(buildAudit(rules, [{ ...internship, code: 'HN9999', provider: '化材系' }], true))?.counted, 0)
    const renamed = buildAudit(rules, [{ ...internship, name: '機械系校外實習' }], true)
    assert.equal(honors(renamed)?.counted, 3)
    assert.equal(renamed.buckets.find(({ key }) => key === 'elective')?.counted, 4)
  } finally {
    db.close()
  }
})

test('schoolwide introductory AI earns one multi credit when each department offers the shared subject', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const rules = loadRules(db, { entryYear: 112, departmentId: 2, honors: true })
    const ai = { ...course('人工智慧概論', 1, 'passed', '112-1'), code: 'GI1001', provider: '機械系' }
    const others = [...rules.general.values()].filter(({ category, credits }) => category.startsWith('multi_') && credits === 2).slice(0, 5)
      .map(({ name, credits }, index) => ({ ...course(name, credits), code: `GD000${index}`, provider: '通識中心' }))
    const audit = buildAudit(rules, [...others, ai], false)
    const multi = audit.buckets.find(({ key }) => key === 'multi')
    assert.equal(multi?.counted, 11)
    assert.equal(multi?.remaining, 0)
    assert.ok(audit.multiDomains.taken.includes('運算思維'))
    assert.deepEqual(audit.unclassified, [])
    const wrongCode = buildAudit(rules, [{ ...ai, code: 'ME9999' }], false)
    assert.equal(wrongCode.buckets.find(({ key }) => key === 'multi')?.counted, 0)
  } finally {
    db.close()
  }
})

test('mechanical 112 does not count the same-named graduate seminar as an undergraduate elective', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const rules = loadRules(db, { entryYear: 112, departmentId: 2, honors: false })
    const graduateSeminar = { ...course('學報討論(1)', 2, 'passed', '115-1'), code: 'MEM031', provider: '機械系碩士班' }
    const audit = buildAudit(rules, [graduateSeminar], false)
    assert.equal(audit.buckets.find(({ key }) => key === 'elective')?.counted, 0)
    assert.deepEqual(audit.unclassified, [graduateSeminar])
  } finally {
    db.close()
  }
})

test('outside elective identity accepts a verified code without a provider and rejects an unknown code', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const rules = loadRules(db, { entryYear: 112, departmentId: 2, honors: false })
    const chemical = { ...course('校外實習', 4), code: 'CE4042', provider: '' }
    const unknown = { ...chemical, code: 'CE9999', provider: '化材系' }
    assert.equal(buildAudit(rules, [chemical], false).buckets.find(({ key }) => key === 'elective')?.counted, 4)
    assert.equal(buildAudit(rules, [unknown], false).unclassified.length, 1)
  } finally {
    db.close()
  }
})

test('mechanical 112 counts listed subjects with verified shared codes and eligible college electives', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const rules = loadRules(db, { entryYear: 112, departmentId: 2, honors: true })
    const courses = [
      ...['電腦機械製圖', '熱力學(2)', '高分子材料與加工', '電子封裝概論', '自動控制(2)']
        .map((name) => ({ ...course(name, 3), provider: '機械系' })),
      { ...course('有機材料及其光電製程', 3), code: 'ECM301', provider: '工學院' },
      { ...course('經濟學(1)', 3), code: 'MC1002', provider: '管理學院' },
      ...[['MEM080', '數值分析'], ['MEM291', '塑膠模具工程'], ['MEM710', '燃燒學'], ['MMM019', '骨科實驗力學']]
        .map(([code, name]) => ({ ...course(name, 3, 'in_progress', '115-1'), code, provider: '機械系碩士班' })),
      { ...course('校外實習', 4, 'in_progress', '115-1'), code: 'ME4861', provider: '機械系' },
      { ...course('學報討論(1)', 2, 'in_progress', '115-1'), code: 'MEM031', provider: '機械系碩士班' },
    ]
    const earned = buildAudit(rules, courses, false)
    assert.equal(earned.buckets.find(({ key }) => key === 'elective')?.counted, 21)
    const audit = buildAudit(rules, courses, true)
    const elective = audit.buckets.find(({ key }) => key === 'elective')
    assert.equal(elective?.counted, 34)
    assert.equal(elective?.remaining, 0)
    assert.deepEqual(elective?.ownElective, { required: 18, counted: 28, remaining: 0, label: '系定專業選修' })
    assert.ok(elective?.items.some(({ name, credits }) => name === '校外實習' && credits === 4))
    assert.deepEqual(audit.unclassified.map(({ code }) => code), ['MEM031'])
  } finally {
    db.close()
  }
})

test('caps each bucket, spills into free credits, then reports overflow', () => {
  const result = buildAudit(rules, [
    course('必修甲', 3), course('選修甲', 3), course('選修乙', 3), course('選修丙', 3), course('基礎英文(A)', 2), course('體育大一(1)', 0),
  ], false)
  const elective = result.buckets.find((bucket) => bucket.key === 'elective')
  assert.equal(elective?.counted, 3)
  assert.equal(result.buckets.find((bucket) => bucket.key === 'free')?.counted, 1)
  assert.deepEqual(result.overflow.map(({ name, credits }) => [name, credits]), [['選修乙', 2], ['選修丙', 3]])
  assert.equal(result.buckets.find((bucket) => bucket.key === 'english')?.counted, 2, '全形/半形括號要能對上')
  assert.deepEqual(result.missingRequired.map(({ name }) => name), ['必修乙'])
  // 每類的明細：採計多少、超修多少、從哪類移入
  assert.deepEqual(elective?.items.map(({ name, credits, overflow }) => [name, credits, overflow]),
    [['選修甲', 3, false], ['選修乙', 2, true], ['選修丙', 3, true]])
  assert.deepEqual(result.buckets.find((bucket) => bucket.key === 'free')?.items.map(({ name, credits, note }) => [name, credits, note]),
    [['選修乙', 1, '由「系選修」超出移入']])
})

test('honors English courses count first, so the regular English course is the overflow', () => {
  const english = { ...rules, honors: map([['英文專修學習', 1, 'common_required']]) }
  const result = buildAudit(english, [
    { term: '112-1', code: 'GE1001', name: '基礎英文(A)', credits: 2, status: 'passed' },
    { term: '112-2', code: 'HN0003', name: '英文專修學習', credits: 1, status: 'passed' },
    { term: '113-1', code: 'HN0003', name: '英文專修學習', credits: 1, status: 'passed' },
  ], false)
  assert.deepEqual(result.overflow.map(({ name, credits }) => [name, credits]), [['基礎英文(A)', 1]])
})

test('in-progress courses only count when the toggle is on', () => {
  const courses = [course('必修甲', 3), course('必修乙', 3, 'in_progress', '115-1')]
  assert.equal(buildAudit(rules, courses, false).graduation.counted, 3)
  const withCurrent = buildAudit(rules, courses, true)
  assert.equal(withCurrent.graduation.counted, 6)
  assert.equal(withCurrent.graduation.inProgress, 3)
  assert.deepEqual(withCurrent.missingRequired.map(({ name }) => name), ['體育'])
})

test('honors critical thinking fills whichever core domain is short, failed courses never count', () => {
  const result = buildAudit(rules, [course('藝術課', 2), course('批判性思考：品德與幸福', 3), course('必修甲', 3, 'failed')], false)
  assert.equal(result.buckets.find((bucket) => bucket.key === 'core_civic')?.counted, 2)
  assert.equal(result.buckets.find((bucket) => bucket.key === 'free')?.counted, 1)
  assert.equal(result.buckets.find((bucket) => bucket.key === 'required')?.counted, 0)
})

test('suggests multi courses from untaken domains until three domains are covered', () => {
  const result = buildAudit(rules, [course('人文多元', 2)], false)
  const multi = result.suggestions.find((item) => item.label.startsWith('通識：多元'))
  assert.deepEqual(multi?.courses.map(({ name }) => name), ['自然多元'])
  assert.match(multi?.label ?? '', /還需 2 個新領域/)
})

test('a course named with an extra 學 counts as the curriculum required course', () => {
  const result = buildAudit({ ...rules, dept: map([['普通物理(1)', 3, 'required']]), otherDept: new Set(['普通物理學(1)']) }, [course('普通物理學(1)', 3)], false)
  assert.equal(result.buckets.find((bucket) => bucket.key === 'required')?.counted, 3)
  assert.deepEqual(result.missingRequired, [])
})

test('lists taken courses whose names contain a missing required course name for the user to confirm', () => {
  const result = buildAudit({ ...rules, dept: map([['計算機概論(1)', 3, 'required']]), otherDept: new Set(['計算機概論與程式設計(1)']) }, [course('計算機概論與程式設計(1)', 3)], false)
  assert.deepEqual(result.possibleMatches.map(({ required, taken }) => [required, taken]), [['計算機概論(1)', '計算機概論與程式設計(1)']])
})

test('honors advanced courses count as outside electives, and only track honors progress without adding to the total', () => {
  const result = buildAudit({ ...rules, caps: { ...rules.caps, honors_advanced: 3 }, honors: map([['物聯網個案', 3, 'college_advanced']]) },
    [{ ...course('物聯網個案', 3), code: 'HN3003' }], false)
  const bucket = (key: string) => result.buckets.find((item) => item.key === key)
  assert.equal(bucket('elective')?.counted, 3)
  assert.equal(bucket('honors_advanced')?.counted, 3)
  assert.equal(result.graduation.counted, 3, '榮譽學程進度不重複加總')
})

test('a department course that waives a general course fills the multi requirement without adding to the graduation total', () => {
  const result = buildAudit({ ...rules, dept: map([['AI程式語言', 3, 'required']]), general: map([['人工智慧概論', 1, 'multi_computing']]),
    waivers: [{ from: 'AI程式語言', to: '人工智慧概論', credits: 1 }] }, [course('AI程式語言', 3)], false)
  const multi = result.buckets.find((bucket) => bucket.key === 'multi')
  assert.equal(multi?.counted, 1)
  assert.match(multi?.items[0].note ?? '', /抵免/)
  assert.deepEqual(result.multiDomains.taken, ['運算思維'])
  assert.equal(result.graduation.counted, 3, '抵免的 1 學分不加進畢業總學分')
})

test('information management uses its curriculum credits and waives one multi credit without creating free credits', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    for (const entryYear of [112, 113, 114, 115]) {
      const rules = loadRules(db, { entryYear, departmentId: 11, honors: false })
      assert.equal(rules.caps.required, 61, String(entryYear))
      assert.equal(rules.caps.elective, entryYear < 114 ? 39 : 43, String(entryYear))
      assert.equal(rules.caps.free, 0, String(entryYear))
      const sharedAI = { ...course('人工智慧語言與產業應用', 3), code: 'MC1016', provider: '管理學院' }
      const completed = [sharedAI]
      const waived = buildAudit(rules, completed, false)
      const multi = waived.buckets.find(({ key }) => key === 'multi')
      assert.equal(multi?.counted, 1)
      assert.match(multi?.items[0].note ?? '', /抵免/)
      assert.equal(waived.graduation.counted, 3)
      assert.deepEqual(waived.multiDomains.taken, ['運算思維'])
      assert.equal(buildAudit(rules, [{ ...sharedAI, status: 'failed' }], false).buckets
        .find(({ key }) => key === 'multi')?.counted, 0)
      assert.equal(buildAudit(rules, [...completed, { ...course('人工智慧概論', 1), code: 'GI1001', provider: '資管系' }], false).buckets
        .find(({ key }) => key === 'multi')?.counted, 1)
      if (entryYear >= 114) {
        assert.equal(rules.caps.core, 9)
        assert.equal(rules.caps.whole_person, 1)
        const auditWithCore = (courses: AuditCourse[]) => buildAudit({
          ...rules, general: map([['藝術課', 9, 'core_arts_humanities'], ['社會課', 2, 'core_civic_social'], ['全人課', 1, 'whole_person']]),
        }, courses, false)
        const oneDomain = auditWithCore([course('藝術課', 9)])
        assert.equal(oneDomain.buckets.find(({ key }) => key === 'core')?.counted, 9)
        assert.match(oneDomain.buckets.find(({ key }) => key === 'core')?.pendingRequirement ?? '', /公民與社會探究/)
        const bothDomains = auditWithCore([course('藝術課', 9), course('社會課', 2), course('全人課', 1)])
        assert.equal(bothDomains.buckets.find(({ key }) => key === 'core')?.pendingRequirement, undefined)
        assert.equal(bothDomains.buckets.find(({ key }) => key === 'whole_person')?.counted, 1)
      }
    }
  } finally {
    db.close()
  }
})

test('business management applies its AI waiver and recognizes verified outside electives', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const outside = [
      { ...course('中醫文化講座', 2, 'passed', '114-2'), code: 'TM3303' },
      { ...course('商業攝影', 3, 'in_progress', '115-1'), code: 'ID2106' },
      { ...course('攝影學', 3, 'in_progress', '115-1'), code: 'ID2402' },
    ]
    for (const [entryYear, required, elective, external] of [[112, 52, 48, 24], [113, 49, 51, 27], [114, 49, 55, 27], [115, 45, 59, 27]]) {
      const rules = loadRules(db, { entryYear, departmentId: 8, honors: false })
      assert.equal(rules.graduationCredits, 128)
      assert.deepEqual([rules.caps.required, rules.caps.elective, rules.caps.external, rules.caps.free], [required, elective, external, 0])
      const courses = [{ ...course('人工智慧語言與產業應用', 3), code: 'MC1016', provider: '管理學院' }, ...outside]
      const earned = buildAudit(rules, courses, false)
      assert.deepEqual(earned.buckets.find(({ key }) => key === 'elective')?.ownElective, {
        counted: 0, required: elective - external, remaining: elective - external,
      })
      assert.equal(earned.buckets.find(({ key }) => key === 'multi')?.counted, 1)
      assert.match(earned.buckets.find(({ key }) => key === 'multi')?.items[0].note ?? '', /人工智慧語言與產業應用.*抵免/)
      assert.equal(earned.buckets.find(({ key }) => key === 'external')?.counted, 2)
      assert.equal(earned.graduation.counted, 5)
      const projected = buildAudit(rules, courses, true)
      assert.equal(projected.buckets.find(({ key }) => key === 'external')?.counted, 8)
      assert.equal(projected.buckets.find(({ key }) => key === 'elective')?.counted, 8)
      assert.equal(projected.graduation.counted, 11)
      assert.deepEqual(projected.unclassified, [])
      assert.equal(buildAudit(rules, [...courses, { ...course('人工智慧概論', 1), code: 'GI1001', provider: '工商系' }], true).buckets
        .find(({ key }) => key === 'multi')?.counted, 1)
      const capped = buildAudit({
        ...rules, otherDept: new Set(rules.otherDept).add('其他已通過的他系選修'),
      }, [{ ...course('其他已通過的他系選修', external - 2, 'passed', '112-1'), code: '' }, ...outside], true)
      assert.equal(capped.buckets.find(({ key }) => key === 'external')?.counted, external)
      assert.equal(capped.overflow.reduce((sum, item) => sum + item.credits, 0), 6)
      const own = buildAudit(rules, [{ ...course('平台策略', 3), code: 'MC3002', provider: '管理學院' }, ...outside], true)
      assert.equal(own.buckets.find(({ key }) => key === 'elective')?.ownElective?.counted, 3)
      const availableOwnCredits = buildAudit({
        ...rules,
        dept: new Map(rules.dept).set('本系選修測試課', { name: '本系選修測試課', category: 'elective', credits: elective }),
      }, [...outside, course('本系選修測試課', elective, 'passed', '115-2')], true)
      assert.equal(availableOwnCredits.buckets.find(({ key }) => key === 'elective')?.ownElective?.counted, elective)
      assert.equal(availableOwnCredits.buckets.find(({ key }) => key === 'external')?.counted, 0)
      assert.ok(rules.notes.some((note) => note.includes('企業實習')))
    }
  } finally {
    db.close()
  }
})

test('the selected entry year takes precedence over department-wide defaults', () => {
  const db = new DatabaseSync(':memory:')
  try {
    db.exec(`ATTACH DATABASE 'file:cgu_courses.db?mode=ro' AS catalog`)
    for (const table of ['departments', 'curricula', 'general_requirements', 'program_requirements', 'honors_requirements', 'honors_programs', 'course_offerings', 'courses']) {
      db.exec(`CREATE TABLE ${table} AS SELECT * FROM catalog.${table}`)
    }
    db.exec(`CREATE INDEX program_lookup ON program_requirements (department_id, applicable_entry_year);
      INSERT INTO program_requirements (id, department_id, requirement_type, required_credits, description)
        VALUES (0, 8, 'external_elective_max', 9, '系所通用上限');
      UPDATE general_requirements SET required_credits = 2 WHERE academic_year = 114 AND requirement_type = 'multi_minimum';`)
    const year112 = loadRules(db, { entryYear: 112, departmentId: 8, honors: false })
    const year114 = loadRules(db, { entryYear: 114, departmentId: 8, honors: false })
    assert.equal(year112.caps.external, 24)
    assert.equal(year114.caps.external, 27)
    assert.equal(buildAudit(year112, [], false).multiDomains.needed, 3)
    assert.equal(buildAudit(year114, [], false).multiDomains.needed, 2)
    assert.throws(() => loadRules(db, { entryYear: 115, departmentId: 9, honors: false }), /115 學年度入學/)
  } finally {
    db.close()
  }
})

test('medical imaging 112 recognizes separate lectures and labs as required credits', () => {
  const db = new DatabaseSync('cgu_courses.db', { readOnly: true })
  try {
    const rules = loadRules(db, { entryYear: 112, departmentId: 20, honors: false })
    const courses = [
      ...['普通物理學', '普通化學', '普通生物學', '放射物理'].flatMap((name) => [
        course(`${name}(1)`, 2), course(`${name}實驗(1)`, 1),
        course(`${name}(2)`, 2), course(`${name}實驗(2)`, 1),
      ]),
      course('應用數學(1)', 3), course('輻射安全', 2), course('解剖學', 2), course('解剖學實驗', 1),
      ...['放射診斷原理與技術學', '核子醫學原理與技術學'].flatMap((name) => [
        course(`${name}(1)`, 2), course(`${name}(2)`, 2), course(`${name}實驗`, 1),
      ]),
    ]
    const audit = buildAudit(rules, courses.map((item) => ({
      ...item, code: rules.dept.get(normalizeName(item.name))?.codes?.[0] ?? item.code,
    })), false)
    const required = audit.buckets.find(({ key }) => key === 'required')
    assert.equal(rules.caps.required, 97)
    assert.equal(rules.caps.external, 4)
    assert.equal(required?.counted, 42)
    assert.deepEqual(audit.unclassified, [])
    assert.deepEqual(audit.overflow, [])
    assert.ok(audit.missingRequired.some(({ name }) => name === '書報討論'))
    assert.ok(audit.missingRequired.every(({ name }) => !name.includes('含實驗')))
    const missingLab = buildAudit(rules, courses.map((item) => ({
      ...item, code: rules.dept.get(normalizeName(item.name))?.codes?.[0] ?? item.code,
      status: item.name === '普通物理學實驗(2)' ? 'failed' : item.status,
    })), false)
    assert.equal(missingLab.buckets.find(({ key }) => key === 'required')?.counted, 41)
    assert.ok(missingLab.missingRequired.some(({ name }) => name === '普通物理學實驗(2)'))
    assert.ok(!missingLab.missingRequired.some(({ name }) => name === '普通物理學(2)'))
  } finally {
    db.close()
  }
})

test('台 and 臺 are the same character when matching course names', () => {
  const result = buildAudit({ ...rules, general: map([['臺灣詩．鄉土情', 2, 'core_arts_humanities']]) }, [course('台灣詩．鄉土情', 2)], false)
  assert.equal(result.buckets.find((bucket) => bucket.key === 'core_arts')?.counted, 2)
  assert.deepEqual(result.unclassified, [])
})

test('whole-credit courses fill a cap first and fractional credits stay at two decimals', () => {
  const result = buildAudit(rules, [course("人文多元", 0.3, "passed", "112-1"), course("自然多元", 2), course("人文多元", 1.7)], false)
  const multi = result.buckets.find((bucket) => bucket.key === 'multi')!
  // 上限 4：整數的 2 學分先採計，零頭 0.3 + 1.7 再補滿，不會變成 1.6999…
  assert.deepEqual(multi.items.map((item) => item.credits), [0.3, 2, 1.7])
  assert.ok(result.buckets.every((bucket) => bucket.items.every((item) => Number.isInteger(item.credits * 100))))
  assert.equal(result.graduation.counted, 4)
})
