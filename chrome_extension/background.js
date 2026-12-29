importScripts('config.js');

const ALARM_NAME = 'flowstate_timer_complete';
const BADGE_ALARM = 'flowstate_badge_tick';

const DEFAULT_STATE = {
  mode: 'focus', // 'focus' | 'shortBreak' | 'longBreak'
  isRunning: false,
  totalSeconds: 25 * 60,
  secondsLeft: 25 * 60,
  targetEndTime: null,
  startedAt: null,
  completedInCycle: 0,
  sessionsBeforeLongBreak: 4,
  autoStartFocus: true,
  focusMinutes: 25,
  shortBreakMinutes: 5,
  longBreakMinutes: 15,
  dailyGoalPomodoros: 4,
  selectedSpeciesId: 'pine',
  unlockedSpeciesIds: ['pine', 'oak'],
  focusCoins: 0,
  sessions: [],
  tasks: [],
  pendingDeletedTaskIds: [],
  activeTaskId: null,
  taskTitle: 'Deep Focus',
  lastSyncedAt: null,
};

async function getStored() {
  const res = await chrome.storage.local.get(['timerState', 'authSession', 'supabaseConfig']);
  return {
    timerState: { ...DEFAULT_STATE, ...(res.timerState || {}) },
    authSession: res.authSession || null,
    supabaseConfig: {
      url: res.supabaseConfig?.url || FLOWSTATE_DEFAULT_CONFIG.supabaseUrl || '',
      anonKey: res.supabaseConfig?.anonKey || FLOWSTATE_DEFAULT_CONFIG.supabaseAnonKey || '',
    },
  };
}

function formatBadge(seconds) {
  if (seconds <= 0) return '';
  if (seconds >= 60) return `${Math.ceil(seconds / 60)}m`;
  return `${seconds}s`;
}

async function updateBadge(state) {
  if (!state.isRunning || !state.targetEndTime) {
    await chrome.action.setBadgeText({ text: '' });
    return;
  }
  const left = Math.max(0, Math.round((state.targetEndTime - Date.now()) / 1000));
  const color = state.mode === 'focus' ? '#10B981' : '#14B8A6';
  await chrome.action.setBadgeBackgroundColor({ color });
  await chrome.action.setBadgeText({ text: formatBadge(left) });
}

function isTokenExpiringSoon(session) {
  if (!session?.expires_at) return false;
  return Math.floor(Date.now() / 1000) >= session.expires_at - 60;
}

async function refreshAuthSession(cfg, session) {
  if (!cfg.url || !cfg.anonKey || !session?.refresh_token) return null;
  const resp = await fetch(`${cfg.url.replace(/\/$/, '')}/auth/v1/token?grant_type=refresh_token`, {
    method: 'POST',
    headers: {
      apikey: cfg.anonKey,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ refresh_token: session.refresh_token }),
  });
  if (!resp.ok) {
    if (resp.status === 400 || resp.status === 401 || resp.status === 403) {
      await chrome.storage.local.remove('authSession');
    }
    return null;
  }
  const data = await resp.json();
  if (!data?.access_token) return null;
  const updated = {
    access_token: data.access_token,
    refresh_token: data.refresh_token || session.refresh_token,
    expires_at: data.expires_at || (Math.floor(Date.now() / 1000) + (data.expires_in || 3600)),
    user: data.user || session.user,
  };
  await chrome.storage.local.set({ authSession: updated });
  return updated;
}

async function supabaseFetch(cfg, _session, path, options = {}, retried = false) {
  const fresh = (await chrome.storage.local.get(['authSession'])).authSession;
  if (!cfg.url || !cfg.anonKey || !fresh?.access_token) return null;
  let activeSession = fresh;
  if (!retried && isTokenExpiringSoon(activeSession)) {
    const refreshed = await refreshAuthSession(cfg, activeSession);
    if (!refreshed) throw new Error('Session expired. Please sign in again.');
    activeSession = refreshed;
  }

  const headers = {
    apikey: cfg.anonKey,
    Authorization: `Bearer ${activeSession.access_token}`,
    'Content-Type': 'application/json',
    Prefer: 'resolution=merge-duplicates,return=representation',
    ...(options.headers || {}),
  };
  const resp = await fetch(`${cfg.url.replace(/\/$/, '')}${path}`, {
    ...options,
    headers,
  });
  if (resp.status === 401 && !retried) {
    const refreshed = await refreshAuthSession(cfg, activeSession);
    if (refreshed) {
      return supabaseFetch(cfg, refreshed, path, options, true);
    }
    throw new Error('Session expired. Please sign in again.');
  }
  if (!resp.ok) {
    const txt = await resp.text();
    throw new Error(`Supabase ${resp.status}: ${txt}`);
  }
  const text = await resp.text();
  return text ? JSON.parse(text) : null;
}

