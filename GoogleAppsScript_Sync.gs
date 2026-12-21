/**
 * NotchSprout <-> UPSC 30-Day Target Tracker (Two-Way Sync Script)
 *
 * How to install (takes ~30 seconds):
 * 1. Open your Google Sheet target tracker
 * 2. Click Extensions -> Apps Script
 * 3. Delete any existing code in Code.gs and paste this entire script
 * 4. Click Save (Cmd+S)
 * 5. Click Deploy -> New deployment -> Select type: Web app
 *    - Execute as: Me
 *    - Who has access: Only myself (recommended) — or Anyone with a secret token if required
 * 6. Click Deploy, authorize access, and copy the Web App URL
 * 7. Paste that URL into NotchSprout -> Settings -> Google Sheet Sync
 *
 * Security note: Keep your deployed Web App URL private. Anyone with the URL
 * can read or update your tracker if deployed with "Anyone" access.
 */

const SHEET_TOPIC_CHECKLIST = 'Topic Checklist';
const SHEET_TIME_TRACKER = 'Time Tracker';
const SHEET_SESSION_LOG = 'NotchSprout Log';
const TIMEZONE = 'Asia/Kolkata';
const PRELIMS_DATE_ISO = '2027-05-23';

function doGet(e) {
  try {
    const payload = buildSnapshot();
    return jsonResponse(payload);
  } catch (err) {
    return jsonResponse({ ok: false, error: String(err) });
  }
}

function doPost(e) {
  try {
    const raw = (e && e.postData && e.postData.contents) ? e.postData.contents : '{}';
    const body = JSON.parse(raw);
    const action = body.action || '';

    if (action === 'updateTopicStatus') {
      handleUpdateTopicStatus(body);
    } else if (action === 'updateTopicDate') {
      handleUpdateTopicDate(body);
    } else if (action === 'updateTimeSlot') {
      handleUpdateTimeSlot(body);
    } else if (action === 'logSession') {
      handleLogSession(body);
    } else if (action === 'ping') {
      // No-op, just returns snapshot
    }

    const payload = buildSnapshot();
    return jsonResponse(payload);
  } catch (err) {
    return jsonResponse({ ok: false, error: String(err) });
  }
}

function jsonResponse(obj) {
  return ContentService
    .createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}

function formatSheetDate(dateObj) {
  return Utilities.formatDate(dateObj, TIMEZONE, 'dd MMM yyyy');
}

function normalizeDateKey(val) {
  if (!val) return '';
  if (val instanceof Date) {
    return Utilities.formatDate(val, TIMEZONE, 'yyyy-MM-dd');
  }
  const str = String(val).trim();
  if (!str) return '';
  const parsed = new Date(str);
  if (!isNaN(parsed.getTime())) {
    return Utilities.formatDate(parsed, TIMEZONE, 'yyyy-MM-dd');
  }
  return str.toLowerCase();
}

function todayKey() {
  return Utilities.formatDate(new Date(), TIMEZONE, 'yyyy-MM-dd');
}

function todayDisplayLabel() {
  return formatSheetDate(new Date());
}

function computeDaysToPrelims() {
  const now = new Date();
  const todayMidnight = new Date(Utilities.formatDate(now, TIMEZONE, 'yyyy-MM-dd') + 'T00:00:00+05:30');
  const prelims = new Date(PRELIMS_DATE_ISO + 'T00:00:00+05:30');
  const diffMs = prelims.getTime() - todayMidnight.getTime();
  return Math.max(0, Math.round(diffMs / (1000 * 60 * 60 * 24)));
}

function handleUpdateTopicStatus(body) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const sheet = ss.getSheetByName(SHEET_TOPIC_CHECKLIST);
  if (!sheet) throw new Error('Sheet "Topic Checklist" not found');

  const lastRow = sheet.getLastRow();
  if (lastRow < 2) return;

  let targetRow = Number(body.row) || 0;
  const title = String(body.title || '').trim();
  const isCompleted = Boolean(body.isCompleted);
  const explicitStatus = body.status ? String(body.status) : (isCompleted ? 'Done' : 'Not Started');

  // Verify row matches title; if shifted, locate by exact topic title in Col B
  if (targetRow >= 2 && targetRow <= lastRow) {
    const existingTopic = String(sheet.getRange(targetRow, 2).getValue() || '').trim();
    if (title && existingTopic.toLowerCase() !== title.toLowerCase()) {
      targetRow = 0;
    }
  } else {
    targetRow = 0;
  }

  if (targetRow === 0 && title) {
    const topics = sheet.getRange(2, 2, lastRow - 1, 1).getValues();
    for (let i = 0; i < topics.length; i++) {
      if (String(topics[i][0] || '').trim().toLowerCase() === title.toLowerCase()) {
        targetRow = i + 2;
        break;
      }
    }
  }

  if (targetRow >= 2) {
    sheet.getRange(targetRow, 5).setValue(explicitStatus); // Col E: Status
    if (explicitStatus === 'Done') {
      sheet.getRange(targetRow, 7).setValue(todayDisplayLabel()); // Col G: Date Completed
    } else {
      sheet.getRange(targetRow, 7).clearContent();
    }
  }
}

