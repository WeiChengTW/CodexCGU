const test = require('node:test');
const assert = require('node:assert/strict');
const { evaluate } = require('./graduation.js');

const rules = {
  programs: [{ departmentId: 1, entryYear: 115, programName: '大學部', requirements: { total: 128, required: 82, elective: 21, general: 25 }, sources: ['dept.pdf'], rules: [{ key: 'english', threshold: '英文門檻', description: '英文門檻', source: 'dept.pdf' }] }],
  general: [{ entryYear: 115, requirements: [
    { key: 'core', label: '核心課程', credits: 9, description: '核心9', sources: ['ge.pdf'] },
    { key: 'core_arts_credits', label: '藝術與人文思維', credits: 3, description: '藝術3', sources: ['ge.pdf'] },
    { key: 'core_civic_credits', label: '公民與社會探究', credits: 3, description: '公民3', sources: ['ge.pdf'] },
    { key: 'multi', label: '多元', credits: 9, description: '多元9', sources: ['ge.pdf'] },
    { key: 'multi_minimum', label: '多元至少三領域', description: '至少三領域', sources: ['ge.pdf'] },
  ], courseRecommendations: [
    { name: '自然課', code: 'N1', category: 'multi_natural_sciences', credits: 2, term: '115-1', notes: '請確認限制', sources: ['ge.pdf'] },
    { name: '下學期自然課', code: 'N2', category: 'multi_natural_sciences', credits: 2, term: '115-2', sources: ['ge2.pdf'] },
  ], substitutions: [] }],
  courses: [
    { name: '必修甲', code: 'R1', departmentId: 1, entryYear: 115, category: 'department', requirement: 'required', credits: 3, providerType: 'department' },
    { name: '藝術課', code: 'A1', departmentId: 1, entryYear: 115, category: 'core_arts_humanities', requirement: 'required_choice', credits: 3, providerType: 'general_center' },
    { name: '自然課', code: 'N1', departmentId: 1, entryYear: 115, category: 'multi_natural_sciences', requirement: 'elective', credits: 2, providerType: 'general_center' },
  ],
  honors: [{ entryYear: 115, programName: '榮譽學程', sources: ['honors.pdf'], substitutions: [{ target: 'core', credits: 3, eligibilityText: '抵修核心', source: 'honors.pdf' }] }],
};

const profile = { departmentId: 1, entryYear: 115, programName: '大學部', completed: { total: 100, required: 80, elective: 15, general: 5, core_arts_humanities: 0, core_civic_social: 0, multi_humanities_arts: 2, multi_social_sciences: 0, multi_natural_sciences: 0, multi_computing: 0, cross_domain: 0, english: 0 }, confirmations: {} };

test('selects exact cohort and separates actual from projected credits', () => {
  const result = evaluate(rules, profile, [{ name: '必修甲', code: 'R1', departmentId: 1, credits: 3, term: '115-1' }], '115-1');
  assert.equal(result.program.entryYear, 115);
  assert.equal(result.numeric.find((row) => row.key === 'required').earned, 80);
  assert.equal(result.numeric.find((row) => row.key === 'required').projected, 83);
  assert.equal(result.numeric.find((row) => row.key === 'required').missing, 2);
});

test('uses exact catalog evidence for candidate contribution', () => {
  const result = evaluate(rules, profile, [{ name: '陌生課', code: 'X', departmentId: 1, credits: 99, term: '115-1' }], '115-1');
  assert.equal(result.projected.required, 80);
  assert.equal(result.usableCandidates.length, 0);
});

test('does not count a different term candidate', () => {
  const result = evaluate(rules, profile, [{ name: '必修甲', code: 'R1', departmentId: 1, credits: 3, term: '115-2' }], '115-1');
  assert.equal(result.projected.required, 80);
});

test('returns unknown status when a baseline or textual rule is unresolved', () => {
  const result = evaluate(rules, { ...profile, completed: { total: 100 } }, [], '115-1');
  assert.equal(result.numeric.find((row) => row.key === 'required').status, 'unknown');
  assert.equal(result.manual[0].status, 'unknown');
});

test('manual confirmation can resolve textual rule without inventing a numeric value', () => {
  const result = evaluate(rules, { ...profile, confirmations: { 'program-english-0': 'met' } }, [], '115-1');
  assert.equal(result.manual.find((row) => row.id === 'program-english-0').status, 'met');
});

test('recommendations retain exact term, notes, and source', () => {
  const result = evaluate(rules, profile, [], '115-1');
  const recommendation = result.recommendations.find((item) => item.name === '自然課');
  assert.equal(recommendation.notes, '請確認限制');
  assert.equal(recommendation.source, 'ge.pdf');
  assert.equal(result.recommendations.some((item) => item.name === '下學期自然課'), false);
});

test('honors study program is offered only when it addresses an active gap', () => {
  const result = evaluate(rules, profile, [], '115-1');
  assert.equal(result.studyPrograms[0].name, '榮譽學程');
  assert.match(result.studyPrograms[0].reason, /資格/);
});