async function pushSessionToSupabase(sessionRecord, updatedTask = null) {
  const { timerState, authSession, supabaseConfig } = await getStored();
  if (!authSession?.user?.id || !supabaseConfig.url || !supabaseConfig.anonKey) return;

  try {
    const userId = authSession.user.id;
    const nowIso = new Date().toISOString();

    await supabaseFetch(supabaseConfig, authSession, '/rest/v1/focus_sessions', {
      method: 'POST',
      body: JSON.stringify({
        user_id: userId,
        id: sessionRecord.id,
        task_id: sessionRecord.taskId || null,
        task_title: sessionRecord.taskTitle || 'Deep Focus',
        project_id: sessionRecord.projectId || null,
        duration_minutes: sessionRecord.durationMinutes,
        started_at: sessionRecord.startedAt,
        completed_at: sessionRecord.completedAt,
        tree_species_id: sessionRecord.treeSpeciesId,
        is_completed: sessionRecord.isCompleted,
        coins_earned: sessionRecord.coinsEarned,
        source: 'chrome_extension',
        updated_at: nowIso,
      }),
    });

    if (updatedTask) {
      await supabaseFetch(supabaseConfig, authSession, '/rest/v1/tasks', {
        method: 'POST',
        body: JSON.stringify({
          user_id: userId,
          id: updatedTask.id,
          project_id: updatedTask.projectId || '',
          title: updatedTask.title,
          duration_minutes: updatedTask.durationMinutes || 25,
          priority: updatedTask.priority || 'Medium',
          due_date: updatedTask.dueDate || null,
          reminder_time: updatedTask.reminderTime || null,
          repeat_frequency: updatedTask.repeatFrequency || 'Never',
          repeat_days: updatedTask.repeatDays || null,
          enable_notification: updatedTask.enableNotification !== false,
          is_completed: Boolean(updatedTask.isCompleted),
          completed_at: updatedTask.completedAt || null,
          time_spent_seconds: updatedTask.timeSpentSeconds || 0,
          estimated_pomodoros: updatedTask.estimatedPomodoros || 1,
          completed_pomodoros: updatedTask.completedPomodoros || 0,
          interrupted_pomodoros: updatedTask.interruptedPomodoros || 0,
          is_deleted: false,
          updated_at: nowIso,
        }),
      });
    }

    await supabaseFetch(supabaseConfig, authSession, '/rest/v1/profiles', {
      method: 'POST',
      body: JSON.stringify({
        user_id: userId,
        focus_coins: timerState.focusCoins,
        selected_tree_species_id: timerState.selectedSpeciesId,
        unlocked_species_ids: timerState.unlockedSpeciesIds,
        daily_goal_pomodoros: timerState.dailyGoalPomodoros,
        default_pomodoro_minutes: timerState.focusMinutes,
        short_break_minutes: timerState.shortBreakMinutes,
        long_break_minutes: timerState.longBreakMinutes,
        sessions_before_long_break: timerState.sessionsBeforeLongBreak,
        auto_start_breaks: false,
        auto_start_focus: timerState.autoStartFocus !== false,
        updated_at: nowIso,
      }),
    });

    await chrome.storage.local.set({
      timerState: { ...timerState, lastSyncedAt: nowIso },
    });
  } catch (err) {
    console.warn('FlowState background sync failed:', err);
  }
}

