import type { ReactNode } from 'react';
import { CalendarDays } from 'lucide-react';
import type { Course, TimeSlot } from '../types.ts';
import { periodEnd, periodStart, type CourseConflict as ScheduleConflict } from '../lib/schedule.ts';
import './PlanningPanel.css';

type PlanningPanelProps = {
  courses: Course[];
  activeId: string | null;
  onSelect: (id: string) => void;
  onRemove: (id: string) => void;
  conflicts: ScheduleConflict[];
  timeFilter: { day: string; period: string } | null;
  onToggleTimeFilter: () => void;
  onSelectTime: (day: number, period: number) => void;
  summary?: ReactNode;
};

const DAYS = [
  { value: 1, label: '一' },
  { value: 2, label: '二' },
  { value: 3, label: '三' },
  { value: 4, label: '四' },
  { value: 5, label: '五' },
  { value: 6, label: '六' },
  { value: 7, label: '日' },
];

function formatSlot({ day, start, end }: TimeSlot) {
  const weekday = DAYS[day - 1]?.label ?? day;
  return `週${weekday} ${start === end ? start : `${start}–${end}`} 節（${periodStart(start)}–${periodEnd(end)}）`;
}

function getDayBlocks(courses: Course[], day: number) {
  const blocks = courses.flatMap((course) => course.slots
    .filter((slot) => slot.day === day)
    .map((slot) => ({ course, slot })));
  blocks.sort((first, second) => first.slot.start - second.slot.start || first.slot.end - second.slot.end);

  const laneEnds: number[] = [];
  const positioned = blocks.map((block) => {
    const availableLane = laneEnds.findIndex((end) => end < block.slot.start);
    const lane = availableLane === -1 ? laneEnds.length : availableLane;
    laneEnds[lane] = block.slot.end;
    return { ...block, lane };
  });
  return { blocks: positioned, laneCount: Math.max(1, laneEnds.length) };
}

