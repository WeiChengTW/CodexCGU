(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  if (root) root.CGUGraduation = api;
})(typeof globalThis === "object" ? globalThis : this, function () {
  "use strict";

  const GENERAL_KEYS = new Set([
    "whole_person", "english", "core", "core_arts_credits", "core_civic_credits",
    "core_arts_humanities", "core_civic_social", "multi", "multi_humanities_arts",
    "multi_social_sciences", "multi_natural_sciences", "multi_computing", "cross_domain",
  ]);
  const CORE_DOMAINS = ["core_arts_humanities", "core_civic_social"];
  const MULTI_DOMAINS = ["multi_humanities_arts", "multi_social_sciences", "multi_natural_sciences", "multi_computing", "cross_domain"];
  const DOMAIN_KEYS = new Set([...CORE_DOMAINS, ...MULTI_DOMAINS]);
  const PRIMARY_LABELS = { total: "畢業總學分", required: "系必修學分", elective: "選修學分", general: "通識學分" };
  const BASELINE_KEYS = [...Object.keys(PRIMARY_LABELS), "department_elective", ...DOMAIN_KEYS, "english", "whole_person"];
  const AGGREGATE_KEYS = new Set(["graduation_credits", "required_credits", "elective_credits", "general_education_credits", "department_elective_minimum"]);
  const GE_NAMES = new Set(["通識中心", "通識教育中心", "通識教育", "GeneralEducationCenter", "CenterforGeneralEducation"]);
  const DEPARTMENT_ALIASES = new Map(Object.entries({
    化材系: "化工與材料工程學系", 機械系: "機械工程學系", 醫工系: "生物醫學工程學系", 資工系: "資訊工程學系",
    電子系: "電子工程學系", 電機系: "電機工程學系", AI系: "人工智慧學系", 人工智慧系: "人工智慧學系",
    工管系: "工商管理學系", 工商系: "工商管理學系", 工商管理系: "工商管理學系", 工設系: "工業設計學系", 數金系: "數位金融科技學系", 數金科系: "數位金融科技學系",
    資管系: "資訊管理學系", 醫管系: "醫務管理學系", 中醫系: "中醫學系", 呼治系: "呼吸治療學系",
    學士後護理系: "學士後護理學系", 物治系: "物理治療學系", 生醫系: "生物醫學系", 職治系: "職能治療學系",
    護理系: "護理學系", 醫放系: "醫學影像暨放射科學系", 醫技系: "醫學生物技術暨檢驗學系", 醫學系: "醫學系",
  }));
  const MEDICAL = new Set(["醫學系", "中醫學系"]);
  const HEALTH = new Set(["護理學系", "醫學生物技術暨檢驗學系", "物理治療學系", "職能治療學系", "呼吸治療學系"]);
  const PROGRAMMING_MEDICAL = "程式語言及其醫學應用";
  const PROGRAMMING_HEALTH = "健康應用之程式語言";
  const AI = "人工智慧概論";
  const REQUIRED_COMPUTING = new Set([AI, PROGRAMMING_MEDICAL, PROGRAMMING_HEALTH]);
  const TRANSCRIPT_GE_KEYS = [...DOMAIN_KEYS, "english", "whole_person"];
  const GE_CREDIT_KEYS = ["total", "general", ...TRANSCRIPT_GE_KEYS];
  const ACCEPTED_STATUS = new Set(["passed", "pass", "及格", "通過", "合格", "已通過", "已抵免", "已採認", "recognized", "transferred"]);
  const EXCLUDED_STATUS = new Set([
    "failed", "fail", "不及格", "未通過", "不合格", "withdrawn", "withdraw", "停修", "退選", "撤選",
    "in_progress", "in-progress", "enrolled", "planned", "修課中", "修習中", "在修", "暫選",
  ]);
  const TRANSFER_KIND = new Set(["transfer", "equivalence", "exemption", "substitution", "waiver", "抵免", "抵修", "免修"]);
  const DOMAIN_LABELS = {
    core_arts_humanities: "核心：藝術與人文思維",
    core_civic_social: "核心：公民與社會探究",
    multi_humanities_arts: "多元：人文藝術",
    multi_social_sciences: "多元：社會科學",
    multi_natural_sciences: "多元：自然科學",
    multi_computing: "多元：運算思維",
    cross_domain: "跨域學習與實踐",
  };
  const MAJOR_FIELDS = {
    化工與材料工程學系: ["綠色製程", "材料科技", "生化科技"],
    資訊工程學系: ["資訊系統設計", "資訊應用技術", "計算機網路技術", "人工智慧"],
    電子工程學系: ["人工智慧與晶片系統領域", "奈米材料製程領域", "綠能照明領域", "高頻通訊電子領域"],
  };

  function text(value) { return String(value == null ? "" : value).trim(); }
  function normalize(value) { return text(value).replace(/\s+/g, "").replace(/[（]/g, "(").replace(/[）]/g, ")"); }
  function finite(value) { return (typeof value === "number" || (typeof value === "string" && value.trim() !== "")) && Number.isFinite(Number(value)) && Number(value) >= 0; }
  function numeric(value) { return finite(value) ? Number(value) : null; }
  function array(value) { return Array.isArray(value) ? value : []; }
  function unique(values) { return Array.from(new Set(values.filter(Boolean))); }
  function sourceOf(item) { return array(item && item.sources).length ? array(item.sources) : (item && item.source ? [item.source] : []); }
  function mergeSources(...items) { return unique(items.flatMap((item) => sourceOf(item))); }
  function firstSource(...items) { return mergeSources(...items)[0] || ""; }
  function statusFrom(confirmed, missing, key) {
    const value = confirmed && confirmed[key];
    if (value === "met" || value === "missing") return value;
    return missing === null ? "unknown" : missing <= 0 ? "met" : "missing";
  }
  function completedValue(completed, key) { return finite(completed && completed[key]) ? Number(completed[key]) : null; }
  function departmentName(value) {
    const name = normalize(value).replace(/\(雙主修_單修\)$/, "");
    return DEPARTMENT_ALIASES.get(name) || name;
  }

  function selectProgram(rules, profile) {
    const programs = array(rules && rules.programs).filter((item) =>
      String(item.departmentId) === String(profile && profile.departmentId) &&
      String(item.entryYear) === String(profile && profile.entryYear),
    );
    if (profile && profile.programName) {
      return programs.find((item) => item.programName === profile.programName) || null;
    }
    return programs.length === 1 ? programs[0] : null;
  }

  function selectGeneral(rules, profile) {
    return array(rules && rules.general).find((item) => String(item.entryYear) === String(profile && profile.entryYear)) || null;
  }

  function requirementRows(program, general) {
    const rows = [];
    const programRequirements = (program && program.requirements) || {};
    const generalRequirements = array(general && general.requirements);
    const used = new Set();
    if (program) Object.entries(PRIMARY_LABELS).forEach(([key, label]) => {
      const target = numeric(programRequirements[key]);
      rows.push({ key, label, target, unit: "學分", source: firstSource(program) });
      used.add(key);
    });
    const electiveMinimum = array(program?.rules).find((rule) =>
      rule.key === "department_elective_minimum" && numeric(rule.credits) !== null,
    );
    if (electiveMinimum) rows.push({
      key: "department_elective", label: "系內選修最低學分", target: numeric(electiveMinimum.credits),
      unit: "學分", source: firstSource(electiveMinimum, program),
    });
    generalRequirements.forEach((rule) => {
      const key = rule.key;
      const target = numeric(rule.credits);
      if (!GENERAL_KEYS.has(key) || target === null || used.has(key)) return;
      const label = rule.label || DOMAIN_LABELS[key] || key;
      rows.push({ key, label, target, unit: "學分", source: firstSource(rule, general) });
      used.add(key);
    });
    const coreMinimum = generalRequirements.find((rule) => rule.key === "core_minimum");
    const multiMinimum = generalRequirements.find((rule) => rule.key === "multi_minimum");
    if (coreMinimum) rows.push({ key: "core_minimum", label: "核心課程涵蓋領域", target: 2, unit: "領域", source: firstSource(coreMinimum, general) });
    if (multiMinimum) rows.push({ key: "multi_minimum", label: "多元選修涵蓋領域", target: 3, unit: "領域", source: firstSource(multiMinimum, general) });
    return rows;
  }

  function courseMatchesTerm(course, term) {
    if (!term) return false;
    const direct = course && (course.term || course.courseTerm);
    if (direct && (String(direct) === String(term) || String(direct).replace("/", "-") === String(term))) return true;
    const match = String(term).match(/^(\d+)-(\d+)$/);
    if (!match) return false;
    const year = course && (course.academicYear ?? course.ACADMICYEAR ?? course.entryYear);
    const semester = course && (course.semester ?? course.ACADMICTERM ?? course.termNo);
    return year != null && semester != null && String(year) === match[1] && String(semester) === match[2];
  }

  function recordMatchesTerm(record, term) {
    if (!term || !record) return false;
    if (record && (record.term || record.courseTerm)) return courseMatchesTerm(record, term);
    const match = String(term).match(/^(\d+)[/-](\d+)$/);
    if (!match) return false;
    const year = record && (record.academicYear ?? record.ACADMICYEAR);
    const semester = record && (record.semester ?? record.ACADMICTERM);
    if (year === null || year === undefined || year === "" || semester === null || semester === undefined || semester === "") return false;
    return String(year) === match[1] && String(semester) === match[2];
  }

  function ownsDepartment(record, context) {
    if (!context.program || context.program.coverage === "missing") return false;
    return String(record.departmentId) === String(context.profile.departmentId) &&
      String(record.entryYear) === String(context.profile.entryYear) &&
      (!record.programName || record.programName === context.program.programName);
  }

  function isGeneral(record) {
    return record.providerType === "general_center" || GENERAL_KEYS.has(record.category);
  }

  function specialtyAllowed(course, context) {
    const name = normalize(course.name);
    const department = departmentName(context.department?.name);
    if (name === PROGRAMMING_MEDICAL) return MEDICAL.has(department);
    if (name === PROGRAMMING_HEALTH) return HEALTH.has(department);
    if (name === AI && ["管理學院", "智慧運算學院"].includes(context.department?.college)) return false;
    return true;
  }

  function restricted(course, context) {
    if (!specialtyAllowed(course, context)) return true;
    const name = normalize(course.name);
    const notes = normalize(course.notes).replace(/[／]/g, "/");
    if (name === PROGRAMMING_MEDICAL || name === PROGRAMMING_HEALTH) return false;
    return /不得|須具備|需具備|需通過|須修畢|須先|須年滿|甄選|限大[一二三四]|限.{0,18}選修|經.{0,6}同意/.test(notes);
  }

  function exactCandidateRecords(rules, course, context, term) {
    const candidates = array(rules && rules.courses);
    const name = normalize(course && course.name);
    const code = normalize(course.code || course.callId || course.courseCode).toUpperCase();
    const matches = candidates.filter((record) => {
      const isGen = isGeneral(record);
      if (isGen ? !recordMatchesTerm(record, term) : !ownsDepartment(record, context)) return false;
      if (!name || normalize(record.name) !== name || restricted(record, context)) return false;
      const recordCode = normalize(record.code).toUpperCase();
      if (code && recordCode && code !== recordCode) return false;
      if (course.departmentId && record.departmentId && String(course.departmentId) !== String(record.departmentId)) return false;
      if (course.departmentName) {
        const provider = isGen ? GE_NAMES.has(normalize(course.departmentName)) :
          departmentName(course.departmentName) === departmentName(record.providerName || context.department?.name);
        if (!provider) return false;
      } else if (code && recordCode) return code === recordCode;
      else if (course.departmentId == null || !record.departmentId || String(course.departmentId) !== String(record.departmentId)) return false;
      return true;
    });
    const matchesByCode = code ? matches.filter((item) => normalize(item.code).toUpperCase() === code) : [];
    const records = matchesByCode.length ? matchesByCode : matches;
    const distinct = new Set(records.map((record) => JSON.stringify(
      [isGeneral(record), isGeneral(record) ? record.category : "", record.requirement, numeric(record.credits)],
    )));
    return distinct.size === 1 ? records : [];
  }

  function departmentBucket(record) {
    if (/學程|工程組|材料組|卓越畢業生/.test(normalize(record.category))) return "";
    if (record.requirement === "required") return "required";
    if (record.requirement === "elective") return "elective";
    return "";
  }

  function countsAsOwnElective(record) {
    return departmentBucket(record) === "elective" &&
      !/共構|外系|他系|跨系|跨院|自由選修/.test(normalize(record.category));
  }

  function graduationContext(rules, profile) {
    const safeProfile = profile || {};
    const context = {
      profile: safeProfile,
      program: selectProgram(rules, safeProfile),
      general: selectGeneral(rules, safeProfile),
      department: array(rules?.departments).find((item) => String(item.id) === String(safeProfile.departmentId)),
    };
    context.major = majorDefinition(rules, context);
    return context;
  }

  function majorCategory(value, names) {
    const label = normalize(value).replace(/^(?:三大領域專業選修|選修)/, "");
    return names.includes(label) ? label : "";
  }

  function majorDefinition(rules, context) {
    const name = departmentName(context.department?.name);
    const fields = MAJOR_FIELDS[name];
    const program = context.program;
    if (!fields || !program || program.coverage === "missing") return null;
    const choices = array(program.rules).filter((item) => item.key === "major_field_distribution");
    const descriptions = unique(choices.map((item) => item.description));
    if (descriptions.length !== 1) return null;
    const description = descriptions[0];
    const curriculum = array(rules?.courses).filter((record) => record.programName === program.programName &&
      ownsDepartment(record, context) && countsAsOwnElective(record));
    const covered = new Set(curriculum
      .map((record) => majorCategory(record.category, fields)).filter(Boolean));
    const sources = mergeSources(...choices, program);
    if (!covered.size) return null;
    const result = {
      fields, covered, sources, description,
      scope: JSON.stringify([String(program.departmentId), String(program.entryYear), program.programName]),
    };
    const wording = normalize(description);
    const perField = wording.match(/每(?:個選定)?領域至少(?:修滿)?(\d+)學分/);
    if (/四(?:大|個)?領域(?:中)?選二/.test(wording) && perField) {
      return { ...result, perField: Number(perField[1]), minimumFields: 2 };
    }
    if (/任二領域/.test(description)) return { ...result, minimumFields: 2 };
    if (/化學工程組/.test(wording) && /材料工程組/.test(wording) && /5門/.test(wording)) {
      const track = normalize(context.profile.trackName || context.profile.programName);
      const trackRule = track === "化學工程組"
        ? { fields: ["綠色製程", "生化科技"], courseName: "單元操作與輸送現象(3)" }
        : track === "材料工程組" ? { fields: ["材料科技"], courseName: "物理冶金" } : null;
      if (trackRule) trackRule.namedCourseCovered = curriculum.some((record) =>
        normalize(record.name) === normalize(trackRule.courseName) && trackRule.fields.includes(majorCategory(record.category, fields)));
      return { ...result, trackRule, trackRequired: true };
    }
    return result;
  }

  function majorCourseEvidence(context, records, ownElective) {
    if (!context.major || !ownElective) return {};
    const labels = array(records).filter((record) => record.programName === context.program.programName)
      .map((record) => normalize(record.category));
    const domains = unique(labels.map((label) => majorCategory(label, context.major.fields)));
    const unclear = labels.some((label) => !majorCategory(label, context.major.fields) &&
      !/^(?:核心選修|共同選修|系選修|選修|專業選修|選修學院共構課程|院共構課程)$/.test(label));
    return { domains, domainMatchUnclear: !labels.length || unclear };
  }

  function majorCourseId(course) {
    const code = normalize(course?.code || course?.callId || course?.courseCode).toUpperCase();
    return code ? "code:" + code : "name:" + normalize(course?.name);
  }

  function majorCreditRow(base, earned, lower, projected, projectedLower) {
    const missing = base.target != null && lower != null && lower >= base.target ? 0 : gap(base.target, earned);
    const projectedMissing = base.target != null && projectedLower != null && projectedLower >= base.target ? 0 : gap(base.target, projected);
    return {
      ...base, earned, completedLowerBound: lower, projected, projectedLowerBound: projectedLower,
      missing, projectedMissing, status: statusFrom(null, missing, base.key),
    };
  }

  function majorProgress(context, history, candidates = []) {
    const definition = context.major;
    if (!definition) return null;
    const scopeMatches = history?.scope === definition.scope;
    const entries = scopeMatches ? array(history.entries) : [];
    const knownRows = scopeMatches && history.complete === true;
    const state = { records: new Map(), incomplete: new Set(), allocations: [] };
    const projectedState = { records: new Map(), incomplete: new Set(), allocations: [] };
    const add = (selection, entry) => {
      const valid = array(entry.domains).filter((name) => definition.fields.includes(name));
      const course = entry.course;
      const id = majorCourseId(course);
      if (entry.domainMatchUnclear || !valid.length) {
        if (entry.domainMatchUnclear) definition.fields.forEach((name) => selection.incomplete.add(name));
        return;
      }
      const explicit = context.profile.domainAllocations?.[id] ?? entry.domainAllocation;
      const domain = valid.length === 1 ? valid[0] : valid.includes(explicit) ? explicit : "";
      if (!domain) {
        valid.forEach((name) => selection.incomplete.add(name));
        selection.allocations.push({ id, course, credits: entry.credits, domains: valid, source: entry.sources?.[0] || definition.sources[0] || "" });
        return;
      }
      if (!selection.records.has(domain)) selection.records.set(domain, []);
      selection.records.get(domain).push(entry);
    };
    entries.forEach((entry) => { add(state, entry); add(projectedState, entry); });
    for (const { course, records, credits, category } of candidates) {
      if (category !== "elective" || !records.every(countsAsOwnElective)) continue;
      add(projectedState, { course, credits, ...majorCourseEvidence(context, records, true) });
    }
    const conditions = (field, selection) => knownRows && definition.covered.has(field) && !selection.incomplete.has(field);
    const creditsIn = (field, selection) => {
      const assigned = selection.records.get(field) || [];
      const credits = Number(assigned.reduce((sum, entry) => sum + entry.credits, 0).toFixed(6));
      return credits > 0 || conditions(field, selection) ? credits : null;
    };
    const domains = definition.fields.map((field) => {
      const lower = creditsIn(field, state);
      const projectedLower = creditsIn(field, projectedState);
      return majorCreditRow({
        key: "major-" + field, label: field, target: definition.perField ?? null, unit: "學分",
        source: definition.sources[0] || "", description: definition.description,
        coverage: definition.covered.has(field) ? "source_backed" : "missing",
        courseCount: (state.records.get(field) || []).length,
        projectedCourseCount: (projectedState.records.get(field) || []).length,
      }, conditions(field, state) ? lower : null, lower, conditions(field, projectedState) ? projectedLower : null, projectedLower);
    });
    let gate = null;
    const complete = (selection, fields) => fields.every((name) => conditions(name, selection));
    if (definition.minimumFields) {
      const qualifying = (selection) => definition.fields.filter((field) => {
        const amount = creditsIn(field, selection);
        return definition.perField ? amount >= definition.perField : amount > 0;
      }).length;
      const earned = qualifying(state);
      const projected = qualifying(projectedState);
      gate = majorCreditRow({
        key: "major_field_distribution", label: "專業選修符合領域", target: definition.minimumFields, unit: "領域",
        source: definition.sources[0] || "", description: definition.description,
      }, complete(state, definition.fields) ? earned : null, knownRows || earned ? earned : null,
      complete(projectedState, definition.fields) ? projected : null, knownRows || projected ? projected : null);
    }
    if (definition.trackRule) {
      const track = definition.trackRule;
      const eligible = (selection) => track.fields.flatMap((field) => selection.records.get(field) || []);
      const lowerBound = eligible(state).length;
      const projectedLowerBound = eligible(projectedState).length;
      gate = majorCreditRow({
        key: "major_track_course_count", label: "組別指定領域選修門數", target: 5, unit: "門",
        source: definition.sources[0] || "", description: definition.description,
      }, complete(state, track.fields) ? lowerBound : null, lowerBound || knownRows ? lowerBound : null,
      complete(projectedState, track.fields) ? projectedLowerBound : null, projectedLowerBound || knownRows ? projectedLowerBound : null);
      const hasNamedCourse = (selection) => eligible(selection).some(({ course }) => normalize(course?.name) === normalize(track.courseName));
      gate.requiredCourse = track.courseName;
      gate.requiredCourseStatus = hasNamedCourse(state) ? "met" :
        track.namedCourseCovered && complete(state, track.fields) ? "missing" : "unknown";
      gate.requiredCourseProjected = hasNamedCourse(projectedState);
    }
    return {
      scope: definition.scope, entries, complete: knownRows, domains, gate,
      allocations: state.allocations, projectedAllocations: projectedState.allocations,
      description: definition.description, sources: definition.sources,
      trackRequired: definition.trackRequired === true && !definition.trackRule,
    };
  }

  function alreadyCompleted(candidate, record, profile) {
    const code = normalize(candidate.code || candidate.callId || record?.code).toUpperCase();
    const name = normalize(candidate.name || record?.name);
    const provider = departmentName(candidate.departmentName || record?.providerName);
    const departmentId = candidate.departmentId ?? record?.departmentId;
    return array(profile.completedCourses).some((other) => {
      const otherCode = normalize(other.code).toUpperCase();
      if (code && otherCode) return code === otherCode;
      if (!name || name !== normalize(other.name)) return false;
      if (departmentId != null && other.departmentId != null) return String(departmentId) === String(other.departmentId);
      const otherProvider = departmentName(other.departmentName);
      if (provider && otherProvider) return provider === otherProvider;
      const otherCategory = other.category;
      const category = record && (isGeneral(record) ? record.category : departmentBucket(record));
      return Boolean(category && category === otherCategory);
    });
  }

  function collectCredits(context, candidates, rules, term) {
    const actual = Object.fromEntries(BASELINE_KEYS.map((key) => [key, completedValue(context.profile.completed, key)]));
    const projected = { ...actual };
    const actualLower = Object.fromEntries(BASELINE_KEYS.map((key) => [key, actual[key] ?? completedValue(context.profile.completedLowerBounds, key)]));
    const projectedLower = { ...actualLower };
    const recognized = new Set();
    const usable = [];
    for (const course of array(candidates)) {
      if (!courseMatchesTerm(course, term)) continue;
      const records = exactCandidateRecords(rules, course, context, term);
      const record = records[0];
      if (!record || alreadyCompleted(course, record, context.profile)) continue;
      const credits = numeric(course.credits) ?? numeric(record.credits);
      if (credits === null || (numeric(record.credits) !== null && credits !== numeric(record.credits))) continue;
      const category = isGeneral(record)
        ? REQUIRED_COMPUTING.has(normalize(record.name)) ? "computing_required" : record.category
        : departmentBucket(record);
      if (!category || (isGeneral(record) && !context.general)) continue;
      const key = [normalize(record.name), category, record.departmentId || ""].join("|");
      if (recognized.has(key)) continue;
      recognized.add(key);
      usable.push({ course, record, records, credits, category });
    }
    const limits = semesterLimits(context.general, usable);
    const add = (key, credits) => {
      if (projected[key] != null) projected[key] += credits;
      if (key in projectedLower) projectedLower[key] = (projectedLower[key] ?? 0) + credits;
    };
    for (const { record, records, category, credits } of usable) {
      if (limits.blocked.has(category)) continue;
      add("total", credits);
      if (isGeneral(record)) add("general", credits);
      add(category, credits);
      if (category === "elective" && records.every(countsAsOwnElective)) add("department_elective", credits);
    }
    const selectedDomains = (values) => Object.fromEntries([...DOMAIN_KEYS].map((key) => [key, values[key]]));
    return { actual, projected, actualLower, projectedLower, actualDomains: selectedDomains(actual), projectedDomains: selectedDomains(projected), usable, limits };
  }

  function semesterLimits(general, usable) {
    const core = usable.filter(({ category }) => CORE_DOMAINS.includes(category));
    const multi = usable.filter(({ category }) => MULTI_DOMAINS.includes(category));
    const rules = array(general && general.requirements);
    const coreRule = rules.find((rule) => rule.key === "core_semester_limit");
    const multiRule = rules.find((rule) => rule.key === "multi_semester_limit");
    const perDomain = /各選/.test(coreRule?.description || "");
    const coreMax = numeric(coreRule?.credits) ?? (perDomain ? 1 : 2);
    const multiCredits = multi.reduce((total, row) => total + row.credits, 0);
    const multiMax = numeric(multiRule?.credits);
    const blocked = new Set();
    if (coreRule && !perDomain && core.length > coreMax) CORE_DOMAINS.forEach((key) => blocked.add(key));
    if (coreRule && perDomain) CORE_DOMAINS.forEach((key) => {
      if (core.filter(({ category }) => category === key).length > coreMax) blocked.add(key);
    });
    if (multiMax !== null && multiCredits > multiMax) MULTI_DOMAINS.forEach((key) => blocked.add(key));
    return { core, multiCredits, multiMax, coreRule, coreMax, perDomain, blocked };
  }

  function amountForRule(row, values, lowerBound = false) {
    const domains = row.key.startsWith("core") ? CORE_DOMAINS : MULTI_DOMAINS;
    switch (row.key) {
      case "core":
      case "multi": {
        const subtotal = domains.reduce((sum, key) => sum + (values[key] || 0), 0);
        return domains.every((key) => values[key] != null) || (lowerBound && domains.some((key) => values[key] != null)) ? subtotal : null;
      }
      case "core_minimum":
      case "multi_minimum": {
        const count = domains.filter((key) => values[key] > 0).length;
        return domains.every((key) => values[key] != null) || (lowerBound && domains.some((key) => values[key] != null)) ? count : null;
      }
      case "core_arts_credits":
        return values.core_arts_humanities;
      case "core_civic_credits":
        return values.core_civic_social;
      default:
        return values[row.key] ?? null;
    }
  }

  function gap(target, amount) {
    return amount == null || target == null ? null : Number(Math.max(0, target - amount).toFixed(6));
  }

  function numericResults(program, general, creditState) {
    return requirementRows(program, general).map((row) => creditProgress(row, creditState));
  }

  function creditProgress(row, creditState) {
    const earned = amountForRule(row, creditState.actual);
    const projected = amountForRule(row, creditState.projected);
    const completedLowerBound = earned ?? amountForRule(row, creditState.actualLower, true);
    const projectedLowerBound = projected ?? amountForRule(row, creditState.projectedLower, true);
    const missing = row.target != null && completedLowerBound != null && completedLowerBound >= row.target ? 0 : gap(row.target, earned);
    const projectedMissing = row.target != null && projectedLowerBound != null && projectedLowerBound >= row.target ? 0 : gap(row.target, projected);
    return { ...row, earned, projected, completedLowerBound, projectedLowerBound, missing, projectedMissing, status: statusFrom(null, missing, row.key) };
  }

  function generalDomainRows(general, creditState) {
    if (!general) return [];
    const requirements = array(general.requirements);
    return TRANSCRIPT_GE_KEYS.map((key) => {
      const ruleKey = key === "core_arts_humanities" ? "core_arts_credits" : key === "core_civic_social" ? "core_civic_credits" : key;
      const rule = requirements.find((item) => item.key === ruleKey);
      const related = requirements.find((item) => item.key === (CORE_DOMAINS.includes(key) ? "core" : "multi"));
      return creditProgress({
        key, label: DOMAIN_LABELS[key] || rule?.label || (key === "english" ? "英文領域" : "全人領域"),
        target: numeric(rule?.credits), unit: "學分", source: firstSource(rule, related, general),
      }, creditState);
    }).filter((row) => row.key !== "whole_person" || row.target !== null);
  }

  function manualRules(context, study) {
    const { program, general, profile, department } = context;
    const rows = [];
    const descriptions = new Set();
    const push = (id, label, description, sources, key) => {
      const wording = normalize(description);
      if (!wording || descriptions.has(wording)) return;
      descriptions.add(wording);
      const confirmation = profile && profile.confirmations && profile.confirmations[id];
      rows.push({ id, key, label, description, source: sources[0] || "", sources, status: confirmation === "met" || confirmation === "missing" ? confirmation : "unknown" });
    };
    array(program && program.rules).forEach((rule, index) => {
      if (AGGREGATE_KEYS.has(rule.key) && !rule.threshold) return;
      if (rule.key === "other" && /語文中心|英文畢業/.test(rule.description || rule.threshold) &&
          program.rules.some((other) => other.key === "english")) return;
      const label = rule.label || (rule.key === "english" ? "英文畢業門檻" : "系所門檻");
      push(`program-${rule.key}-${index}`, label, rule.description || rule.threshold, mergeSources(rule, program), rule.key);
    });
    array(general && general.requirements).forEach((rule, index) => {
      const key = rule.key;
      if (GENERAL_KEYS.has(key) || /_semester_limit$|^honors_|^cross_domain_first_year$|^core_minimum$|^multi_minimum$/.test(key)) return;
      const name = departmentName(department?.name);
      if (key === "computing_required_health" && !HEALTH.has(name)) return;
      if (key === "computing_required_medical" && !MEDICAL.has(name)) return;
      let description = rule.description || rule.threshold;
      if (key === "computing_required_ai") {
        const course = department?.college === "管理學院" ? "人工智慧語言與產業應用" :
          department?.college === "智慧運算學院" ? "AI程式語言" : "";
        if (course) description = `確認「${course}」已依校方規定抵免「人工智慧概論」1 學分。`;
        else description = "確認已修「人工智慧概論」1 學分。";
      }
      push(`general-${key}-${index}`, rule.label || key, description, mergeSources(rule, general), key);
    });
    for (const item of study) {
      if (item.creditTreatment?.kind !== "choice_gate" || !item.recommendation?.eligibility) continue;
      push(`study-${item.name}`, `${item.name}畢業門檻`, item.recommendation.eligibility, item.sources, "study_program");
    }
    return rows;
  }

  function recommendationLabels(numericRows, projected) {
    const missing = new Map(numericRows.map((row) => [row.key, row.projectedMissing]));
    const labels = new Map();
    const add = (key, label, priority, gapKey) => {
      if (!labels.has(key)) labels.set(key, { label, priority, gapKey });
    };
    const coreGaps = ["core_arts_credits", "core_civic_credits"];
    CORE_DOMAINS.forEach((key, position) => {
      const gapKey = coreGaps[position];
      if (missing.get(gapKey) > 0) add(key, DOMAIN_LABELS[key], 0, gapKey);
      if (missing.get("core_minimum") > 0 && projected[key] === 0) add(key, DOMAIN_LABELS[key], 1, "core_minimum");
      if (missing.get("core") > 0 && (!missing.has(gapKey) || missing.get(gapKey) > 0)) add(key, DOMAIN_LABELS[key], 2, "core");
    });
    if (missing.get("multi_minimum") > 0) MULTI_DOMAINS.filter((key) => projected[key] === 0)
      .forEach((key) => add(key, DOMAIN_LABELS[key], 1, "multi_minimum"));
    if (missing.get("multi") > 0) MULTI_DOMAINS.forEach((key) => add(key, DOMAIN_LABELS[key], 2, "multi"));
    ["whole_person", "english", "required", "elective"].filter((key) => missing.get(key) > 0).forEach((key) =>
      add(key, numericRows.find((item) => item.key === key).label, key === "required" ? 1 : 3, key),
    );
    if (missing.get("department_elective") > 0) {
      labels.set("elective", { label: "系內選修最低學分", priority: 3, gapKey: "department_elective", ownOnly: true });
    }
    return labels;
  }

  function gapFit(credits, missing) {
    if (missing == null || credits == null) return null;
    const distance = Number(Math.abs(credits - missing).toFixed(6));
    return { distance, meets: credits >= missing || distance === 0, exact: distance === 0 };
  }

  function compareFit(a, b) {
    return (a?.distance ?? Infinity) - (b?.distance ?? Infinity) || Number(Boolean(b?.meets)) - Number(Boolean(a?.meets));
  }

  function candidateCreditRules(category) {
    if (category === CORE_DOMAINS[0]) return ["core_arts_credits", "core", "core_minimum"];
    if (category === CORE_DOMAINS[1]) return ["core_civic_credits", "core", "core_minimum"];
    if (MULTI_DOMAINS.includes(category)) return ["multi", "multi_minimum"];
    return [category];
  }

  function majorAssessment(context, progress, course, records, projected = false) {
    if (!progress || !records.length || !records.every(countsAsOwnElective)) return null;
    const evidence = majorCourseEvidence(context, records, true);
    if (!evidence.domains?.length && !evidence.domainMatchUnclear) return null;
    const assigned = context.profile.domainAllocations?.[majorCourseId(course)];
    const field = evidence.domains?.length === 1 ? evidence.domains[0] :
      evidence.domains?.includes(assigned) ? assigned : "";
    const domain = progress.domains.find((row) => row.label === field);
    const { gate } = progress;
    const amountMissing = (row) => projected ? row?.projectedMissing : row?.missing;
    const assessment = (row, contribution, status = row.status, missing = row.missing) => ({
      key: row.key, label: row.label, missing, projectedMissing: row.projectedMissing, status, unit: row.unit,
      wouldApply: contribution > 0, contribution, specialization: true,
    });
    const unknown = () => ({
      key: gate?.key || "major_field_distribution", label: gate?.label || "專業選修領域",
      status: "unknown", wouldApply: false, specialization: true,
    });
    if (!gate) return unknown();
    const track = context.major.trackRule;
    const inTrack = track?.fields.includes(field);
    if (track && inTrack && !evidence.domainMatchUnclear && normalize(course.name) === normalize(track.courseName) &&
        gate.requiredCourseStatus === "missing" && !gate.requiredCourseProjected) {
      return assessment({ key: "major_track_required_course", label: `${track.courseName}（組別指定）`,
        unit: "門", projectedMissing: 1 }, 1, "missing", 1);
    }
    if (amountMissing(gate) === 0 || gate.projectedMissing === 0) return null;
    if (!domain || evidence.domainMatchUnclear || amountMissing(gate) == null) return unknown();
    if (track) return inTrack ? assessment(gate, 1) : null;
    if (domain.target != null) return amountMissing(domain) > 0 ? assessment(domain, numeric(course.credits)) : null;
    const domainCredits = projected ? domain.projected : domain.earned;
    return domainCredits === 0 ? assessment(gate, 1) : null;
  }

  function assessCandidate(rules, profile, candidate, term, evaluation) {
    const context = graduationContext(rules, profile);
    const normalizedTerm = normalize(term || transcriptTerm(candidate || {})).replace("/", "-");
    const credits = numeric(candidate?.credits);
    const result = {
      status: "unknown", category: null, credits, assessments: [], fit: null,
      reason: "課程的學期、學分或採認類別需確認。",
    };
    if (!candidate || !courseMatchesTerm(candidate, normalizedTerm)) return result;
    const records = exactCandidateRecords(rules, candidate, context, normalizedTerm);
    const record = records[0];
    if (!record) {
      if (alreadyCompleted(candidate, null, context.profile)) return { ...result, status: "completed", reason: "成績單已有此科目。" };
      return result;
    }
    const earned = credits ?? numeric(record.credits);
    const category = isGeneral(record) ? record.category : departmentBucket(record);
    Object.assign(result, { category: category || null, credits: earned });
    if (alreadyCompleted(candidate, record, context.profile)) return { ...result, status: "completed", reason: "成績單已有此科目。" };
    if (!category || (isGeneral(record) && !context.general) || earned === null ||
        (numeric(record.credits) !== null && earned !== numeric(record.credits))) return result;
    if (REQUIRED_COMPUTING.has(normalize(record.name)) || earned <= 0) {
      return { ...result, status: "not_applicable", reason: "此課請依獨立修課門檻確認。" };
    }
    const current = evaluation || evaluate(rules, profile, [], normalizedTerm);
    if (isGeneral(record) && !canAddCourse(current.limits, category, earned)) {
      return { ...result, status: "not_applicable", reason: "目前暫選已達此類課程的每學期認列上限。" };
    }
    const potential = candidateCreditRules(category);
    if (category === "elective" && records.every(countsAsOwnElective)) potential.push("department_elective");
    const existingDomain = current.actual?.[category];
    const projectedDomain = current.projected?.[category];
    result.assessments = potential.map((key) => {
      const row = array(current.numeric).find((item) => item.key === key);
      if (!row) return null;
      return {
        key, label: row.label, missing: row.missing, projectedMissing: row.projectedMissing, status: row.status, unit: row.unit,
        wouldApply: row.unit === "領域" ? projectedDomain === 0 : true,
      };
    }).filter(Boolean);
    const specialization = category === "elective" && majorAssessment(context, current.specializationDetails, { ...candidate, credits: earned }, records);
    if (specialization) result.assessments.push(specialization);
    const domainCredit = result.assessments.find((row) => row.key === "core_arts_credits" || row.key === "core_civic_credits");
    const relevant = domainCredit ? result.assessments.filter((row) => row.key === domainCredit.key) : result.assessments;
    const gaps = relevant.filter((row) => row.status === "missing" && row.wouldApply && row.projectedMissing > 0);
    const selected = gaps.find((row) => row.specialization) ||
      gaps.find((row) => row.key === "department_elective") || gaps.find((row) => row.unit === "學分") || gaps[0];
    if (selected) return {
      ...result, status: "recommended", recommendationKey: selected.key,
      fit: gapFit(selected.contribution ?? (selected.unit === "領域" ? 1 : earned), selected.projectedMissing),
      reason: `可補「${selected.label}」。`,
    };
    if (relevant.length && relevant.every((row) => row.status === "met" || (row.unit === "領域" && existingDomain > 0 && row.status !== "unknown"))) {
      return { ...result, status: "fulfilled", reason: "此類別已達要求，不需再推薦此類選修。" };
    }
    if (relevant.length && relevant.every((row) => row.status !== "unknown" && !row.wouldApply)) {
      return { ...result, status: "not_applicable", reason: "此課不增加所缺領域數。" };
    }
    return result;
  }

  function canAddCourse(limits, category, credits) {
    if (!limits) return true;
    if (CORE_DOMAINS.includes(category) && limits.coreRule) {
      if (limits.perDomain) return limits.core.filter((item) => item.category === category).length < limits.coreMax;
      return limits.core.length < limits.coreMax;
    }
    if (MULTI_DOMAINS.includes(category) && limits.multiMax !== null) return limits.multiCredits + credits <= limits.multiMax;
    return true;
  }

  function recommendations(rules, context, state, term, numericRows, specialization) {
    if (!term || !context.profile.entryYear) return [];
    const { general, program } = context;
    const labels = recommendationLabels(numericRows, state.projected);
    const direct = array(general && (general.courseRecommendations || general.courses));
    const selected = new Set(state.usable.map(({ course }) => normalize(course.name)));
    const choices = new Map();
    const recordsByIdentity = new Map();
    const courses = array(rules && rules.courses);
    const majorIdentity = (course) => JSON.stringify([normalize(course.name), departmentName(course.providerName), numeric(course.credits)]);
    if (specialization?.gate) for (const course of courses) {
      if (isGeneral(course) || !ownsDepartment(course, context)) continue;
      const key = majorIdentity(course);
      if (!recordsByIdentity.has(key)) recordsByIdentity.set(key, []);
      recordsByIdentity.get(key).push(course);
    }
    for (const course of direct.concat(courses)) {
      const gen = isGeneral(course);
      if (gen ? !general || !recordMatchesTerm(course, term) : !ownsDepartment(course, context)) continue;
      const category = gen ? course.category : departmentBucket(course);
      const domain = category === "elective" && specialization?.gate &&
        majorAssessment(context, specialization, course, recordsByIdentity.get(majorIdentity(course)) || [], true);
      const reason = labels.get(category);
      const name = normalize(course.name);
      const credits = numeric(course.credits);
      const fillsDomain = domain?.wouldApply && domain.projectedMissing > 0;
      if ((!reason && !fillsDomain) || !name || selected.has(name) || restricted(course, context) || alreadyCompleted(course, course, context.profile)) continue;
      if (!fillsDomain && reason?.ownOnly && !countsAsOwnElective(course)) continue;
      if (gen && REQUIRED_COMPUTING.has(name)) continue;
      if (gen && (credits === null || credits <= 0 || !canAddCourse(state.limits, category, credits))) continue;
      if (!gen && (credits === null || credits <= 0)) continue;
      const gapRow = fillsDomain ? domain : numericRows.find((row) => row.key === reason.gapKey);
      const creditRow = fillsDomain ? domain : gapRow?.unit === "領域"
        ? numericRows.find((row) => row.key === (CORE_DOMAINS.includes(category) ? "core" : "multi") && row.projectedMissing > 0)
        : gapRow;
      const fit = creditRow ? gapFit(creditRow.contribution ?? credits, creditRow.projectedMissing) : gapFit(1, gapRow?.projectedMissing);
      const key = fillsDomain ? domain.key : category;
      const caveat = gen ? "" : "適用入學科目表所列課程，當期開課與學分採認須另依課程查詢確認。";
      const option = {
        name: course.name,
        label: fillsDomain ? domain.label : reason.label,
        priority: fillsDomain ? 2 : reason.priority,
        credits,
        source: firstSource(course, gen ? general : program),
        notes: [course.notes, caveat].filter(Boolean).join(" "),
        code: course.code || "",
        kind: gen ? "offering" : "curriculum",
        category,
        gapKey: fillsDomain ? domain.key : reason.gapKey,
        unit: gapRow?.unit,
        specialization: Boolean(fillsDomain),
        fit,
      };
      const current = choices.get(key);
      if (!current || compareFit(option.fit, current.fit) < 0) choices.set(key, option);
    }
    return [...choices.values()].sort((a, b) => a.priority - b.priority || compareFit(a.fit, b.fit) || Number(a.kind === "curriculum") - Number(b.kind === "curriculum"))
      .slice(0, 20);
  }

  function studyPrograms(rules, profile, numericRows) {
    const sourcePrograms = array(rules && rules.studyPrograms).filter((item) =>
      String(item.departmentId) === String(profile && profile.departmentId) &&
      String(item.entryYear) === String(profile && profile.entryYear),
    );
    const honors = array(rules && rules.honors).find((item) => String(item.entryYear) === String(profile && profile.entryYear));
    const result = sourcePrograms.filter((item) => !item.recommendation?.track || String(profile.programName || "").includes(item.recommendation.track)).map((item) => ({
      name: item.programName,
      reason: item.recommendation && item.recommendation.note || "來源列出此系所與入學年度的學程課程，申請與認列仍須依系所公告確認。",
      sources: sourceOf(item),
      requirements: item.recommendation ? [{
        target: "program",
        credits: item.recommendation.requiredCredits,
        description: item.recommendation.eligibility || item.recommendation.note || "需人工確認",
        sources: sourceOf(item),
      }] : [],
      courses: array(item.courses),
      recommendation: item.recommendation || null,
      creditTreatment: item.creditTreatment || null,
      sourceCategories: array(item.sourceCategories),
      status: item.recommendation?.eligible === false ? "reference" : "unknown",
    }));
    if (!honors) return result;
    const gaps = new Set(numericRows.filter((row) => row.projectedMissing > 0)
      .map((row) => row.key.startsWith("core") ? "core" : row.key.startsWith("multi") ? "multi" : row.key));
    const substitutions = array(honors.substitutions);
    const byTarget = new Map();
    for (const item of substitutions) {
      if (!gaps.has(item.target)) continue;
      if (!byTarget.has(item.target)) byTarget.set(item.target, []);
      byTarget.get(item.target).push(item);
    }
    const relevant = [...byTarget.entries()].map(([target, items]) => {
      const first = items[0];
      const courseNames = target === "english" ? "英文專修學習" : unique(items.map((item) => item.courseName)).join("／");
      const descriptions = unique(items.map((item) => item.eligibilityText));
      return { target, credits: first.credits, description: [courseNames, descriptions.join(" ")].filter(Boolean).join("　"), sources: mergeSources(...items) };
    });
    if (!relevant.length) return result;
    result.push({
      name: honors.programName,
      reason: "榮譽學程課程可能抵修通識領域，需符合榮譽學程資格並依校方審核。",
      sources: sourceOf(honors),
      requirements: relevant,
      courses: array(honors.courses),
      status: "unknown",
    });
    return result;
  }

  function evaluate(rules, profile, candidates, term) {
    const context = graduationContext(rules, profile);
    const { profile: safeProfile, program, general } = context;
    const normalizedTerm = normalize(term).replace("/", "-");
    const creditState = collectCredits(context, candidates, rules, normalizedTerm);
    const numericRows = numericResults(program, general, creditState);
    const programs = studyPrograms(rules, safeProfile, numericRows);
    const manual = manualRules(context, programs);
    const specializationDetails = majorProgress(context, safeProfile.transcriptSpecialization, creditState.usable);
    const result = {
      program,
      general,
      numeric: numericRows,
      generalDomains: generalDomainRows(general, creditState),
      specialization: [...array(specializationDetails?.domains), ...(specializationDetails?.gate ? [specializationDetails.gate] : [])],
      specializationDetails,
      manual,
      recommendations: recommendations(rules, context, creditState, normalizedTerm, numericRows, specializationDetails),
      studyPrograms: programs,
      actual: creditState.actual,
      completedLowerBounds: creditState.actualLower,
      projected: creditState.projected,
      actualDomains: creditState.actualDomains,
      projectedDomains: creditState.projectedDomains,
      limits: creditState.limits,
      warnings: [
        ...(CORE_DOMAINS.some((key) => creditState.limits.blocked.has(key)) ? ["暫選核心課程超過學期上限，超限領域的學分暫停試算。"] : []),
        ...(MULTI_DOMAINS.some((key) => creditState.limits.blocked.has(key)) ? [`暫選多元課程超過每學期 ${creditState.limits.multiMax} 學分，多元學分暫停試算。`] : []),
      ],
      usableCandidates: creditState.usable.filter((item) => !creditState.limits.blocked.has(item.category)).map((item) => item.course),
    };
    return result;
  }

  function transcriptIndex(rules, context) {
    const byName = new Map();
    const byCode = new Map();
    const catalog = array(rules?.courses);
    const courses = array(context.program?.requiredCourses).map((record) => ({
      ...record, providerType: "department", departmentId: context.profile.departmentId,
      programName: context.program.programName, entryYear: context.profile.entryYear,
    }));
    for (const record of [...catalog, ...courses]) {
      const name = normalize(record.name);
      const code = normalize(record.code).toUpperCase();
      if (name) {
        if (!byName.has(name)) byName.set(name, []);
        byName.get(name).push(record);
      }
      if (code) {
        if (!byCode.has(code)) byCode.set(code, []);
        byCode.get(code).push(record);
      }
    }
    return { byName, byCode };
  }

  function transcriptStatus(row) {
    const status = normalize(row.status).toLowerCase();
    if (EXCLUDED_STATUS.has(status) || row.recognized === false || row.passed === false) return "excluded";
    if (row.passed === true || ACCEPTED_STATUS.has(status) ||
        (row.recognized === true && (row.equivalentTo || row.officialCategory || transcriptKind(row)))) return "passed";
    return "unknown";
  }

  function transcriptKind(row) {
    const kind = text(row.kind).toLowerCase();
    const status = normalize(row.status).toLowerCase();
    return TRANSFER_KIND.has(kind) || /抵免|抵修|免修|transfer|equivalen|waiver/.test(status);
  }

  function transcriptTerm(row) {
    const direct = normalize(row.term || row.courseTerm).replace("/", "-");
    if (/^\d{2,3}-[123]$/.test(direct)) return direct;
    if (direct) return "";
    const year = row.academicYear ?? row.ACADMICYEAR;
    const semester = row.semester ?? row.ACADMICTERM;
    const term = [year, semester].join("-");
    return /^\d{2,3}-[123]$/.test(term) ? term : "";
  }

  function transcriptIdentity(row) {
    return {
      code: normalize(row.code || row.callId || row.courseCode).toUpperCase(),
      name: text(row.name),
      departmentId: row.departmentId ?? null,
      departmentName: text(row.departmentName || row.providerName),
      term: transcriptTerm(row),
    };
  }

  function transcriptScope(record, context) {
    if (!ownsDepartment(record, context)) return false;
    return Boolean(record.programName) || context.oneProgram;
  }

  function rowMatchesProvider(row, record, context) {
    if (isGeneral(record)) {
      if (row.departmentName) return GE_NAMES.has(normalize(row.departmentName));
      return !context.departmentIds.has(String(row.departmentId));
    }
    if (row.departmentId !== null && record.departmentId != null) return String(row.departmentId) === String(record.departmentId);
    if (!row.departmentName) return true;
    const department = record.providerName || (transcriptScope(record, context) ? context.department?.name : "");
    return Boolean(department) && departmentName(row.departmentName) === departmentName(department);
  }

  function transcriptRecord(row, credits, index, context) {
    const name = normalize(row.name);
    if (!name && !row.code) return { code: "missing_identity", message: "補上課名或科目代號，才能查找對應課程。" };
    const coded = row.code ? index.byCode.get(row.code) || [] : [];
    const candidates = coded.length
      ? coded.filter((record) => !name || normalize(record.name) === name)
      : (index.byName.get(name) || []).filter((record) => !row.code || !normalize(record.code));
    const compatible = candidates.filter((record) => rowMatchesProvider(row, record, context));
    const records = compatible.filter((record) => isGeneral(record)
      ? context.general && recordMatchesTerm(record, row.term) && specialtyAllowed(record, context)
      : transcriptScope(record, context));
    const possibleExternal = !row.departmentName && row.departmentId === null && !coded.length &&
      compatible.some((record) => !isGeneral(record) && record.departmentId != null &&
        String(record.departmentId) !== String(context.profile.departmentId) &&
        (numeric(record.credits) === null || numeric(record.credits) === credits));
    if (!records.length) {
      if (!row.term && compatible.some(isGeneral)) return { code: "missing_term", message: "請補正通識課程的修課學期，以對照當期公布的領域。" };
      return {
        code: "course_not_found",
        message: "規則資料缺少對應課程。請核對科目代號、開課單位、修課學期或校方採認類別。",
      };
    }
    const matchedCredits = records.filter((record) => numeric(record.credits) === null || numeric(record.credits) === credits);
    if (!matchedCredits.length) return { code: "credit_mismatch", message: "成績單學分與規則表不一致，請查核該次修課的認列學分。" };
    const choices = matchedCredits.map((record) => ({
      category: isGeneral(record)
        ? REQUIRED_COMPUTING.has(normalize(record.name)) ? "computing_required" : record.category
        : departmentBucket(record),
      record,
    }));
    if (possibleExternal || new Set(choices.map(({ category }) => category)).size !== 1) {
      return { code: "ambiguous_course", message: "同名課程有不同開課單位或類別，請補科目代號、開課單位或正式採認類別。" };
    }
    if (!choices[0].category) return { code: "unconfirmed_category", message: "來源未能確認此課的必選修、組別或學程認列，請核對校方資料。" };
    return {
      ...choices[0],
      records: choices.map((choice) => choice.record),
      sources: mergeSources(...choices.map((choice) => choice.record), isGeneral(choices[0].record) ? context.general : context.program),
    };
  }

  function transcriptAffects(row, context) {
    if (GE_NAMES.has(normalize(row.departmentName)) || TRANSCRIPT_GE_KEYS.includes(row.category)) return GE_CREDIT_KEYS;
    const provider = departmentName(row.departmentName);
    const ownDepartment = String(row.departmentId) === String(context.profile.departmentId) && row.departmentId != null ||
      provider && provider === departmentName(context.department?.name);
    if (ownDepartment) return ["total", "required", "elective", "department_elective"];
    return provider || row.departmentId != null ? ["total", "elective", "department_elective", "general", ...TRANSCRIPT_GE_KEYS] : BASELINE_KEYS;
  }

  function transcriptBuckets(category, ownElective = false) {
    if (category === "total") return ["total"];
    if (category === "department_elective" || (category === "elective" && ownElective)) return ["total", "elective", "department_elective"];
    if (category === "elective" || category === "required") return ["total", category];
    if (category === "general" || category === "computing_required") return ["total", "general"];
    return ["total", "general", category];
  }

  function transcriptOutcome(row, context, index) {
    const original = transcriptIdentity(row);
    const special = transcriptKind(row) || Boolean(row.equivalentTo);
    const credits = numeric(row.recognizedCredits ?? row.credits);
    const result = { course: original, credits };
    const issues = (code, message, affects = transcriptAffects({ ...original, category: row.category }, context)) => ({
      ...result, issue: { code, message, affects },
    });
    if (!original.name && !original.code) return issues("missing_identity", "補上課名或科目代號，才能辨別採認紀錄。");
    if (special && row.recognized !== true) return issues("recognition_needed", "抵免、替代或免修項目須有校方採認結果才能核算。");
    if (special && /^(?:exemption|waiver|免修)$/.test(text(row.kind).toLowerCase()) && numeric(row.recognizedCredits) === null) {
      return issues("missing_recognized_credits", "免修可能沒有學分，請補上校方確認的採認學分。");
    }
    if (credits === null) return issues("missing_credits", "請補上成績單的學分或校方確認的採認學分。");
    const targetSource = typeof row.equivalentTo === "string" ? { code: row.equivalentTo } : row.equivalentTo;
    const target = transcriptIdentity(targetSource || row);
    const rule = normalize(row.officialCategory);
    if (rule && BASELINE_KEYS.includes(rule) && row.recognized === true) {
      return { ...result, category: rule, target, ownElective: rule === "department_elective", sources: sourceOf(row) };
    }
    if (special && !row.equivalentTo) return issues("classification_needed", "請補上校方採認的課程或畢業學分類別。");
    const match = transcriptRecord(target, credits, index, context);
    if (!match.category) {
      const affects = credits === 0 ? [] : transcriptAffects({ ...target, category: row.category }, context);
      return issues(match.code, match.message, affects);
    }
    return {
      ...result, target, category: match.category, record: match.record, records: match.records, sources: match.sources,
      ownElective: match.category === "elective" && match.records.every(countsAsOwnElective),
    };
  }

  function attemptKey(outcome) {
    const course = outcome.target || outcome.course;
    const code = course.code || normalize(outcome.record?.code).toUpperCase();
    if (code) return "code:" + code;
    const provider = outcome.record?.departmentId ?? course.departmentId ?? departmentName(course.departmentName);
    return ["title", normalize(course.name), provider].join(":");
  }

  function completedCourse(outcome) {
    const { course, target, category, record } = outcome;
    return {
      ...course, code: target?.code || course.code, name: target?.name || course.name,
      departmentId: record?.departmentId ?? target?.departmentId ?? course.departmentId,
      departmentName: record?.providerName || target?.departmentName || course.departmentName,
      category,
      source: outcome.sources?.[0] || "",
    };
  }

  function analyzeTranscript(rules, profile, transcript) {
    const context = graduationContext(rules, profile);
    const { profile: safeProfile, program, general } = context;
    const scopePrograms = array(rules?.programs).filter((item) =>
      String(item.departmentId) === String(safeProfile.departmentId) &&
      String(item.entryYear) === String(safeProfile.entryYear),
    );
    context.oneProgram = scopePrograms.length === 1;
    context.departmentIds = new Set(array(rules?.departments).map(({ id }) => String(id)));
    const data = Array.isArray(transcript) ? { rows: transcript } : transcript || {};
    const rows = array(data.rows);
    const transcriptComplete = data.complete === true && Array.isArray(data.rows);
    const breakdown = Object.fromEntries(BASELINE_KEYS.map((key) => [key, { credits: 0, complete: transcriptComplete, source: "transcript" }]));
    const unresolved = [];
    const excluded = [];
    const completedCourses = [];
    const contributions = [];
    const attempts = new Map();
    const index = transcriptIndex(rules, context);
    const flag = (issue, rowIndex, course) => {
      for (const key of issue.affects) breakdown[key].complete = false;
      unresolved.push({ ...issue, rowIndex, name: course?.name || "", courseCode: course?.code || "", term: course?.term || "" });
    };
    if (!program || program.coverage === "missing") {
      flag({ code: "missing_program_rules", message: "請確認系所、入學年及修業組別，或向系辦取得適用的必選修科目表。", affects: ["required", "elective", "department_elective"] }, null);
    }
    if (!general) flag({ code: "missing_general_rules", message: "目前缺少該入學年度的通識規則。", affects: GE_CREDIT_KEYS.slice(1) }, null);
    rows.forEach((input, rowIndex) => {
      const row = input && typeof input === "object" ? input : {};
      const status = transcriptStatus(row);
      if (status === "excluded") {
        excluded.push({ rowIndex, code: "not_earned" });
        return;
      }
      if (status === "unknown") {
        const course = transcriptIdentity(row);
        flag({ code: "unknown_status", message: "請確認成績單顯示已通過或已採認。", affects: numeric(row.credits) === 0 ? [] : transcriptAffects({ ...course, category: row.category }, context) }, rowIndex, course);
        return;
      }
      const outcome = transcriptOutcome(row, context, index);
      if (outcome.issue) {
        flag(outcome.issue, rowIndex, outcome.course);
        if (outcome.issue.code !== "recognition_needed" && (outcome.course.code || outcome.course.name)) completedCourses.push(completedCourse(outcome));
        return;
      }
      const key = attemptKey(outcome);
      if (!attempts.has(key)) attempts.set(key, []);
      attempts.get(key).push({ ...outcome, rowIndex });
    });
    for (const group of attempts.values()) {
      const first = group[0];
      if (group.some((item) => item.category !== first.category || item.credits !== first.credits || item.ownElective !== first.ownElective)) {
        const affects = unique(group.flatMap((item) => transcriptBuckets(item.category, item.ownElective)));
        flag({ code: "conflicting_repeat", message: "重複修課或抵免紀錄的學分或類別不同，請以校方採認結果確認。", affects }, first.rowIndex, first.course);
        completedCourses.push(completedCourse(first));
        continue;
      }
      const keys = transcriptBuckets(first.category, first.ownElective);
      for (const key of keys) breakdown[key].credits += first.credits;
      if (first.category === "elective" && !first.ownElective && !first.records?.every((record) => !countsAsOwnElective(record)) && first.credits > 0) {
        flag({ code: "unknown_department_elective", message: "已知是選修學分，請核對是否列入系內選修最低學分。", affects: ["department_elective"] }, first.rowIndex, first.course);
      }
      if (first.category === "general" && first.credits > 0) {
        flag({ code: "unknown_general_domain", message: "學分已認列為通識，請確認校方採認的領域。", affects: TRANSCRIPT_GE_KEYS }, first.rowIndex, first.course);
      }
      if (first.category === "total" && first.credits > 0) {
        flag({ code: "unknown_credit_bucket", message: "學分已列入總學分，請確認校方採認的類別。", affects: BASELINE_KEYS.slice(1) }, first.rowIndex, first.course);
      }
      for (const duplicate of group.slice(1)) excluded.push({ rowIndex: duplicate.rowIndex, code: "repeat_counted_once" });
      completedCourses.push(completedCourse(first));
      contributions.push({
        rowIndex: first.rowIndex, course: completedCourse(first), credits: first.credits, keys, sources: first.sources,
        ...majorCourseEvidence(context, first.records, first.ownElective),
      });
    }
    const completed = {};
    const completedLowerBounds = {};
    for (const key of BASELINE_KEYS) {
      const item = breakdown[key];
      item.credits = Number(item.credits.toFixed(6));
      const official = numeric(data.totals?.[key]);
      if (official !== null) {
        item.transcriptCredits = item.credits;
        item.credits = official;
        item.complete = true;
        item.source = "official";
        if (official < item.transcriptCredits) {
          unresolved.push({ code: "official_total_conflict", rowIndex: null, name: "", affects: [key], message: "校方彙總低於逐筆核對學分，已保留校方數字，請確認重修或抵免的採認。" });
        }
      }
      completed[key] = item.complete ? item.credits : null;
      completedLowerBounds[key] = item.complete || item.credits > 0 ? item.credits : null;
    }
    const specialization = context.major ? majorProgress(context, {
      scope: context.major.scope,
      entries: contributions.filter((item) => item.keys.includes("department_elective")),
      complete: breakdown.department_elective.complete && breakdown.department_elective.source !== "official",
    }) : null;
    return {
      completed, completedLowerBounds, breakdown, unresolved, completedCourses, contributions, excluded, program, general, specialization,
      coverage: {
        transcriptComplete, rowCount: rows.length, countedCount: contributions.length,
        unresolvedCount: unresolved.length, program: program?.coverage || (program ? "source_backed" : "missing"),
        general: general ? "source_backed" : "missing",
      },
    };
  }

  return { analyzeTranscript, assessCandidate, evaluate };
});