function handleUpdateTopicDate(body) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const sheet = ss.getSheetByName(SHEET_TOPIC_CHECKLIST);
  if (!sheet) throw new Error('Sheet "Topic Checklist" not found');

  const lastRow = sheet.getLastRow();
  if (lastRow < 2) return;

  let targetRow = Number(body.row) || 0;
  const title = String(body.title || '').trim();
  const newTargetDate = String(body.targetDate || '').trim();
  if (!newTargetDate) return;

  if (targetRow >= 2 && targetRow <= lastRow) {
    const existingTopic = String(sheet.getRange(targetRow, 2).getValue() || '').trim();
    if (title && existingTopic.toLowerCase() !== title.toLowerCase()) {
      targetRow = 0;
    }
  } else {
    targetRow = 0;
  }

  if (targetRow === 0 && title) {
    const topics = sheet.getRange(2, 2, lastRow - 1, 1).getValues();
    for (let i = 0; i < topics.length; i++) {
      if (String(topics[i][0] || '').trim().toLowerCase() === title.toLowerCase()) {
        targetRow = i + 2;
        break;
      }
    }
  }

  if (targetRow >= 2) {
    sheet.getRange(targetRow, 6).setValue(newTargetDate); // Col F: Target Date
  }
}

function findTodayTimeTrackerRow(sheet) {
  const lastRow = sheet.getLastRow();
  if (lastRow < 13) return -1;
  const dates = sheet.getRange(13, 1, lastRow - 12, 1).getValues();
  const key = todayKey();
  for (let i = 0; i < dates.length; i++) {
    if (normalizeDateKey(dates[i][0]) === key) {
      return i + 13;
    }
  }
  return -1;
}

function slotNameToCol(slot) {
  switch (String(slot || '')) {
    case 'morningGS': return 3; // Col C
    case 'csat':      return 4; // Col D
    case 'noonGS':    return 5; // Col E
    case 'eveningGS': return 6; // Col F
    case 'nightGS':   return 7; // Col G
    default:          return -1;
  }
}

function handleUpdateTimeSlot(body) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const sheet = ss.getSheetByName(SHEET_TIME_TRACKER);
  if (!sheet) throw new Error('Sheet "Time Tracker" not found');

  const row = findTodayTimeTrackerRow(sheet);
  const col = slotNameToCol(body.slot);
  if (row >= 13 && col >= 3 && col <= 7) {
    sheet.getRange(row, col).setValue(Boolean(body.done));
  }
}

function handleLogSession(body) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  let logSheet = ss.getSheetByName(SHEET_SESSION_LOG);
  if (!logSheet) {
    logSheet = ss.insertSheet(SHEET_SESSION_LOG);
    logSheet.appendRow(['Date', 'Time', 'Duration (min)', 'Tag / Subject', 'Task / Topic', 'Status']);
    logSheet.getRange(1, 1, 1, 6).setFontWeight('bold');
  }

  const now = new Date();
  const dateStr = formatSheetDate(now);
  const timeStr = Utilities.formatDate(now, TIMEZONE, 'HH:mm');
  const durationMin = Number(body.durationMinutes) || 0;
  const tag = String(body.tag || '');
  const taskTitle = String(body.taskTitle || '');
  logSheet.appendRow([dateStr, timeStr, durationMin, tag, taskTitle, 'Completed']);

  // Optionally auto-tick matching slot in Time Tracker if enabled
  if (body.autoTickSlot) {
    const tracker = ss.getSheetByName(SHEET_TIME_TRACKER);
    if (tracker) {
      const row = findTodayTimeTrackerRow(tracker);
      if (row >= 13) {
        const vals = tracker.getRange(row, 3, 1, 5).getValues()[0];
        const tagLower = (tag + ' ' + taskTitle).toLowerCase();
        const todayTotalMins = Number(body.todayTotalMinutes) || durationMin;

        // If explicitly CSAT and >= 45m, tick CSAT slot
        if (tagLower.indexOf('csat') !== -1 && durationMin >= 45 && !vals[1]) {
          tracker.getRange(row, 4).setValue(true);
        } else {
          // Otherwise check time-of-day / cumulative hours thresholds
          const hour = Number(Utilities.formatDate(now, TIMEZONE, 'H'));
          if (hour < 11 && todayTotalMins >= 120 && !vals[0]) {
            tracker.getRange(row, 3).setValue(true); // Morning GS (2.5h)
          } else if (hour >= 11 && hour < 16 && todayTotalMins >= 60 && !vals[2]) {
            tracker.getRange(row, 5).setValue(true); // Noon GS (1h)
          } else if (hour >= 16 && hour < 20 && todayTotalMins >= 90 && !vals[3]) {
            tracker.getRange(row, 6).setValue(true); // Evening GS (1.5h)
          } else if (hour >= 20 && durationMin >= 45 && !vals[4]) {
            tracker.getRange(row, 7).setValue(true); // Night GS (1h)
          }
        }
      }
    }
  }
}

