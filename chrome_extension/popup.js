const RING_CIRCUMFERENCE = 2 * Math.PI * 96;

let state = null;
let authSession = null;
let supabaseConfig = { url: '', anonKey: '' };
let isSignUpMode = false;
let tickInterval = null;

const el = (id) => document.getElementById(id);

const GEN_PREFIXES = [
  'Verdant', 'Luminous', 'Sylvan', 'Gilded',
  'Twilight', 'Ethereal', 'Sovereign', 'Solstice',
  'Radiant', 'Whispering', 'Arcane', 'Boreal',
  'Opal', 'Velvet', 'Astral', 'Primordial',
];
const GEN_BASES = [
  { name: 'Cedar', style: 'pine' }, { name: 'Oak', style: 'canopy' },
  { name: 'Sakura', style: 'blossom' }, { name: 'Maple', style: 'canopy' },
  { name: 'Bamboo', style: 'bamboo' }, { name: 'Wisteria', style: 'wisteria' },
  { name: 'Cypress', style: 'cypress' }, { name: 'Palm', style: 'palm' },
  { name: 'Saguaro', style: 'cactus' }, { name: 'Willow', style: 'wisteria' },
  { name: 'Birch', style: 'canopy' }, { name: 'Redwood', style: 'pine' },
  { name: 'Ginkgo', style: 'canopy' }, { name: 'Spruce', style: 'pine' },
  { name: 'Magnolia', style: 'blossom' }, { name: 'Juniper', style: 'cypress' },
];
const GEN_PALETTES = [
  { primary: '#059669', secondary: '#34D399', accent: '#FDE047', trunk: '#5C3A21' },
  { primary: '#0D9488', secondary: '#5EEAD4', accent: '#F0FDFA', trunk: '#1F2937' },
  { primary: '#7C3AED', secondary: '#C084FC', accent: '#FAE8FF', trunk: '#2E1065' },
  { primary: '#DB2777', secondary: '#F472B6', accent: '#FCE7F3', trunk: '#4C1D95' },
  { primary: '#EA580C', secondary: '#FBBF24', accent: '#FEF3C7', trunk: '#451A03' },
  { primary: '#0284C7', secondary: '#38BDF8', accent: '#E0F2FE', trunk: '#1E293B' },
  { primary: '#4F46E5', secondary: '#818CF8', accent: '#FDE047', trunk: '#1E1B4B' },
  { primary: '#16A34A', secondary: '#86EFAC', accent: '#FEF9C3', trunk: '#6B4423' },
  { primary: '#CA8A04', secondary: '#FACC15', accent: '#FFFFFF', trunk: '#422006' },
  { primary: '#E11D48', secondary: '#FB7185', accent: '#FFE4E6', trunk: '#4C0519' },
  { primary: '#0E7490', secondary: '#22D3EE', accent: '#E879F9', trunk: '#155E75' },
  { primary: '#65A30D', secondary: '#A3E635', accent: '#ECFCCB', trunk: '#365314' },
  { primary: '#9333EA', secondary: '#F472B6', accent: '#FFFFFF', trunk: '#312E81' },
  { primary: '#B45309', secondary: '#F59E0B', accent: '#FDE68A', trunk: '#431407' },
  { primary: '#334155', secondary: '#94A3B8', accent: '#38BDF8', trunk: '#0F172A' },
  { primary: '#065F46', secondary: '#10B981', accent: '#6EE7B7', trunk: '#3B2F2F' },
];

function romanNumeral(n) {
  if (n <= 1) return '';
  const map = [[10, 'X'], [9, 'IX'], [5, 'V'], [4, 'IV'], [1, 'I']];
  let rem = n;
  let out = '';
  for (const [v, sym] of map) {
    while (rem >= v) { out += sym; rem -= v; }
  }
  return out;
}

function generateSpeciesAt(index) {
  const offset = Math.max(0, index - SPECIES.length);
  const cycleLen = GEN_PREFIXES.length * GEN_BASES.length;
  const tier = Math.floor(offset / cycleLen) + 2;
  const inCycle = offset % cycleLen;
  const prefix = GEN_PREFIXES[(inCycle * 7 + tier) % GEN_PREFIXES.length];
  const base = GEN_BASES[inCycle % GEN_BASES.length];
  const pal = GEN_PALETTES[(inCycle * 5 + tier * 3) % GEN_PALETTES.length];
  const suffix = tier > 2 ? ` ${romanNumeral(tier)}` : '';
  const cost = 5600 + offset * 120 + Math.floor(offset / 10) * 200;
  return {
    id: `gen_${index}`,
    name: `${prefix} ${base.name}${suffix}`,
    cost,
    style: base.style,
    ...pal,
  };
}

function speciesById(id) {
  if (typeof id === 'string' && id.startsWith('gen_')) {
    const idx = parseInt(id.slice(4), 10);
    if (!Number.isNaN(idx) && idx >= SPECIES.length) return generateSpeciesAt(idx);
  }
  return SPECIES.find((s) => s.id === id) || SPECIES[0];
}