async function completeCurrentTimer() {
  const { timerState } = await getStored();
  if (!timerState.isRunning) return;

  const finishedMode = timerState.mode;
  const now = new Date();
  const plannedMinutes = Math.max(1, Math.round(timerState.totalSeconds / 60));

  let nextState = {
    ...timerState,
    isRunning: false,
    targetEndTime: null,
    startedAt: null,
  };

  if (finishedMode === 'focus') {
    const coinsEarned = Math.min(120, Math.max(5, plannedMinutes));
    const activeTask = timerState.activeTaskId
      ? (timerState.tasks || []).find((t) => t.id === timerState.activeTaskId)
      : null;
    const sessionRecord = {
      id: `sess_${Date.now()}_ext`,
      taskId: activeTask ? activeTask.id : null,
      taskTitle: activeTask ? activeTask.title : (timerState.taskTitle || 'Deep Focus'),
      projectId: activeTask ? (activeTask.projectId || null) : null,
      durationMinutes: plannedMinutes,
      startedAt: timerState.startedAt || new Date(Date.now() - timerState.totalSeconds * 1000).toISOString(),
      completedAt: now.toISOString(),
      treeSpeciesId: timerState.selectedSpeciesId || 'pine',
      isCompleted: true,
      coinsEarned,
    };

    let updatedTask = null;
    const updatedTasks = (timerState.tasks || []).map((t) => {
      if (activeTask && t.id === activeTask.id) {
        updatedTask = {
          ...t,
          completedPomodoros: (t.completedPomodoros || 0) + 1,
          timeSpentSeconds: (t.timeSpentSeconds || 0) + plannedMinutes * 60,
        };
        return updatedTask;
      }
      return t;
    });

    const completedInCycle = (timerState.completedInCycle || 0) + 1;
    const focusSeconds = (timerState.focusMinutes || 25) * 60;
    const shouldContinue = timerState.autoStartFocus !== false;
    const nextTargetEnd = shouldContinue ? Date.now() + focusSeconds * 1000 : null;

    // Continuous Focus: plant a tree and keep going (no forced break)
    nextState = {
      ...nextState,
      mode: 'focus',
      isRunning: shouldContinue,
      totalSeconds: focusSeconds,
      secondsLeft: focusSeconds,
      targetEndTime: nextTargetEnd,
      startedAt: shouldContinue ? new Date().toISOString() : null,
      completedInCycle,
      focusCoins: (timerState.focusCoins || 0) + coinsEarned,
      sessions: [...(timerState.sessions || []), sessionRecord],
      tasks: updatedTasks,
    };

    await chrome.storage.local.set({ timerState: nextState });
    await pushSessionToSupabase(sessionRecord, updatedTask);

    if (shouldContinue) {
      await chrome.alarms.create(ALARM_NAME, { when: nextTargetEnd });
      await chrome.alarms.create(BADGE_ALARM, { periodInMinutes: 0.5 });
      await updateBadge(nextState);
    } else {
      await chrome.alarms.clear(ALARM_NAME);
      await chrome.alarms.clear(BADGE_ALARM);
      await updateBadge(nextState);
    }

    chrome.notifications.create({
      type: 'basic',
      iconUrl: 'icons/icon128.png',
      title: `Tree #${completedInCycle} Grown! (+${coinsEarned} coins)`,
      message: shouldContinue
        ? `Session ${completedInCycle} complete! Next ${timerState.focusMinutes || 25}m session started.`
        : `Session ${completedInCycle} complete! Ready for the next session.`,
      priority: 2,
    });
    return;
  } else {
    const focusSeconds = (timerState.focusMinutes || 25) * 60;
    const shouldContinue = timerState.autoStartFocus !== false;
    const nextTargetEnd = shouldContinue ? Date.now() + focusSeconds * 1000 : null;

    nextState = {
      ...nextState,
      mode: 'focus',
      isRunning: shouldContinue,
      totalSeconds: focusSeconds,
      secondsLeft: focusSeconds,
      targetEndTime: nextTargetEnd,
      startedAt: shouldContinue ? new Date().toISOString() : null,
    };
    await chrome.storage.local.set({ timerState: nextState });

    if (shouldContinue) {
      await chrome.alarms.create(ALARM_NAME, { when: nextTargetEnd });
      await chrome.alarms.create(BADGE_ALARM, { periodInMinutes: 0.5 });
      await updateBadge(nextState);
    } else {
      await chrome.alarms.clear(ALARM_NAME);
      await chrome.alarms.clear(BADGE_ALARM);
      await updateBadge(nextState);
    }

    chrome.notifications.create({
      type: 'basic',
      iconUrl: 'icons/icon128.png',
      title: 'Break Complete!',
      message: shouldContinue
        ? 'Next focus session started automatically!'
        : 'Ready to plant your next focus tree?',
      priority: 2,
    });
    return;
  }

  await chrome.alarms.clear(ALARM_NAME);
  await chrome.alarms.clear(BADGE_ALARM);
  await updateBadge(nextState);
}

chrome.runtime.onInstalled.addListener(async () => {
  const { timerState } = await getStored();
  await chrome.storage.local.set({ timerState });
});