test('honors program is omitted when no relevant gap remains', () => {
  const complete = { ...profile, completed: { ...profile.completed, core_arts_humanities: 6, core_civic_social: 3, english: 6 } };
  const result = evaluate(rules, complete, [], '115-1');
  assert.deepEqual(result.studyPrograms, []);
});

test('unknown program totals do not become zero', () => {
  const unknownRules = { ...rules, programs: [{ ...rules.programs[0], requirements: { total: null, required: null, elective: null, general: null } }] };
  const result = evaluate(unknownRules, profile, [], '115-1');
  assert.equal(result.numeric.some((row) => row.target === 0), false);
});

test('counts cross-domain credits and distinct multi domains', () => {
  const completed = { ...profile.completed, cross_domain: 2, multi_natural_sciences: 2 };
  const result = evaluate(rules, { ...profile, completed }, [], '115-1');
  assert.equal(result.numeric.find((row) => row.key === 'multi').earned, 6);
  assert.equal(result.numeric.find((row) => row.key === 'multi_minimum').earned, 3);
});

test('holds insufficient incomplete domain totals unknown', () => {
  const completed = { ...profile.completed, cross_domain: null };
  const result = evaluate(rules, { ...profile, completed }, [], '115-1');
  assert.equal(result.numeric.find((row) => row.key === 'multi').status, 'unknown');
  assert.equal(result.numeric.find((row) => row.key === 'multi_minimum').status, 'unknown');
});

test('does not project ambiguous or off-department curriculum courses', () => {
  const ambiguous = { ...rules.courses[0], departmentId: 1, credits: 4 };
  const offDepartment = { ...rules.courses[0], departmentId: 2, name: '外系課', code: 'E' };
  const data = { ...rules, courses: [...rules.courses, ambiguous, offDepartment] };
  const candidates = [
    { name: '必修甲', code: 'R1', departmentId: 1, credits: 3, term: '115-1' },
    { name: '外系課', code: 'E', departmentId: 2, credits: 3, term: '115-1' },
  ];
  const result = evaluate(data, profile, candidates, '115-1');
  assert.equal(result.projected.required, 80);
  assert.equal(result.usableCandidates.length, 0);
});

test('blocks restricted offerings and courses from a different term', () => {
  const data = { ...rules, courses: [
    { name: '今年跨域課', credits: 1, providerType: 'general_center', category: 'cross_domain', academicYear: 115, semester: '1' },
    { name: '前期跨域課', credits: 1, providerType: 'general_center', category: 'cross_domain', academicYear: 114, semester: '1' },
    { name: '限選跨域課', credits: 1, providerType: 'general_center', category: 'cross_domain', academicYear: 115, semester: '1', notes: '限大二以上選修' },
  ] };
  const result = evaluate(data, profile, [], '115-1');
  assert.equal(result.recommendations.some((item) => item.name === '今年跨域課'), true);
  assert.equal(result.recommendations.some((item) => item.name === '前期跨域課' || item.name === '限選跨域課'), false);
});

test('counts an exact-term GE course without adding it to departmental elective credits', () => {
  const data = { ...rules, courses: [
    { name: '今年跨域課', credits: 1, providerType: 'general_center', category: 'cross_domain', academicYear: 115, semester: '1' },
  ] };
  const candidates = [{ name: '今年跨域課', departmentName: '通識中心', credits: 1, term: '115-1' }];
  const result = evaluate(data, profile, candidates, '115-1');
  assert.equal(result.projected.general, 6);
  assert.equal(result.projected.elective, 15);
  assert.equal(result.numeric.find((row) => row.key === 'multi_minimum').projected, 2);
});

test('uses exact-cohort programs and counts only mandatory program options as gates', () => {
  const data = { ...rules, studyPrograms: [
    { departmentId: 1, entryYear: 115, programName: '本系學程', sources: ['dep.pdf'], recommendation: { eligibility: '申請後認列' }, courses: [{ name: '學程課' }] },
    { departmentId: 1, entryYear: 115, programName: '專業學程', sources: ['dep.pdf'], recommendation: { eligibility: '擇一完成' }, creditTreatment: { kind: 'choice_gate' } },
    { departmentId: 1, entryYear: 114, programName: '舊學程' },
    { departmentId: 2, entryYear: 115, programName: '外系學程' },
  ] };
  const result = evaluate(data, profile, [], '115-1');
  assert.equal(result.studyPrograms.find((item) => item.name === '本系學程').courses[0].name, '學程課');
  assert.equal(result.studyPrograms.some((item) => item.name === '舊學程' || item.name === '外系學程'), false);
  assert.equal(result.manual.some((row) => row.id === 'study-本系學程'), false);
  assert.equal(result.manual.find((row) => row.id === 'study-專業學程').status, 'unknown');
});