export default function PlanningPanel({
  courses, activeId, onSelect, onRemove, conflicts, timeFilter, onToggleTimeFilter, onSelectTime, summary,
}: PlanningPanelProps) {
  const totalCredits = courses.reduce((total, course) => total + course.credits, 0);
  const requiredCredits = courses
    .filter((course) => course.category.includes('必修'))
    .reduce((total, course) => total + course.credits, 0);
  const electiveCredits = courses
    .filter((course) => course.category.includes('選修'))
    .reduce((total, course) => total + course.credits, 0);

  const slots = courses.flatMap((course) => course.slots);
  const firstPeriod = Math.min(1, ...slots.map((slot) => slot.start));
  const lastPeriod = Math.max(8, ...slots.map((slot) => slot.end));
  const periods = Array.from({ length: lastPeriod - firstPeriod + 1 }, (_, index) => firstPeriod + index);
  // 第 4、5 節之間是 12:10–13:00 午休（校方不編節次），課表多插一列
  const rowOf = (period: number) => period - firstPeriod + 2 + (period >= 5 ? 1 : 0);
  const noonRow = rowOf(4) + 1;
  const rowTemplate = { gridTemplateRows: `2rem repeat(${noonRow - 2}, 3.25rem) 1.5rem repeat(${periods.length - (noonRow - 2)}, 3.25rem)` };
  const days = DAYS.slice(0, timeFilter ? DAYS.length : Math.max(5, ...slots.map((slot) => slot.day)))
    .map((day) => ({ ...day, ...getDayBlocks(courses, day.value) }));
  const dayColumns = days.map(({ laneCount }) =>
    timeFilter ? 'minmax(2.75rem, 1fr)' : `minmax(${laneCount * 3.25}rem, ${laneCount}fr)`);

  return (
    <aside className="planning-panel" aria-label="我的選課規劃">
      <section className="planning-section planning-timetable-section" aria-labelledby="planning-timetable-title">
        <div className="planning-section-heading">
          <h2 id="planning-timetable-title" tabIndex={-1}>週課表</h2>
          <span className={conflicts.length ? 'planning-status is-danger' : 'planning-status'} role="status">
            {conflicts.length ? `${conflicts.length} 個衝堂時段` : '目前沒有衝堂'}
          </span>
        </div>
        <button className="planning-filter-toggle" type="button" aria-pressed={timeFilter !== null} onClick={onToggleTimeFilter}>
          <CalendarDays size={16} aria-hidden="true" />按課表篩選
        </button>
        {timeFilter && <p className="planning-filter-hint">點選一格查詢該節次的課程，再點同一格清除。</p>}
        <div className="planning-timetable-scroll" role="region" aria-label="每週節次" tabIndex={0}>
          <div className={`planning-timetable${timeFilter ? ' is-filtering' : ''}`} style={{ gridTemplateColumns: `3.25rem ${dayColumns.join(' ')}` }}>
            <div className="planning-day-column" aria-hidden="true" style={rowTemplate}>
              <div className="planning-day">節</div>
              {periods.map((period) => <div className="planning-period" key={period} style={{ gridRow: rowOf(period) }}><strong>{period}</strong><small>{periodStart(period)}</small><small>{periodEnd(period)}</small></div>)}
              <div className="planning-period planning-noon" style={{ gridRow: noonRow }}><small>午休</small></div>
            </div>
            {days.map(({ value, label: dayLabel, blocks, laneCount }) => (
                <div key={value} className="planning-day-column" style={{ ...rowTemplate, gridTemplateColumns: `repeat(${timeFilter ? 1 : laneCount}, minmax(0, 1fr))` }}>
                  <div className="planning-day">週{dayLabel}</div>
                  <div aria-hidden="true" className="planning-cell planning-noon" style={{ gridRow: noonRow }} />
                  {periods.map((period) => timeFilter ? (
                    <button
                      key={period}
                      type="button"
                      className="planning-cell planning-time-choice"
                      style={{ gridRow: rowOf(period) }}
                      aria-label={`篩選週${dayLabel}第 ${period} 節`}
                      aria-pressed={timeFilter.day === String(value) && timeFilter.period === String(period)}
                      onClick={() => onSelectTime(value, period)}
                    >{period}</button>
                  ) : (
                    <div aria-hidden="true" key={period} className="planning-cell" style={{ gridRow: rowOf(period) }} />
                  ))}
                  {!timeFilter && blocks.map(({ course, slot, lane }) => {
                    const isActive = course.id === activeId;
                    const isConflicted = conflicts.some(({ first, second, overlap }) =>
                      (first.id === course.id || second.id === course.id) && overlap.day === slot.day &&
                      overlap.start <= slot.end && overlap.end >= slot.start);
                    const label = [course.name, formatSlot(slot), course.instructor, course.location, isConflicted ? '衝堂' : ''].filter(Boolean).join('，');
                    return (
                      <button
                        className={`planning-block${isActive ? ' is-active' : ''}${isConflicted ? ' is-conflicted' : ''}`}
                        key={`${course.id}-${slot.start}-${slot.end}`}
                        type="button"
                        style={{ gridColumn: lane + 1, gridRow: `${rowOf(slot.start)} / ${rowOf(slot.end) + 1}` }}
                        title={label}
                        aria-label={label}
                        aria-pressed={isActive}
                        onClick={() => onSelect(course.id)}
                      >
                        <span>{course.name}</span>
                        <small>{isConflicted ? '衝堂' : course.location || course.code}</small>
                      </button>
                    );
                  })}
                </div>
            ))}
          </div>
        </div>
        {!courses.length && <p className="planning-empty">從課程搜尋結果加入課程，即可在週課表查看時段。</p>}
        {courses.some((course) => course.slots.length === 0) && (
          <p className="planning-unscheduled">有課程尚未排定時段，請查看規劃清單。</p>
        )}
      </section>

      <section className="planning-section" aria-labelledby="planning-list-title">
        <div className="planning-section-heading">
          <h2 id="planning-list-title">我的規劃</h2>
          <span className="planning-course-count">{courses.length} 門課程</span>
        </div>
        {courses.length ? (
          <ul className="planning-course-list">
            {courses.map((course) => {
              const isActive = course.id === activeId;
              const isConflicted = conflicts.some(({ first, second }) => first.id === course.id || second.id === course.id);
              return (
                <li className={`planning-course-item ${isActive ? 'is-active' : ''} ${isConflicted ? 'is-conflicted' : ''}`} key={course.id}>
                  <button className="planning-course-summary" type="button" onClick={() => onSelect(course.id)} aria-pressed={isActive}>
                    <span className="planning-course-code">{course.code}</span>
                    <span className="planning-course-content">
                      <strong>{course.name}</strong>
                      <small>{course.slots.length ? course.slots.map(formatSlot).join('、') : '尚未排定時間'}</small>
                      {isConflicted && <small className="planning-conflict-label">衝堂</small>}
                    </span>
                  </button>
                  <button className="planning-remove" type="button" onClick={() => onRemove(course.id)} aria-label={`從規劃移除${course.name}`}>
                    移除
                  </button>
                </li>
              );
            })}
          </ul>
        ) : (
          <p className="planning-empty">清單是空的。加入課程後，這裡會顯示學分和時間。</p>
        )}
        {!!conflicts.length && (
          <div className="planning-conflict-message" aria-live="polite">
            <strong>需要處理衝堂</strong>
            <ul>
              {conflicts.map(({ first, second, overlap }) => (
                <li key={`${first.id}-${second.id}-${overlap.day}-${overlap.start}-${overlap.end}`}>
                  {first.name}與{second.name}在{formatSlot(overlap)}重疊
                </li>
              ))}
            </ul>
          </div>
        )}
      </section>

      <section className="planning-section planning-summary" aria-labelledby="planning-summary-title">
        <div className="planning-section-heading">
          <h2 id="planning-summary-title">{summary ? '選完後的畢業進度' : '學分摘要'}</h2>
        </div>
        {summary ?? <dl className="planning-metrics">
          <div><dt>規劃學分</dt><dd>{totalCredits}</dd></div>
          <div><dt>必修</dt><dd>{requiredCredits}</dd></div>
          <div><dt>選修</dt><dd>{electiveCredits}</dd></div>
        </dl>}
      </section>
    </aside>
  );
}
