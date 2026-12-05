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
  const BASELINE_KEYS = [...Object.keys(PRIMARY_LABELS), ...DOMAIN_KEYS, "english", "whole_person"];
  const AGGREGATE_KEYS = new Set(["graduation_credits", "required_credits", "elective_credits", "general_education_credits"]);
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
  const DOMAIN_LABELS = {
    core_arts_humanities: "核心：藝術與人文思維",
    core_civic_social: "核心：公民與社會探究",
    multi_humanities_arts: "多元：人文藝術",
    multi_social_sciences: "多元：社會科學",
    multi_natural_sciences: "多元：自然科學",
    multi_computing: "多元：運算思維",
    cross_domain: "跨域學習與實踐",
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

  function exactCandidateRecord(rules, course, context, term) {
    const candidates = array(rules && rules.courses);
    const name = normalize(course && course.name);
    const code = normalize(course.code || course.callId || course.courseCode).toUpperCase();
    const matches = candidates.filter((record) => {
      const isGen = isGeneral(record);
      if (isGen ? !recordMatchesTerm(record, term) : !ownsDepartment(record, context)) return false;
      if (!name || normalize(record.name) !== name || restricted(record, context)) return false;
      const recordCode = normalize(record.code).toUpperCase();
      if (code && recordCode) return code === recordCode;
      if (course.departmentName) {
        const provider = isGen ? GE_NAMES.has(normalize(course.departmentName)) :
          departmentName(course.departmentName) === departmentName(record.providerName || context.department?.name);
        if (!provider) return false;
      } else if (course.departmentId == null || !record.departmentId || String(course.departmentId) !== String(record.departmentId)) return false;
      return true;
    });
    const matchesByCode = code ? matches.filter((item) => normalize(item.code).toUpperCase() === code) : [];
    const records = matchesByCode.length ? matchesByCode : matches;
    const distinct = new Set(records.map((record) => JSON.stringify(
      [isGeneral(record), isGeneral(record) ? record.category : "", record.requirement, numeric(record.credits)],
    )));
    return distinct.size === 1 ? records[0] : null;
  }

  function departmentBucket(record) {
    if (/學程|工程組|材料組|卓越畢業生/.test(normalize(record.category))) return "";
    if (record.requirement === "required") return "required";
    if (record.requirement === "elective") return "elective";
    return "";
  }

  function collectCredits(context, candidates, rules, term) {
    const actual = Object.fromEntries(BASELINE_KEYS.map((key) => [key, completedValue(context.profile.completed, key)]));
    const projected = { ...actual };
    const recognized = new Set();
    const usable = [];
    for (const course of array(candidates)) {
      if (!courseMatchesTerm(course, term)) continue;
      const record = exactCandidateRecord(rules, course, context, term);
      if (!record) continue;
      const credits = numeric(course.credits) ?? numeric(record.credits);
      if (credits === null || (numeric(record.credits) !== null && credits !== numeric(record.credits))) continue;
      const category = isGeneral(record)
        ? REQUIRED_COMPUTING.has(normalize(record.name)) ? "computing_required" : record.category
        : departmentBucket(record);
      if (!category || (isGeneral(record) && !context.general)) continue;
      const key = [normalize(record.name), category, record.departmentId || ""].join("|");
      if (recognized.has(key)) continue;
      recognized.add(key);
      usable.push({ course, record, credits, category });
    }
    const limits = semesterLimits(context.general, usable);
    const add = (key, credits) => {
      if (projected[key] != null) projected[key] += credits;
    };
    for (const { record, category, credits } of usable) {
      if (limits.blocked.has(category)) continue;
      add("total", credits);
      if (isGeneral(record)) add("general", credits);
      add(category, credits);
    }
    const selectedDomains = (values) => Object.fromEntries([...DOMAIN_KEYS].map((key) => [key, values[key]]));
    return { actual, projected, actualDomains: selectedDomains(actual), projectedDomains: selectedDomains(projected), usable, limits };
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

  function amountForRule(row, values) {
    const domains = row.key.startsWith("core") ? CORE_DOMAINS : MULTI_DOMAINS;
    switch (row.key) {
      case "core":
      case "multi": {
        const subtotal = domains.reduce((sum, key) => sum + (values[key] || 0), 0);
        return subtotal >= row.target || domains.every((key) => values[key] != null) ? subtotal : null;
      }
      case "core_minimum":
      case "multi_minimum": {
        const count = domains.filter((key) => values[key] > 0).length;
        return count >= row.target || domains.every((key) => values[key] != null) ? count : null;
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
    return requirementRows(program, general).map((row) => {
      const earned = amountForRule(row, creditState.actual);
      const projected = amountForRule(row, creditState.projected);
      const missing = gap(row.target, earned);
      return { ...row, earned, projected, missing, projectedMissing: gap(row.target, projected), status: statusFrom(null, missing, row.key) };
    });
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
    const add = (key, label, priority) => {
      if (!labels.has(key)) labels.set(key, { label, priority });
    };
    if (missing.get("core_arts_credits") > 0) add(CORE_DOMAINS[0], DOMAIN_LABELS[CORE_DOMAINS[0]], 0);
    if (missing.get("core_civic_credits") > 0) add(CORE_DOMAINS[1], DOMAIN_LABELS[CORE_DOMAINS[1]], 0);
    if (missing.get("core_minimum") > 0) CORE_DOMAINS.filter((key) => projected[key] === 0).forEach((key) => add(key, DOMAIN_LABELS[key], 1));
    if (missing.get("multi_minimum") > 0) MULTI_DOMAINS.filter((key) => projected[key] === 0).forEach((key) => add(key, DOMAIN_LABELS[key], 1));
    if (missing.get("core") > 0) CORE_DOMAINS.forEach((key) => add(key, DOMAIN_LABELS[key], 2));
    if (missing.get("multi") > 0) MULTI_DOMAINS.forEach((key) => add(key, DOMAIN_LABELS[key], 2));
    ["whole_person", "english", "required", "elective"].filter((key) => missing.get(key) > 0).forEach((key) =>
      add(key, numericRows.find((item) => item.key === key).label, key === "required" ? 1 : 3),
    );
    return labels;
  }

  function canAddCourse(limits, category, credits) {
    if (CORE_DOMAINS.includes(category) && limits.coreRule) {
      if (limits.perDomain) return limits.core.filter((item) => item.category === category).length < limits.coreMax;
      return limits.core.length < limits.coreMax;
    }
    if (MULTI_DOMAINS.includes(category) && limits.multiMax !== null) return limits.multiCredits + credits <= limits.multiMax;
    return true;
  }

  function recommendations(rules, context, state, term, numericRows) {
    if (!term || !context.profile.entryYear) return [];
    const { general, program } = context;
    const labels = recommendationLabels(numericRows, state.projected);
    const direct = array(general && (general.courseRecommendations || general.courses));
    const selected = new Set(state.usable.map(({ course }) => normalize(course.name)));
    const choices = new Map();
    for (const course of direct.concat(array(rules && rules.courses))) {
      const gen = isGeneral(course);
      if (gen ? !general || !recordMatchesTerm(course, term) : !ownsDepartment(course, context)) continue;
      const category = gen ? course.category : departmentBucket(course);
      const reason = labels.get(category);
      const name = normalize(course.name);
      const credits = numeric(course.credits);
      if (!reason || !name || selected.has(name) || restricted(course, context)) continue;
      if (gen && REQUIRED_COMPUTING.has(name)) continue;
      if (gen && (credits === null || credits <= 0 || !canAddCourse(state.limits, category, credits))) continue;
      if (!gen && (credits === null || credits <= 0)) continue;
      const key = [name, category].join("|");
      if (choices.has(key)) continue;
      const caveat = gen ? "" : "適用入學科目表所列課程，當期開課與學分採認須另依課程查詢確認。";
      choices.set(key, {
        name: course.name,
        label: reason.label,
        priority: reason.priority,
        credits,
        source: firstSource(course, gen ? general : program),
        notes: [course.notes, caveat].filter(Boolean).join(" "),
        code: course.code || "",
        kind: gen ? "offering" : "curriculum",
      });
    }
    return [...choices.values()].sort((a, b) => a.priority - b.priority || Number(a.kind === "curriculum") - Number(b.kind === "curriculum"))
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
    const safeProfile = profile || {};
    const program = selectProgram(rules, safeProfile);
    const general = selectGeneral(rules, safeProfile);
    const department = array(rules && rules.departments).find((item) => String(item.id) === String(safeProfile.departmentId));
    const context = { profile: safeProfile, program, general, department };
    const normalizedTerm = normalize(term).replace("/", "-");
    const creditState = collectCredits(context, candidates, rules, normalizedTerm);
    const numericRows = numericResults(program, general, creditState);
    const programs = studyPrograms(rules, safeProfile, numericRows);
    const manual = manualRules(context, programs);
    const result = {
      program,
      general,
      numeric: numericRows,
      manual,
      recommendations: recommendations(rules, context, creditState, normalizedTerm, numericRows),
      studyPrograms: programs,
      actual: creditState.actual,
      projected: creditState.projected,
      actualDomains: creditState.actualDomains,
      projectedDomains: creditState.projectedDomains,
      warnings: [
        ...(CORE_DOMAINS.some((key) => creditState.limits.blocked.has(key)) ? ["暫選核心課程超過學期上限，超限領域的學分暫停試算。"] : []),
        ...(MULTI_DOMAINS.some((key) => creditState.limits.blocked.has(key)) ? [`暫選多元課程超過每學期 ${creditState.limits.multiMax} 學分，多元學分暫停試算。`] : []),
      ],
      usableCandidates: creditState.usable.filter((item) => !creditState.limits.blocked.has(item.category)).map((item) => item.course),
    };
    return result;
  }

  return { evaluate };
});