function buildSnapshot() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const tKey = todayKey();
  const tLabel = todayDisplayLabel();

  // 1. Topic Checklist stats & actionable topics
  const topicSheet = ss.getSheetByName(SHEET_TOPIC_CHECKLIST);
  let totalTopics = 0;
  let doneTopics = 0;
  let inProgressTopics = 0;
  let notStartedTopics = 0;
  let totalPYQ = 0;
  let donePYQ = 0;
  const topics = [];

  if (topicSheet && topicSheet.getLastRow() >= 2) {
    const data = topicSheet.getRange(2, 1, topicSheet.getLastRow() - 1, 11).getValues();
    for (let i = 0; i < data.length; i++) {
      const rowNum = i + 2;
      const subject = String(data[i][0] || '').trim();
      const topic = String(data[i][1] || '').trim();
      if (!topic) continue;

      const pyqCount = Number(data[i][2]) || 0;
      const type = String(data[i][3] || '').trim();
      const status = String(data[i][4] || 'Not Started').trim();
      const targetDateRaw = data[i][5];
      const dateCompletedRaw = data[i][6];
      const targetKey = normalizeDateKey(targetDateRaw);
      const completedKey = normalizeDateKey(dateCompletedRaw);
      const targetLabel = (targetDateRaw instanceof Date) ? formatSheetDate(targetDateRaw) : String(targetDateRaw || '').trim();

      totalTopics++;
      totalPYQ += pyqCount;

      if (status === 'Done') {
        doneTopics++;
        donePYQ += pyqCount;
      } else if (status === 'In Progress') {
        inProgressTopics++;
      } else {
        notStartedTopics++;
      }

      const isDueToday = (targetKey === tKey);
      const isOverdue = (targetKey && targetKey.length === 10 && targetKey < tKey && status !== 'Done');
      const isCompletedToday = (completedKey === tKey);
      const isInProgress = (status === 'In Progress');
      const next7Key = Utilities.formatDate(new Date(new Date().getTime() + 7 * 86400000), TIMEZONE, 'yyyy-MM-dd');
      const isUpcomingWeek = (targetKey && targetKey.length === 10 && targetKey > tKey && targetKey <= next7Key);

      if (isDueToday || isOverdue || isUpcomingWeek || isCompletedToday || isInProgress) {
        topics.push({
          row: rowNum,
          subject: subject,
          topic: topic,
          pyqCount: pyqCount,
          type: type,
          status: status,
          targetDate: targetLabel,
          isDueToday: isDueToday,
          isOverdue: isOverdue
        });
      }
    }
  }

  // 2. Time Tracker (today's row)
  const trackerSheet = ss.getSheetByName(SHEET_TIME_TRACKER);
  let morningGS = false;
  let csat = false;
  let noonGS = false;
  let eveningGS = false;
  let nightGS = false;
  let todayHours = 0;
  let targetHours = 7;
  let todayStatus = 'Not Started';

  if (trackerSheet) {
    const row = findTodayTimeTrackerRow(trackerSheet);
    if (row >= 13) {
      const vals = trackerSheet.getRange(row, 3, 1, 8).getValues()[0];
      morningGS = Boolean(vals[0]);
      csat = Boolean(vals[1]);
      noonGS = Boolean(vals[2]);
      eveningGS = Boolean(vals[3]);
      nightGS = Boolean(vals[4]);
      todayHours = Number(vals[5]) || 0;
      targetHours = Number(vals[6]) || 7;
      todayStatus = String(vals[7] || '').trim() || (todayHours >= targetHours ? 'Done' : (todayHours > 0 ? 'In Progress' : 'Not Started'));
    }
  }

  return {
    ok: true,
    sheetTitle: ss.getName(),
    todayDateLabel: tLabel,
    daysToPrelims: computeDaysToPrelims(),
    totalTopics: totalTopics,
    doneTopics: doneTopics,
    inProgressTopics: inProgressTopics,
    notStartedTopics: notStartedTopics,
    totalPYQ: totalPYQ,
    donePYQ: donePYQ,
    todayHours: todayHours,
    targetHours: targetHours,
    todayStatus: todayStatus,
    slots: {
      morningGS: morningGS,
      csat: csat,
      noonGS: noonGS,
      eveningGS: eveningGS,
      nightGS: nightGS
    },
    topics: topics
  };
}