chrome.alarms.onAlarm.addListener(async (alarm) => {
  if (alarm.name === ALARM_NAME) {
    await completeCurrentTimer();
  } else if (alarm.name === BADGE_ALARM) {
    const { timerState } = await getStored();
    if (timerState.isRunning && timerState.targetEndTime && Date.now() >= timerState.targetEndTime) {
      await completeCurrentTimer();
    } else {
      await updateBadge(timerState);
    }
  }
});

chrome.runtime.onMessage.addListener((msg, _sender, sendResponse) => {
  (async () => {
    if (msg.type === 'START_TIMER') {
      const { timerState } = await getStored();
      const seconds = Math.max(1, msg.secondsLeft ?? timerState.secondsLeft);
      const targetEndTime = Date.now() + seconds * 1000;
      const updated = {
        ...timerState,
        isRunning: true,
        targetEndTime,
        secondsLeft: seconds,
        startedAt: timerState.startedAt || new Date().toISOString(),
      };
      await chrome.storage.local.set({ timerState: updated });
      await chrome.alarms.create(ALARM_NAME, { when: targetEndTime });
      await chrome.alarms.create(BADGE_ALARM, { periodInMinutes: 0.5 });
      await updateBadge(updated);
      sendResponse({ ok: true, timerState: updated });
    } else if (msg.type === 'PAUSE_TIMER') {
      const { timerState } = await getStored();
      const left = timerState.targetEndTime
        ? Math.max(0, Math.round((timerState.targetEndTime - Date.now()) / 1000))
        : timerState.secondsLeft;
      const updated = {
        ...timerState,
        isRunning: false,
        targetEndTime: null,
        secondsLeft: left,
      };
      await chrome.storage.local.set({ timerState: updated });
      await chrome.alarms.clear(ALARM_NAME);
      await chrome.alarms.clear(BADGE_ALARM);
      await updateBadge(updated);
      sendResponse({ ok: true, timerState: updated });
    } else if (msg.type === 'STOP_OR_WITHER') {
      const { timerState } = await getStored();
      const elapsed = Math.max(0, timerState.totalSeconds - (msg.secondsLeft ?? timerState.secondsLeft));
      let updated = {
        ...timerState,
        isRunning: false,
        targetEndTime: null,
        startedAt: null,
        secondsLeft: timerState.totalSeconds,
      };
      let withered = null;
      let updatedTask = null;
      if (msg.wither && elapsed >= 10 && timerState.mode === 'focus') {
        const activeTask = timerState.activeTaskId
          ? (timerState.tasks || []).find((t) => t.id === timerState.activeTaskId)
          : null;
        withered = {
          id: `sess_${Date.now()}_ext`,
          taskId: activeTask ? activeTask.id : null,
          taskTitle: activeTask ? activeTask.title : (timerState.taskTitle || 'Deep Focus'),
          projectId: activeTask ? (activeTask.projectId || null) : null,
          durationMinutes: Math.max(1, Math.round(elapsed / 60)),
          startedAt: timerState.startedAt || new Date(Date.now() - elapsed * 1000).toISOString(),
          completedAt: new Date().toISOString(),
          treeSpeciesId: timerState.selectedSpeciesId || 'pine',
          isCompleted: false,
          coinsEarned: 0,
        };
        if (activeTask) {
          updated.tasks = (timerState.tasks || []).map((t) => {
            if (t.id === activeTask.id) {
              updatedTask = {
                ...t,
                interruptedPomodoros: (t.interruptedPomodoros || 0) + 1,
                timeSpentSeconds: (t.timeSpentSeconds || 0) + elapsed,
              };
              return updatedTask;
            }
            return t;
          });
        }
        updated.sessions = [...(timerState.sessions || []), withered];
      }
      await chrome.storage.local.set({ timerState: updated });
      await chrome.alarms.clear(ALARM_NAME);
      await chrome.alarms.clear(BADGE_ALARM);
      await updateBadge(updated);
      if (withered) await pushSessionToSupabase(withered, updatedTask);
      sendResponse({ ok: true, timerState: updated });
    } else if (msg.type === 'CHECK_COMPLETE') {
      const { timerState } = await getStored();
      if (timerState.isRunning && timerState.targetEndTime && Date.now() >= timerState.targetEndTime) {
        await completeCurrentTimer();
      }
      const fresh = await getStored();
      sendResponse({ ok: true, timerState: fresh.timerState });
    } else {
      sendResponse({ ok: false });
    }
  })();
  return true;
});