function renderTreeSvg(species, progress, isBreak, isWithered = false, size = 96) {
  if (isBreak) {
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
      <ellipse cx="50" cy="84" rx="28" ry="6" fill="rgba(20,184,166,0.35)"/>
      <path d="M34 52 L66 52 L61 78 Q50 83 39 78 Z" fill="#14B8A6"/>
      <path d="M64 56 A7 8 0 0 1 64 72" fill="none" stroke="#14B8A6" stroke-width="4"/>
      <path d="M43 44 Q40 36 45 29" fill="none" stroke="rgba(255,255,255,0.65)" stroke-width="2.5" stroke-linecap="round"/>
      <path d="M51 42 Q48 34 53 26" fill="none" stroke="rgba(255,255,255,0.65)" stroke-width="2.5" stroke-linecap="round"/>
      <path d="M59 44 Q56 36 61 29" fill="none" stroke="rgba(255,255,255,0.65)" stroke-width="2.5" stroke-linecap="round"/>
    </svg>`;
  }

  if (isWithered) {
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
      <ellipse cx="50" cy="84" rx="28" ry="6" fill="rgba(120,113,108,0.45)"/>
      <path d="M50 84 Q47 62 52 44" stroke="#78716C" stroke-width="6" stroke-linecap="round" fill="none"/>
      <line x1="49" y1="60" x2="32" y2="46" stroke="#78716C" stroke-width="3.5" stroke-linecap="round"/>
      <line x1="51" y1="56" x2="68" y2="44" stroke="#78716C" stroke-width="3.5" stroke-linecap="round"/>
    </svg>`;
  }

  const p = Math.max(0, Math.min(1, progress));
  if (p < 0.18) {
    const t = p / 0.18;
    const stemY = 82 - (12 + 12 * t);
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
      <ellipse cx="50" cy="84" rx="26" ry="6" fill="${species.primary}" opacity="0.35"/>
      <ellipse cx="50" cy="82" rx="6" ry="3.5" fill="${species.trunk}"/>
      <path d="M50 82 Q48 ${(82 + stemY) / 2} 50 ${stemY}" stroke="${species.primary}" stroke-width="3.5" stroke-linecap="round" fill="none"/>
      <ellipse cx="${44 - t * 3}" cy="${stemY - 2}" rx="${5 + 4 * t}" ry="${3 + 2 * t}" transform="rotate(-25 ${44 - t * 3} ${stemY - 2})" fill="${species.secondary}"/>
      <ellipse cx="${56 + t * 3}" cy="${stemY - 2}" rx="${5 + 4 * t}" ry="${3 + 2 * t}" transform="rotate(25 ${56 + t * 3} ${stemY - 2})" fill="${species.secondary}"/>
    </svg>`;
  }

  const g = (p - 0.18) / 0.82;
  const st = species.style || species.id;
  if (st === 'pine') {
    const scale = 0.55 + 0.45 * g;
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
      <ellipse cx="50" cy="84" rx="28" ry="6" fill="${species.primary}" opacity="0.32"/>
      <g transform="translate(50,84) scale(${scale}) translate(-50,-84)">
        <rect x="45.5" y="62" width="9" height="22" rx="3" fill="${species.trunk}"/>
        <polygon points="50,36 26,68 74,68" fill="${species.primary}"/>
        <polygon points="50,24 30,54 70,54" fill="${species.secondary}"/>
        <polygon points="50,14 35,40 65,40" fill="${species.primary}"/>
        <polygon points="50,14 50,40 65,40" fill="${species.accent}" opacity="0.35"/>
      </g>
    </svg>`;
  }

  if (st === 'cypress') {
    const scale = 0.55 + 0.45 * g;
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
      <ellipse cx="50" cy="84" rx="24" ry="6" fill="${species.primary}" opacity="0.32"/>
      <g transform="translate(50,84) scale(${scale}) translate(-50,-84)">
        <rect x="47" y="68" width="6" height="16" rx="2" fill="${species.trunk}"/>
        <ellipse cx="50" cy="46" rx="13" ry="29" fill="${species.primary}"/>
        <ellipse cx="53" cy="44" rx="7" ry="22" fill="${species.secondary}" opacity="0.72"/>
      </g>
    </svg>`;
  }

  if (st === 'palm') {
    const scale = 0.55 + 0.45 * g;
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
      <ellipse cx="50" cy="84" rx="26" ry="6" fill="${species.primary}" opacity="0.32"/>
      <g transform="translate(50,84) scale(${scale}) translate(-50,-84)">
        <path d="M46 84 Q42 58 52 36 L56 37 Q48 58 52 84 Z" fill="${species.trunk}"/>
        <ellipse cx="36" cy="36" rx="18" ry="5" transform="rotate(-18 36 36)" fill="${species.primary}"/>
        <ellipse cx="68" cy="38" rx="17" ry="5" transform="rotate(20 68 38)" fill="${species.primary}"/>
        <ellipse cx="39" cy="28" rx="15" ry="4.5" transform="rotate(-48 39 28)" fill="${species.secondary}"/>
        <ellipse cx="64" cy="29" rx="15" ry="4.5" transform="rotate(48 64 29)" fill="${species.secondary}"/>
        <circle cx="52" cy="40" r="3.5" fill="${species.accent}"/>
      </g>
    </svg>`;
  }

  if (st === 'cactus') {
    const scale = 0.55 + 0.45 * g;
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
      <ellipse cx="50" cy="84" rx="24" ry="6" fill="${species.primary}" opacity="0.32"/>
      <g transform="translate(50,84) scale(${scale}) translate(-50,-84)">
        <rect x="43" y="30" width="14" height="54" rx="7" fill="${species.primary}"/>
        <path d="M43 56 Q31 56 31 44 L31 36" fill="none" stroke="${species.primary}" stroke-width="8" stroke-linecap="round"/>
        <path d="M57 60 Q69 60 69 48 L69 42" fill="none" stroke="${species.primary}" stroke-width="8" stroke-linecap="round"/>
        <rect x="51" y="34" width="3.5" height="44" rx="2" fill="${species.secondary}" opacity="0.6"/>
        <circle cx="50" cy="28" r="5" fill="${species.accent}"/>
      </g>
    </svg>`;
  }

  if (st === 'bamboo') {
    const scale = 0.5 + 0.5 * g;
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
      <ellipse cx="50" cy="84" rx="28" ry="6" fill="${species.primary}" opacity="0.32"/>
      <g transform="translate(50,84) scale(${scale}) translate(-50,-84)">
        <rect x="37" y="42" width="6" height="42" rx="2" fill="${species.primary}"/>
        <rect x="47" y="24" width="6.5" height="60" rx="2" fill="${species.secondary}"/>
        <rect x="57" y="46" width="6" height="38" rx="2" fill="${species.primary}"/>
        <ellipse cx="40" cy="24" rx="9" ry="3.5" transform="rotate(-25 40 24)" fill="${species.accent}"/>
        <ellipse cx="60" cy="26" rx="9" ry="3.5" transform="rotate(25 60 26)" fill="${species.accent}"/>
        <ellipse cx="32" cy="44" rx="7" ry="3" transform="rotate(-20 32 44)" fill="${species.accent}"/>
      </g>
    </svg>`;
  }

  if (st === 'wisteria') {
    const scale = 0.55 + 0.45 * g;
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
      <ellipse cx="50" cy="84" rx="28" ry="6" fill="${species.primary}" opacity="0.32"/>
      <g transform="translate(50,84) scale(${scale}) translate(-50,-84)">
        <path d="M44 84 Q47 56 50 40 Q53 56 56 84 Z" fill="${species.trunk}"/>
        <ellipse cx="50" cy="34" rx="28" ry="13" fill="${species.primary}"/>
        <ellipse cx="50" cy="29" rx="21" ry="8" fill="${species.secondary}" opacity="0.75"/>
        <circle cx="30" cy="48" r="3.5" fill="${species.secondary}"/><circle cx="30" cy="56" r="2.8" fill="${species.accent}"/>
        <circle cx="40" cy="50" r="3.5" fill="${species.accent}"/><circle cx="40" cy="60" r="2.6" fill="${species.secondary}"/>
        <circle cx="60" cy="50" r="3.5" fill="${species.secondary}"/><circle cx="60" cy="59" r="2.6" fill="${species.accent}"/>
        <circle cx="70" cy="48" r="3.5" fill="${species.accent}"/><circle cx="70" cy="55" r="2.6" fill="${species.secondary}"/>
      </g>
    </svg>`;
  }

  const scale = 0.55 + 0.45 * g;
  return `<svg width="${size}" height="${size}" viewBox="0 0 100 100">
    <ellipse cx="50" cy="84" rx="28" ry="6" fill="${species.primary}" opacity="0.32"/>
    <g transform="translate(50,84) scale(${scale}) translate(-50,-84)">
      <path d="M44 84 L46.5 48 L53.5 48 L56 84 Z" fill="${species.trunk}"/>
      <circle cx="35" cy="47" r="15" fill="${species.primary}"/>
      <circle cx="65" cy="47" r="15" fill="${species.primary}"/>
      <circle cx="50" cy="36" r="19" fill="${species.primary}"/>
      <circle cx="43" cy="34" r="12" fill="${species.secondary}"/>
      <circle cx="59" cy="39" r="9" fill="${species.secondary}"/>
      <circle cx="42" cy="30" r="2.5" fill="${species.accent}" opacity="0.85"/>
      <circle cx="58" cy="33" r="2.5" fill="${species.accent}" opacity="0.85"/>
      <circle cx="50" cy="24" r="2.5" fill="${species.accent}" opacity="0.85"/>
    </g>
  </svg>`;
}

function formatMMSS(sec) {
  const s = Math.max(0, Math.round(sec));
  const m = String(Math.floor(s / 60)).padStart(2, '0');
  const r = String(s % 60).padStart(2, '0');
  return `${m}:${r}`;
}

function currentSecondsLeft() {
  if (!state) return 25 * 60;
  if (state.isRunning && state.targetEndTime) {
    return Math.max(0, Math.round((state.targetEndTime - Date.now()) / 1000));
  }
  return state.secondsLeft ?? state.totalSeconds;
}

function render() {
  if (!state) return;
  const isBreak = state.mode !== 'focus';
  const species = speciesById(state.selectedSpeciesId);
  const left = currentSecondsLeft();
  const elapsedFraction = state.totalSeconds > 0
    ? Math.min(1, Math.max(0, 1 - left / state.totalSeconds))
    : 0;

  el('coinsCount').textContent = state.focusCoins || 0;
  el('timeDisplay').textContent = formatMMSS(left);

  // Active task bar
  const tasks = state.tasks || [];
  const activeTask = state.activeTaskId
    ? tasks.find((t) => t.id === state.activeTaskId && !t.isCompleted)
    : null;
  const dot = el('activeTaskDot');
  const text = el('activeTaskText');
  if (activeTask) {
    dot.classList.add('selected');
    text.classList.add('selected');
    text.textContent = activeTask.title;
  } else {
    dot.classList.remove('selected');
    text.classList.remove('selected');
    text.textContent = tasks.some((t) => !t.isCompleted)
      ? 'Select a focus task'
      : 'No task selected • Add task';
  }

  // Mode buttons
  document.querySelectorAll('.mode-btn').forEach((btn) => {
    btn.classList.remove('active', 'break-active');
    if (btn.dataset.mode === state.mode) {
      btn.classList.add(isBreak ? 'break-active' : 'active');
    }
    btn.disabled = state.isRunning;
  });

  // Ring & tree
  const ring = el('ringProgress');
  ring.style.strokeDasharray = `${RING_CIRCUMFERENCE}`;
  ring.style.strokeDashoffset = `${RING_CIRCUMFERENCE * elapsedFraction}`;
  ring.style.stroke = isBreak ? '#14B8A6' : species.primary;

  const visualProgress = state.isRunning || left < state.totalSeconds ? elapsedFraction : 0.92;
  el('treeContainer').innerHTML = renderTreeSvg(species, visualProgress, isBreak, false, 96);
  el('speciesLabel').textContent = isBreak ? 'Take a breath' : `${species.name} ▾`;
  el('speciesLabel').disabled = isBreak || state.isRunning;

  // Cycle dots
  const totalDots = state.sessionsBeforeLongBreak || 4;
  const filledDots = (state.completedInCycle || 0) % totalDots;
  el('cycleDots').innerHTML = Array.from({ length: totalDots }, (_, i) =>
    `<span class="dot ${i < filledDots ? 'filled' : ''}"></span>`
  ).join('');

  // Presets
  el('presetsRow').classList.toggle('hidden', isBreak || state.isRunning);
  document.querySelectorAll('.preset-chip').forEach((chip) => {
    chip.classList.toggle('active', Number(chip.dataset.mins) * 60 === state.totalSeconds);
  });

  // Primary & Secondary buttons
  const primary = el('primaryBtn');
  const secondary = el('secondaryBtn');
  primary.classList.remove('pause', 'break');
  if (state.isRunning) {
    primary.textContent = 'Pause';
    primary.classList.add('pause');
  } else {
    primary.textContent = left < state.totalSeconds
      ? 'Resume'
      : (isBreak ? 'Start Break' : 'Plant & Focus');
    if (isBreak) primary.classList.add('break');
  }

  const showSecondary = state.isRunning || left < state.totalSeconds;
  secondary.classList.toggle('hidden', !showSecondary);
  secondary.classList.toggle('skip', isBreak);
  secondary.textContent = isBreak ? 'Skip' : 'Give Up';

  // Today stats
  const now = new Date();
  const todayHealthy = (state.sessions || []).filter((s) => {
    if (!s.isCompleted) return false;
    const d = new Date(s.completedAt);
    return d.getFullYear() === now.getFullYear() &&
      d.getMonth() === now.getMonth() &&
      d.getDate() === now.getDate();
  });
  const todayMins = todayHealthy.reduce((acc, s) => acc + (s.durationMinutes || 0), 0);
  el('todayTrees').textContent = todayHealthy.length;
  el('todayMins').textContent = `${todayMins}m`;
  el('syncBadge').textContent = authSession?.user ? 'Synced' : 'Local';
}

function renderSpeciesGrid() {
  const unlocked = state.unlockedSpeciesIds || ['pine', 'oak'];
  const unlockedSet = new Set(unlocked);
  const owned = SPECIES.filter((s) => unlockedSet.has(s.id));
  const ownedGenIndices = unlocked
    .filter((id) => id.startsWith('gen_'))
    .map((id) => parseInt(id.slice(4), 10))
    .filter((idx) => !Number.isNaN(idx) && idx >= SPECIES.length)
    .sort((a, b) => a - b);
  for (const idx of ownedGenIndices) owned.push(generateSpeciesAt(idx));

  const nextLocked = [];
  for (const s of SPECIES) {
    if (!unlockedSet.has(s.id)) {
      nextLocked.push(s);
      if (nextLocked.length >= MAX_NEXT_LOCKED_SHOWN) break;
    }
  }
  let genCursor = SPECIES.length;
  while (nextLocked.length < MAX_NEXT_LOCKED_SHOWN) {
    const candidate = generateSpeciesAt(genCursor++);
    if (!unlockedSet.has(candidate.id)) nextLocked.push(candidate);
  }
  const visible = [...owned, ...nextLocked];

  el('speciesSummary').textContent = `Collected ${unlockedSet.size} trees · Next ${MAX_NEXT_LOCKED_SHOWN} shown`;

  const footer = el('speciesFooter');
  footer.textContent = '∞ Endless forest · New rare trees reveal as you unlock';
  footer.classList.remove('hidden');

  el('speciesGrid').innerHTML = visible.map((s) => {
    const isOwned = unlocked.includes(s.id);
    const isSelected = state.selectedSpeciesId === s.id;
    return `<div class="species-card ${isSelected ? 'selected' : ''} ${!isOwned ? 'locked' : ''}" data-species="${s.id}">
      ${renderTreeSvg(s, 1, false, false, 54)}
      <div class="name">${s.name}</div>
      <div class="meta ${!isOwned ? 'cost' : ''}">${isSelected ? 'Selected' : (isOwned ? 'Owned' : `🪙 ${s.cost}`)}</div>
    </div>`;
  }).join('');

  el('speciesGrid').querySelectorAll('.species-card').forEach((card) => {
    card.addEventListener('click', async () => {
      const s = speciesById(card.dataset.species);
      if (unlocked.includes(s.id)) {
        state.selectedSpeciesId = s.id;
        await saveTimerState();
        closePanels();
        render();
      } else if ((state.focusCoins || 0) >= s.cost) {
        state.focusCoins -= s.cost;
        state.unlockedSpeciesIds = [...unlocked, s.id];
        state.selectedSpeciesId = s.id;
        await saveTimerState();
        if (authSession?.user) await syncAllWithSupabase();
        closePanels();
        render();
      } else {
        alert(`Need ${s.cost - (state.focusCoins || 0)} more coins to unlock ${s.name}.`);
      }
    });
  });
}

function renderSyncView() {
  el('autoStartFocusToggle').checked = state.autoStartFocus !== false;
  el('supabaseUrlInput').value = supabaseConfig.url || '';
  el('supabaseKeyInput').value = supabaseConfig.anonKey || '';
  el('configFields').classList.toggle('hidden', Boolean(supabaseConfig.url && supabaseConfig.anonKey));
  el('redirectUrlText').textContent = chrome.identity.getRedirectURL();

  const signedIn = Boolean(authSession?.user);
  el('authLoggedOut').classList.toggle('hidden', signedIn);
  el('authLoggedIn').classList.toggle('hidden', !signedIn);
  if (signedIn) {
    el('userEmailText').textContent = authSession.user.email || authSession.user.id;
    el('lastSyncedText').textContent = state.lastSyncedAt
      ? `Last synced: ${new Date(state.lastSyncedAt).toLocaleTimeString()}`
      : 'Not synced yet';
  }
}

function setStatus(msg, isError = false) {
  const s = el('syncStatus');
  s.textContent = msg || '';
  s.classList.toggle('error', isError);
}

function setTaskStatus(msg, isError = false) {
  const s = el('taskStatus');
  if (!s) return;
  s.textContent = msg || '';
  s.classList.toggle('error', isError);
}

function taskToRow(task, userId, nowIso, isDeleted = false) {
  return {
    user_id: userId,
    id: task.id,
    project_id: task.projectId || '',
    title: task.title,
    duration_minutes: task.durationMinutes || 25,
    priority: task.priority || 'Medium',
    due_date: task.dueDate || null,
    reminder_time: task.reminderTime || null,
    repeat_frequency: task.repeatFrequency || 'Never',
    repeat_days: task.repeatDays || null,
    enable_notification: task.enableNotification !== false,
    is_completed: Boolean(task.isCompleted),
    completed_at: task.completedAt || null,
    time_spent_seconds: task.timeSpentSeconds || 0,
    estimated_pomodoros: task.estimatedPomodoros || 1,
    completed_pomodoros: task.completedPomodoros || 0,
    interrupted_pomodoros: task.interruptedPomodoros || 0,
    is_deleted: isDeleted,
    updated_at: nowIso,
  };
}

function rowToTask(r) {
  return {
    id: r.id,
    projectId: r.project_id || '',
    title: r.title || 'Untitled Task',
    durationMinutes: r.duration_minutes || 25,
    priority: r.priority || 'Medium',
    dueDate: r.due_date || null,
    reminderTime: r.reminder_time || null,
    repeatFrequency: r.repeat_frequency || 'Never',
    repeatDays: r.repeat_days || null,
    enableNotification: r.enable_notification !== false,
    isCompleted: Boolean(r.is_completed),
    completedAt: r.completed_at || null,
    timeSpentSeconds: r.time_spent_seconds || 0,
    estimatedPomodoros: r.estimated_pomodoros || 1,
    completedPomodoros: Number(r.completed_pomodoros || 0),
    interruptedPomodoros: r.interrupted_pomodoros || 0,
  };
}

function formatPomoCount(val) {
  const num = Number((Number(val || 0)).toFixed(1));
  return Number.isInteger(num) ? String(num) : String(num);
}

function buildTaskElement(task) {
  const item = document.createElement('div');
  item.className = 'task-item';
  if (task.id === state.activeTaskId && !task.isCompleted) item.classList.add('active');
  if (task.isCompleted) item.classList.add('completed');

  const checkBtn = document.createElement('button');
  checkBtn.className = `task-check${task.isCompleted ? ' checked' : ''}`;
  checkBtn.title = task.isCompleted ? 'Mark incomplete' : 'Mark complete';
  checkBtn.textContent = task.isCompleted ? '✓' : '';
  checkBtn.addEventListener('click', (e) => {
    e.stopPropagation();
    toggleTaskComplete(task.id);
  });

  const bodyBtn = document.createElement('button');
  bodyBtn.className = 'task-body';
  bodyBtn.title = task.isCompleted ? 'Task completed' : 'Select for focus timer';
  const titleEl = document.createElement('div');
  titleEl.className = 'task-title';
  titleEl.textContent = task.title;

  const metaEl = document.createElement('div');
  metaEl.className = 'task-meta';
  const durSpan = document.createElement('span');
  durSpan.textContent = `${task.durationMinutes || 25}m`;
  const pomoSpan = document.createElement('span');
  pomoSpan.textContent = `${formatPomoCount(task.completedPomodoros)}/${task.estimatedPomodoros || 1} 🌲`;
  const prioSpan = document.createElement('span');
  const prio = (task.priority || 'Medium').toLowerCase();
  prioSpan.className = `priority-dot ${prio}`;
  prioSpan.textContent = task.priority || 'Medium';
  metaEl.append(durSpan, pomoSpan, prioSpan);
  bodyBtn.append(titleEl, metaEl);
  bodyBtn.addEventListener('click', () => {
    if (!task.isCompleted) selectTaskForFocus(task.id);
  });

  const delBtn = document.createElement('button');
  delBtn.className = 'task-delete-btn';
  delBtn.title = 'Delete task';
  delBtn.textContent = '✕';
  delBtn.addEventListener('click', (e) => {
    e.stopPropagation();
    deleteTask(task.id);
  });

  item.append(checkBtn, bodyBtn, delBtn);
  return item;
}

function renderTasksView() {
  const list = el('tasksList');
  if (!list) return;
  list.innerHTML = '';

  const tasks = state.tasks || [];
  const active = tasks.filter((t) => !t.isCompleted);
  const completed = tasks.filter((t) => t.isCompleted);

  if (tasks.length === 0) {
    const empty = document.createElement('div');
    empty.className = 'tasks-empty';
    empty.textContent = 'No tasks yet. Add one above to focus and sync with Android!';
    list.appendChild(empty);
    return;
  }

  for (const t of active) {
    list.appendChild(buildTaskElement(t));
  }
  if (completed.length > 0) {
    const divider = document.createElement('div');
    divider.className = 'tasks-divider';
    divider.textContent = `Completed (${completed.length})`;
    list.appendChild(divider);
    for (const t of completed) {
      list.appendChild(buildTaskElement(t));
    }
  }
}

async function pushTaskToSupabase(task) {
  if (!authSession?.user?.id || !supabaseConfig.url || !supabaseConfig.anonKey) return;
  try {
    await supabaseReq('/rest/v1/tasks', {
      method: 'POST',
      headers: { Prefer: 'resolution=merge-duplicates' },
      body: JSON.stringify(taskToRow(task, authSession.user.id, new Date().toISOString(), false)),
    });
  } catch (err) {
    setTaskStatus(`Saved locally (sync pending): ${err.message}`, true);
  }
}

async function addTask(event) {
  event.preventDefault();
  const input = el('taskTitleInput');
  const title = input.value.trim();
  if (!title) {
    setTaskStatus('Enter a task title first.', true);
    input.focus();
    return;
  }

  const durationMinutes = Number(el('taskDurationSelect').value) || 25;
  const priority = el('taskPrioritySelect').value || 'Medium';
  const rawPomos = parseInt(el('taskEstPomosInput').value, 10);
  const estimatedPomodoros = Number.isFinite(rawPomos) ? Math.min(20, Math.max(1, rawPomos)) : 1;

  const newTask = {
    id: `task_${Date.now()}_ext`,
    projectId: '',
    title,
    durationMinutes,
    priority,
    dueDate: new Date().toISOString(),
    reminderTime: null,
    repeatFrequency: 'Never',
    repeatDays: null,
    enableNotification: true,
    isCompleted: false,
    completedAt: null,
    timeSpentSeconds: 0,
    estimatedPomodoros,
    completedPomodoros: 0,
    interruptedPomodoros: 0,
  };

  state.tasks = [newTask, ...(state.tasks || [])];
  if (!state.activeTaskId) {
    state.activeTaskId = newTask.id;
    state.taskTitle = newTask.title;
    if (!state.isRunning && state.mode === 'focus') {
      state.focusMinutes = durationMinutes;
      state.totalSeconds = durationMinutes * 60;
      state.secondsLeft = state.totalSeconds;
    }
  }

  input.value = '';
  el('taskEstPomosInput').value = '1';
  await saveTimerState();
  renderTasksView();
  render();
  setTaskStatus('Task added!');
  await pushTaskToSupabase(newTask);
}

async function toggleTaskComplete(taskId) {
  const nowIso = new Date().toISOString();
  let updatedTask = null;
  state.tasks = (state.tasks || []).map((t) => {
    if (t.id !== taskId) return t;
    const isCompleted = !t.isCompleted;
    updatedTask = {
      ...t,
      isCompleted,
      completedAt: isCompleted ? nowIso : null,
    };
    return updatedTask;
  });

  if (updatedTask?.isCompleted && state.activeTaskId === taskId) {
    state.activeTaskId = null;
    state.taskTitle = 'Deep Focus';
  }
  await saveTimerState();
  renderTasksView();
  render();
  if (updatedTask) await pushTaskToSupabase(updatedTask);
}

async function selectTaskForFocus(taskId) {
  const task = (state.tasks || []).find((t) => t.id === taskId && !t.isCompleted);
  if (!task) return;
  state.activeTaskId = task.id;
  state.taskTitle = task.title;
  if (!state.isRunning && state.mode === 'focus') {
    const mins = task.durationMinutes || 25;
    state.focusMinutes = mins;
    state.totalSeconds = mins * 60;
    state.secondsLeft = state.totalSeconds;
  }
  await saveTimerState();
  closePanels();
  render();
}

async function deleteTask(taskId) {
  state.tasks = (state.tasks || []).filter((t) => t.id !== taskId);
  if (state.activeTaskId === taskId) {
    state.activeTaskId = null;
    state.taskTitle = 'Deep Focus';
  }
  const pendingDeleted = new Set(state.pendingDeletedTaskIds || []);
  pendingDeleted.add(taskId);
  state.pendingDeletedTaskIds = Array.from(pendingDeleted);
  await saveTimerState();
  renderTasksView();
  render();
  setTaskStatus('Task deleted.');

  if (authSession?.user?.id && supabaseConfig.url && supabaseConfig.anonKey) {
    try {
      await supabaseReq(`/rest/v1/tasks?user_id=eq.${authSession.user.id}&id=eq.${encodeURIComponent(taskId)}`, {
        method: 'PATCH',
        body: JSON.stringify({ is_deleted: true, updated_at: new Date().toISOString() }),
      });
      state.pendingDeletedTaskIds = (state.pendingDeletedTaskIds || []).filter((id) => id !== taskId);
      await saveTimerState();
    } catch (err) {
      setTaskStatus(`Deleted locally (sync pending): ${err.message}`, true);
    }
  }
}

function closePanels() {
  el('timerView').classList.remove('hidden');
  el('tasksView').classList.add('hidden');
  el('speciesView').classList.add('hidden');
  el('syncView').classList.add('hidden');
}

async function saveTimerState() {
  await chrome.storage.local.set({ timerState: state });
}

async function loadAll() {
  const res = await chrome.storage.local.get(['timerState', 'authSession', 'supabaseConfig']);
  state = res.timerState;
  authSession = res.authSession || null;
  supabaseConfig = {
    url: res.supabaseConfig?.url || FLOWSTATE_DEFAULT_CONFIG.supabaseUrl || '',
    anonKey: res.supabaseConfig?.anonKey || FLOWSTATE_DEFAULT_CONFIG.supabaseAnonKey || '',
  };

  if (!state) {
    const check = await chrome.runtime.sendMessage({ type: 'CHECK_COMPLETE' });
    state = check.timerState;
  } else if (state.isRunning) {
    const check = await chrome.runtime.sendMessage({ type: 'CHECK_COMPLETE' });
    state = check.timerState;
  }
}

function buildAuthSession(data, fallbackUser = null, fallbackRefresh = null) {
  return {
    access_token: data.access_token,
    refresh_token: data.refresh_token || fallbackRefresh,
    expires_at: data.expires_at || (Math.floor(Date.now() / 1000) + (data.expires_in || 3600)),
    user: data.user || fallbackUser,
  };
}

function isTokenExpiringSoon(session) {
  if (!session?.expires_at) return false;
  return Math.floor(Date.now() / 1000) >= session.expires_at - 60;
}

async function refreshAuthSession() {
  if (!supabaseConfig.url || !supabaseConfig.anonKey || !authSession?.refresh_token) {
    return null;
  }
  const resp = await fetch(`${supabaseConfig.url.replace(/\/$/, '')}/auth/v1/token?grant_type=refresh_token`, {
    method: 'POST',
    headers: {
      apikey: supabaseConfig.anonKey,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ refresh_token: authSession.refresh_token }),
  });
  if (!resp.ok) {
    if (resp.status === 400 || resp.status === 401 || resp.status === 403) {
      authSession = null;
      await chrome.storage.local.remove('authSession');
      renderSyncView();
      render();
    }
    return null;
  }
  const data = await resp.json();
  if (!data?.access_token) return null;
  authSession = buildAuthSession(data, authSession.user, authSession.refresh_token);
  await chrome.storage.local.set({ authSession });
  return authSession;
}

function base64UrlEncode(bytes) {
  let binary = '';
  for (let i = 0; i < bytes.length; i += 1) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function createPkcePair() {
  const verifierBytes = new Uint8Array(64);
  crypto.getRandomValues(verifierBytes);
  const codeVerifier = base64UrlEncode(verifierBytes);
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(codeVerifier));
  const codeChallenge = base64UrlEncode(new Uint8Array(digest));
  return { codeVerifier, codeChallenge };
}

async function supabaseReq(path, options = {}, useAuth = true, retried = false) {
  if (!supabaseConfig.url || !supabaseConfig.anonKey) {
    throw new Error('Configure Supabase URL and Anon Key first.');
  }
  if (useAuth && authSession?.access_token && !retried && isTokenExpiringSoon(authSession)) {
    const refreshed = await refreshAuthSession();
    if (!refreshed) throw new Error('Session expired. Please sign in again.');
  }
  const headers = {
    apikey: supabaseConfig.anonKey,
    'Content-Type': 'application/json',
    ...(useAuth && authSession?.access_token
      ? { Authorization: `Bearer ${authSession.access_token}` }
      : {}),
    ...(options.headers || {}),
  };
  const resp = await fetch(`${supabaseConfig.url.replace(/\/$/, '')}${path}`, {
    ...options,
    headers,
  });
  if (resp.status === 401 && useAuth && !retried) {
    const refreshed = await refreshAuthSession();
    if (refreshed) {
      return supabaseReq(path, options, useAuth, true);
    }
    throw new Error('Session expired. Please sign in again.');
  }
  const text = await resp.text();
  if (!resp.ok) {
    let msg = text;
    try {
      const parsed = JSON.parse(text);
      msg = parsed.msg || parsed.error_description || parsed.message || text;
    } catch (_) {}
    throw new Error(msg);
  }
  return text ? JSON.parse(text) : null;
}

async function syncAllWithSupabase() {
  if (!authSession?.user?.id) return;
  setStatus('Syncing...');
  try {
    const userId = authSession.user.id;
    const nowIso = new Date().toISOString();

    // Flush any pending task deletions before pulling remote tasks
    const pendingDeleted = [...(state.pendingDeletedTaskIds || [])];
    const flushedDeletes = [];
    for (const delId of pendingDeleted) {
      await supabaseReq(`/rest/v1/tasks?user_id=eq.${userId}&id=eq.${encodeURIComponent(delId)}`, {
        method: 'PATCH',
        body: JSON.stringify({ is_deleted: true, updated_at: nowIso }),
      });
      flushedDeletes.push(delId);
    }
    const deletedSet = new Set(pendingDeleted);

    const [profiles, remoteSessions, remoteTasks] = await Promise.all([
      supabaseReq(`/rest/v1/profiles?user_id=eq.${userId}&select=*`),
      supabaseReq(`/rest/v1/focus_sessions?user_id=eq.${userId}&select=*`),
      supabaseReq(`/rest/v1/tasks?user_id=eq.${userId}&is_deleted=eq.false&select=*`),
    ]);

    const taskMap = new Map();
    for (const t of state.tasks || []) {
      if (!deletedSet.has(t.id)) taskMap.set(t.id, t);
    }
    for (const r of remoteTasks || []) {
      if (deletedSet.has(r.id)) continue;
      const rt = rowToTask(r);
      const lt = taskMap.get(rt.id);
      if (!lt) {
        taskMap.set(rt.id, rt);
      } else if (
        rt.timeSpentSeconds > lt.timeSpentSeconds ||
        (rt.isCompleted && !lt.isCompleted)
      ) {
        taskMap.set(rt.id, rt);
      }
    }
    const mergedTasks = Array.from(taskMap.values());

    const remoteProfile = profiles?.[0] || null;
    const sessionMap = new Map();
    for (const s of state.sessions || []) sessionMap.set(s.id, s);
    for (const r of remoteSessions || []) {
      sessionMap.set(r.id, {
        id: r.id,
        taskId: r.task_id,
        taskTitle: r.task_title || 'Deep Focus',
        projectId: r.project_id,
        durationMinutes: r.duration_minutes || 25,
        startedAt: r.started_at,
        completedAt: r.completed_at,
        treeSpeciesId: r.tree_species_id || 'pine',
        isCompleted: r.is_completed !== false,
        coinsEarned: r.coins_earned || 0,
      });
    }
    const mergedSessions = Array.from(sessionMap.values()).sort(
      (a, b) => new Date(a.completedAt) - new Date(b.completedAt)
    );

    const mergedUnlocked = Array.from(
      new Set([...(state.unlockedSpeciesIds || ['pine', 'oak']), ...(remoteProfile?.unlocked_species_ids || [])])
    );
    const mergedCoins = Math.max(state.focusCoins || 0, remoteProfile?.focus_coins || 0);

    state = {
      ...state,
      sessions: mergedSessions,
      tasks: mergedTasks,
      pendingDeletedTaskIds: (state.pendingDeletedTaskIds || []).filter((id) => !flushedDeletes.includes(id)),
      unlockedSpeciesIds: mergedUnlocked,
      focusCoins: mergedCoins,
      focusMinutes: remoteProfile?.default_pomodoro_minutes || state.focusMinutes,
      shortBreakMinutes: remoteProfile?.short_break_minutes || state.shortBreakMinutes,
      longBreakMinutes: remoteProfile?.long_break_minutes || state.longBreakMinutes,
      sessionsBeforeLongBreak: remoteProfile?.sessions_before_long_break || state.sessionsBeforeLongBreak,
      autoStartFocus: typeof remoteProfile?.auto_start_focus === 'boolean'
        ? remoteProfile.auto_start_focus
        : (state.autoStartFocus !== false),
      dailyGoalPomodoros: remoteProfile?.daily_goal_pomodoros || state.dailyGoalPomodoros,
      selectedSpeciesId: remoteProfile?.selected_tree_species_id || state.selectedSpeciesId,
      lastSyncedAt: nowIso,
    };

    if (state.activeTaskId && !state.tasks.some((t) => t.id === state.activeTaskId && !t.isCompleted)) {
      state.activeTaskId = null;
      state.taskTitle = 'Deep Focus';
    }

    await saveTimerState();

    await supabaseReq('/rest/v1/profiles', {
      method: 'POST',
      headers: { Prefer: 'resolution=merge-duplicates' },
      body: JSON.stringify({
        user_id: userId,
        default_pomodoro_minutes: state.focusMinutes,
        short_break_minutes: state.shortBreakMinutes,
        long_break_minutes: state.longBreakMinutes,
        sessions_before_long_break: state.sessionsBeforeLongBreak,
        auto_start_breaks: false,
        auto_start_focus: state.autoStartFocus !== false,
        daily_goal_pomodoros: state.dailyGoalPomodoros,
        selected_tree_species_id: state.selectedSpeciesId,
        unlocked_species_ids: state.unlockedSpeciesIds,
        focus_coins: state.focusCoins,
        updated_at: nowIso,
      }),
    });

    if (mergedSessions.length > 0) {
      await supabaseReq('/rest/v1/focus_sessions', {
        method: 'POST',
        headers: { Prefer: 'resolution=merge-duplicates' },
        body: JSON.stringify(
          mergedSessions.map((s) => ({
            user_id: userId,
            id: s.id,
            task_id: s.taskId || null,
            task_title: s.taskTitle || 'Deep Focus',
            project_id: s.projectId || null,
            duration_minutes: s.durationMinutes,
            started_at: s.startedAt,
            completed_at: s.completedAt,
            tree_species_id: s.treeSpeciesId,
            is_completed: s.isCompleted,
            coins_earned: s.coinsEarned,
            source: 'chrome_extension',
            updated_at: nowIso,
          }))
        ),
      });
    }

    if (mergedTasks.length > 0) {
      await supabaseReq('/rest/v1/tasks', {
        method: 'POST',
        headers: { Prefer: 'resolution=merge-duplicates' },
        body: JSON.stringify(
          mergedTasks.map((t) => taskToRow(t, userId, nowIso, false))
        ),
      });
    }

    setStatus('Synced successfully!');
    render();
    renderTasksView();
    renderSyncView();
  } catch (err) {
    setStatus(`Sync error: ${err.message}`, true);
  }
}

async function handleGoogleSignIn() {
  if (!supabaseConfig.url || !supabaseConfig.anonKey) {
    setStatus('Save your Supabase URL and Anon Key first.', true);
    return;
  }
  setStatus('Opening Google Sign-In...');
  try {
    const redirectUrl = chrome.identity.getRedirectURL();
    const { codeVerifier, codeChallenge } = await createPkcePair();
    const authUrl = `${supabaseConfig.url.replace(/\/$/, '')}/auth/v1/authorize?provider=google&redirect_to=${encodeURIComponent(redirectUrl)}&code_challenge=${encodeURIComponent(codeChallenge)}&code_challenge_method=S256`;
    const responseUrl = await chrome.identity.launchWebAuthFlow({
      url: authUrl,
      interactive: true,
    });
    const parsedUrl = new URL(responseUrl);
    const errorDesc = parsedUrl.searchParams.get('error_description') || parsedUrl.searchParams.get('error');
    if (errorDesc) throw new Error(errorDesc);

    const authCode = parsedUrl.searchParams.get('code');
    if (!authCode) throw new Error('No authorization code returned.');

    const data = await supabaseReq('/auth/v1/token?grant_type=pkce', {
      method: 'POST',
      body: JSON.stringify({
        auth_code: authCode,
        code_verifier: codeVerifier,
      }),
    }, false);
    if (!data?.access_token) throw new Error('Token exchange failed.');

    authSession = buildAuthSession(data);
    await chrome.storage.local.set({ authSession });
    renderSyncView();
    await syncAllWithSupabase();
  } catch (err) {
    setStatus(`Google sign-in failed: ${err.message}`, true);
  }
}

async function handleEmailAuth() {
  const email = el('emailInput').value.trim();
  const password = el('passwordInput').value;
  if (!email || password.length < 6) {
    setStatus('Enter a valid email and password (6+ chars).', true);
    return;
  }
  setStatus(isSignUpMode ? 'Creating account...' : 'Signing in...');
  try {
    const endpoint = isSignUpMode ? '/auth/v1/signup' : '/auth/v1/token?grant_type=password';
    const data = await supabaseReq(endpoint, {
      method: 'POST',
      body: JSON.stringify({ email, password }),
    }, false);

    if (!data?.access_token) {
      setStatus('Account created! Check your email to confirm.');
      return;
    }
    authSession = buildAuthSession(data);
    await chrome.storage.local.set({ authSession });
    renderSyncView();
    await syncAllWithSupabase();
  } catch (err) {
    setStatus(err.message, true);
  }
}

function wireEvents() {
  // Active task bar
  const tasks = state.tasks || [];
  const activeTask = state.activeTaskId
    ? tasks.find((t) => t.id === state.activeTaskId && !t.isCompleted)
    : null;
  const dot = el('activeTaskDot');
  const text = el('activeTaskText');
  if (activeTask) {
    dot.classList.add('selected');
    text.classList.add('selected');
    text.textContent = activeTask.title;
  } else {
    dot.classList.remove('selected');
    text.classList.remove('selected');
    text.textContent = tasks.some((t) => !t.isCompleted)
      ? 'Select a focus task'
      : 'No task selected • Add task';
  }

  // Mode buttons
  document.querySelectorAll('.mode-btn').forEach((btn) => {
    btn.addEventListener('click', async () => {
      if (state.isRunning) return;
      state.mode = btn.dataset.mode;
      const mins = state.mode === 'focus'
        ? state.focusMinutes
        : (state.mode === 'shortBreak' ? state.shortBreakMinutes : state.longBreakMinutes);
      state.totalSeconds = mins * 60;
      state.secondsLeft = state.totalSeconds;
      await saveTimerState();
      render();
    });
  });

  // Preset chips
  document.querySelectorAll('.preset-chip').forEach((chip) => {
    chip.addEventListener('click', async () => {
      if (state.isRunning || state.mode !== 'focus') return;
      const mins = Number(chip.dataset.mins);
      state.focusMinutes = mins;
      state.totalSeconds = mins * 60;
      state.secondsLeft = state.totalSeconds;
      await saveTimerState();
      render();
    });
  });

  // Primary Play/Pause button
  el('primaryBtn').addEventListener('click', async () => {
    const type = state.isRunning ? 'PAUSE_TIMER' : 'START_TIMER';
    const res = await chrome.runtime.sendMessage({ type, secondsLeft: currentSecondsLeft() });
    state = res.timerState;
    render();
  });

  // Secondary Give Up / Skip button
  el('secondaryBtn').addEventListener('click', async () => {
    if (state.mode !== 'focus') {
      const res = await chrome.runtime.sendMessage({ type: 'STOP_OR_WITHER', wither: false });
      state = res.timerState;
      state.mode = 'focus';
      state.totalSeconds = state.focusMinutes * 60;
      state.secondsLeft = state.totalSeconds;
      await saveTimerState();
      render();
      return;
    }
    const elapsed = state.totalSeconds - currentSecondsLeft();
    if (elapsed < 10) {
      const res = await chrome.runtime.sendMessage({ type: 'STOP_OR_WITHER', wither: false });
      state = res.timerState;
      render();
    } else {
      el('giveUpOverlay').classList.remove('hidden');
    }
  });

  el('keepFocusingBtn').addEventListener('click', () => {
    el('giveUpOverlay').classList.add('hidden');
  });

  el('confirmGiveUpBtn').addEventListener('click', async () => {
    el('giveUpOverlay').classList.add('hidden');
    const res = await chrome.runtime.sendMessage({
      type: 'STOP_OR_WITHER',
      wither: true,
      secondsLeft: currentSecondsLeft(),
    });
    state = res.timerState;
    render();
  });

  // Tasks panel
  const openTasks = () => {
    const opening = el('tasksView').classList.contains('hidden');
    el('timerView').classList.toggle('hidden', opening);
    el('speciesView').classList.add('hidden');
    el('syncView').classList.add('hidden');
    el('tasksView').classList.toggle('hidden', !opening);
    if (opening) {
      setTaskStatus('');
      renderTasksView();
      el('taskTitleInput').focus();
    }
  };
  el('toggleTasksBtn').addEventListener('click', openTasks);
  el('activeTaskBar').addEventListener('click', openTasks);
  el('closeTasksBtn').addEventListener('click', closePanels);
  el('addTaskForm').addEventListener('submit', addTask);

  // Species picker
  const openSpecies = () => {
    if (state.mode !== 'focus' || state.isRunning) return;
    el('timerView').classList.add('hidden');
    el('tasksView').classList.add('hidden');
    el('syncView').classList.add('hidden');
    el('speciesView').classList.remove('hidden');
    renderSpeciesGrid();
  };
  el('treeContainer').addEventListener('click', openSpecies);
  el('speciesLabel').addEventListener('click', openSpecies);
  el('closeSpeciesBtn').addEventListener('click', closePanels);

  // Sync panel
  el('toggleSyncBtn').addEventListener('click', () => {
    const opening = el('syncView').classList.contains('hidden');
    el('timerView').classList.toggle('hidden', opening);
    el('tasksView').classList.add('hidden');
    el('speciesView').classList.add('hidden');
    el('syncView').classList.toggle('hidden', !opening);
    if (opening) renderSyncView();
  });
  el('closeSyncBtn').addEventListener('click', closePanels);

  el('toggleConfigBtn').addEventListener('click', () => {
    el('configFields').classList.toggle('hidden');
  });

  el('saveConfigBtn').addEventListener('click', async () => {
    const url = el('supabaseUrlInput').value.trim().replace(/\/$/, '');
    const anonKey = el('supabaseKeyInput').value.trim();
    if (!url || !anonKey) {
      setStatus('Enter both Supabase URL and Anon Key.', true);
      return;
    }
    supabaseConfig = { url, anonKey };
    await chrome.storage.local.set({ supabaseConfig });
    el('configFields').classList.add('hidden');
    setStatus('Supabase config saved!');
  });

  el('toggleAuthModeBtn').addEventListener('click', () => {
    isSignUpMode = !isSignUpMode;
    el('emailSubmitBtn').textContent = isSignUpMode ? 'Sign Up' : 'Sign In';
    el('toggleAuthModeBtn').textContent = isSignUpMode ? 'Sign In' : 'Sign Up';
  });

  el('autoStartFocusToggle').addEventListener('change', async (e) => {
    state.autoStartFocus = e.target.checked;
    await saveTimerState();
    setStatus(state.autoStartFocus
      ? 'Continuous Focus enabled.'
      : 'Continuous Focus paused after session end.');
    if (authSession?.user?.id) {
      await syncAllWithSupabase();
    }
  });

  el('googleSignInBtn').addEventListener('click', handleGoogleSignIn);
  el('emailSubmitBtn').addEventListener('click', handleEmailAuth);
  el('syncNowBtn').addEventListener('click', syncAllWithSupabase);
  el('signOutBtn').addEventListener('click', async () => {
    try {
      if (authSession?.access_token && supabaseConfig.url && supabaseConfig.anonKey) {
        await fetch(`${supabaseConfig.url.replace(/\/$/, '')}/auth/v1/logout`, {
          method: 'POST',
          headers: {
            apikey: supabaseConfig.anonKey,
            Authorization: `Bearer ${authSession.access_token}`,
          },
        });
      }
    } catch (_) {}
    authSession = null;
    await chrome.storage.local.remove('authSession');
    setStatus('Signed out.');
    renderSyncView();
    render();
  });
}

(async function init() {
  await loadAll();
  wireEvents();
  render();

  tickInterval = setInterval(async () => {
    if (state?.isRunning) {
      const left = currentSecondsLeft();
      if (left <= 0) {
        const res = await chrome.runtime.sendMessage({ type: 'CHECK_COMPLETE' });
        state = res.timerState;
      }
      render();
    }
  }, 500);

  if (authSession?.user) {
    syncAllWithSupabase();
  }
})();
