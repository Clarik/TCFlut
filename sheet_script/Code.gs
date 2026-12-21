/**
 * MyExpenses: keeps a copy of the app's data in this Google Sheet.
 *
 * The app sends all its data (a snapshot) and this script replaces the rows.
 * The rules for balances and names stay in the app; this script only checks
 * the shape of the data. Setup steps: README.md in this folder.
 *
 * @OnlyCurrentDoc
 */

/** Add 1 when this file changes. `ping` returns it. */
const SCRIPT_VERSION = 1;

const TIME_ZONE = 'Asia/Jakarta';

/** How the easy-to-read `amount` column looks. The app never reads it. */
const AMOUNT_FORMAT = '"Rp "#,##0';

/** Shorter than the app's 30 s timeout, so the app still gets the reply. */
const LOCK_WAIT_MS = 20000;

const MIN_KEY_LENGTH = 32;

const META_TAB = 'Meta';

/** type: text, int, flag (true or empty), amount (only for people). */
const ACCOUNT_COLUMNS = [
  { name: 'id', type: 'text', required: true },
  { name: 'display_name', type: 'text', required: true },
];

const ENTRY_COLUMNS = [
  { name: 'id', type: 'text', required: true },
  { name: 'account_id', type: 'text', required: true },
  { name: 'kind', type: 'text', required: true },
  { name: 'amount_minor', type: 'int', required: true },
  { name: 'balance_delta_minor', type: 'int', required: true },
  { name: 'occurred_on', type: 'text' },
  { name: 'recorded_at', type: 'text', required: true },
  { name: 'recorded_by', type: 'text', required: true },
  { name: 'updated_at', type: 'text' },
  { name: 'updated_by', type: 'text' },
  { name: 'category', type: 'text' },
  { name: 'detail', type: 'text' },
  { name: 'source_ref', type: 'text' },
  // The app leaves these two out when they are empty.
  { name: 'position', type: 'int', omitEmpty: true },
  { name: 'settlement', type: 'flag', omitEmpty: true },
];

const DELETED_COLUMNS = [
  { name: 'deleted_at', type: 'text', required: true },
  { name: 'deleted_by', type: 'text', required: true },
];

const AMOUNT_COLUMN = { name: 'amount', type: 'amount' };

/**
 * One tab for each list in the snapshot. `nested` is the key that holds the
 * inner object, for example {entry: {...}, deleted_at, deleted_by}.
 */
const TABS = [
  { list: 'accounts', tab: 'Accounts', inner: ACCOUNT_COLUMNS, outer: [] },
  {
    list: 'transactions', tab: 'Transactions',
    inner: ENTRY_COLUMNS, outer: [], amount: true,
  },
  {
    list: 'categories', tab: 'Categories', outer: [],
    inner: [
      { name: 'name', type: 'text', required: true },
      { name: 'last_used_at', type: 'text', required: true },
    ],
  },
  {
    list: 'deleted', tab: 'Deleted', nested: 'entry',
    inner: ENTRY_COLUMNS, outer: DELETED_COLUMNS, amount: true,
  },
  {
    list: 'deletedAccounts', tab: 'Deleted accounts', nested: 'account',
    inner: ACCOUNT_COLUMNS, outer: DELETED_COLUMNS,
  },
];

// ---------------------------------------------------------------------------
// Entry points

/** Run this once by hand, after SYNC_KEY is added to Script Properties. */
function setup() {
  const key = savedKey_();
  if (key.length < MIN_KEY_LENGTH) {
    throw new Error(
      'Add the script property SYNC_KEY first, with at least ' +
        MIN_KEY_LENGTH + ' characters.');
  }
  const book = SpreadsheetApp.getActiveSpreadsheet();
  book.setSpreadsheetTimeZone(TIME_ZONE);
  TABS.forEach(function (spec) { prepareTab_(book, spec); });
  const meta = readMeta_(book);
  if (meta.revision === undefined) {
    writeMeta_(book, { schema: '1', revision: '0', state: 'ok' });
  }
  SpreadsheetApp.flush();
  console.log('Setup is done. Next: Deploy > New deployment > Web app.');
}

/** Never returns data. */
function doGet() {
  return reply_(failure_('setup', 'Use POST.'));
}

function doPost(e) {
  try {
    return reply_(handle_(e));
  } catch (error) {
    if (error && error.syncCode) {
      return reply_(failure_(error.syncCode, error.message, error.extra));
    }
    // The details stay in the script's own log, not in the reply.
    console.error(error && error.stack ? error.stack : String(error));
    return reply_(failure_('internal', 'The script had an unexpected error.'));
  }
}

// ---------------------------------------------------------------------------
// Requests

function handle_(e) {
  const key = savedKey_();
  if (!key) throw fail_('setup', 'SYNC_KEY is missing in Script Properties.');

  let request = null;
  try {
    request = JSON.parse(e.postData.contents);
  } catch (_) {
    throw fail_('invalid', 'The request is not JSON.');
  }
  if (!isObject_(request)) throw fail_('invalid', 'The request is not JSON.');
  const sent = typeof request.key === 'string' ? request.key.trim() : '';
  if (!sameText_(sent, key)) {
    throw fail_('bad_key', 'The secret key does not match.');
  }

  const actions = { ping: ping_, pull: pull_, push: push_ };
  if (!Object.prototype.hasOwnProperty.call(actions, request.action)) {
    throw fail_('invalid', 'Unknown action.');
  }

  const lock = LockService.getScriptLock();
  if (!lock.tryLock(LOCK_WAIT_MS)) {
    throw fail_('busy', 'Another sync is running. Try again.');
  }
  try {
    return actions[request.action](
      SpreadsheetApp.getActiveSpreadsheet(), request);
  } finally {
    lock.releaseLock();
  }
}

function ping_(book) {
  const meta = readMeta_(book);
  const counts = {};
  TABS.forEach(function (spec) {
    const sheet = book.getSheetByName(spec.tab);
    counts[spec.list] = sheet ? readRows_(sheet, spec).length : 0;
  });
  return {
    ok: true,
    revision: revisionOf_(meta),
    pushedAt: meta.pushed_at || null,
    lastPushId: meta.last_push_id || null,
    complete: meta.state !== 'writing',
    counts: counts,
    scriptVersion: SCRIPT_VERSION,
  };
}

function pull_(book) {
  const meta = readMeta_(book);
  if (meta.state === 'writing') {
    throw fail_('incomplete',
      'The last save to the Sheet stopped halfway. ' +
        'Sync again from the device that has your data.');
  }
  const snapshot = { appSchema: meta.app_schema || null };
  TABS.forEach(function (spec) {
    const sheet = book.getSheetByName(spec.tab);
    // An empty list here would look like "everything was deleted".
    if (!sheet) throw fail_('setup', 'The tab ' + spec.tab + ' is missing.');
    snapshot[spec.list] = readRows_(sheet, spec);
  });
  return { ok: true, revision: revisionOf_(meta), snapshot: snapshot };
}

function push_(book, request) {
  const pushId = request.pushId;
  if (typeof pushId !== 'string' || !pushId) {
    throw fail_('invalid', 'pushId is missing.');
  }
  if (!Number.isSafeInteger(request.baseRevision) || request.baseRevision < 0) {
    throw fail_('invalid', 'baseRevision is not a whole number.');
  }
  // Check and build every row before the Sheet is touched.
  const tables = buildTables_(request.snapshot);

  const meta = readMeta_(book);
  const revision = revisionOf_(meta);
  // The same push again, because its reply was lost. It is already saved.
  if (meta.last_push_id === pushId) return { ok: true, revision: revision };
  if (request.force !== true && request.baseRevision !== revision) {
    throw fail_('conflict', 'The Sheet was changed by another device.',
      { revision: revision });
  }

  // If the script stops while it writes, `state` stays "writing", and a pull
  // refuses to hand out half of the data.
  writeMeta_(book, Object.assign({}, meta, {
    schema: '1', revision: String(revision), state: 'writing',
  }));
  SpreadsheetApp.flush();

  TABS.forEach(function (spec) {
    writeRows_(prepareTab_(book, spec), spec, tables[spec.list]);
  });
  SpreadsheetApp.flush();

  const next = revision + 1;
  writeMeta_(book, {
    schema: '1',
    revision: String(next),
    state: 'ok',
    pushed_at: new Date().toISOString(),
    pushed_by_device:
      typeof request.deviceId === 'string' ? request.deviceId : '',
    last_push_id: pushId,
    app_schema: String(request.snapshot.appSchema),
  });
  SpreadsheetApp.flush();
  return { ok: true, revision: next };
}

// ---------------------------------------------------------------------------
// Snapshot to rows

function buildTables_(snapshot) {
  if (!isObject_(snapshot)) throw fail_('invalid', 'snapshot is missing.');
  if (!/^\d+$/.test(String(snapshot.appSchema))) {
    throw fail_('invalid', 'appSchema is missing.');
  }
  const lists = TABS.map(function (spec) { return spec.list; });
  refuseUnknown_(snapshot, ['appSchema'].concat(lists), 'snapshot');
  const tables = {};
  TABS.forEach(function (spec) {
    const items = snapshot[spec.list];
    if (!Array.isArray(items)) {
      throw fail_('invalid', spec.list + ' is not a list.');
    }
    tables[spec.list] = items.map(function (item, index) {
      return toRow_(spec, item, spec.list + '[' + index + ']');
    });
  });
  return tables;
}

function toRow_(spec, item, where) {
  if (!isObject_(item)) throw fail_('invalid', where + ' is not an object.');
  const inner = spec.nested ? item[spec.nested] : item;
  if (!isObject_(inner)) {
    throw fail_('invalid', where + '.' + spec.nested + ' is missing.');
  }
  const innerNames = names_(spec.inner);
  if (spec.nested) {
    refuseUnknown_(item, [spec.nested].concat(names_(spec.outer)), where);
  }
  refuseUnknown_(inner, innerNames, where);
  const row = spec.inner
    .map(function (column) { return toCell_(column, inner[column.name], where); })
    .concat(spec.outer.map(function (column) {
      return toCell_(column, item[column.name], where);
    }));
  if (spec.amount) row.push(inner.amount_minor / 100);
  return row;
}

function toCell_(column, value, where) {
  const place = where + '.' + column.name;
  if (value === undefined || value === null) {
    if (column.required) throw fail_('invalid', place + ' is missing.');
    return '';
  }
  if (column.type === 'int') {
    if (!Number.isSafeInteger(value)) {
      throw fail_('invalid', place + ' is not a whole number.');
    }
    return value;
  }
  if (column.type === 'flag') {
    if (typeof value !== 'boolean') {
      throw fail_('invalid', place + ' is not true or false.');
    }
    return value ? 'true' : '';
  }
  if (typeof value !== 'string') {
    throw fail_('invalid', place + ' is not text.');
  }
  return protectText_(value);
}

/**
 * A field this script does not know would be lost without a word, so the
 * push is refused. It means the app is newer than the script.
 */
function refuseUnknown_(object, known, where) {
  Object.keys(object).forEach(function (name) {
    if (known.indexOf(name) < 0) {
      throw fail_('invalid',
        where + ' has a field this script does not know: ' + name +
          '. Update the script.');
    }
  });
}

/**
 * Sheets can read "=1+1" as a formula. An invisible character in front keeps
 * it as text; plainText_ takes it away again.
 */
function protectText_(text) {
  return /^[=+'\u200B]/.test(text) ? '\u200B' + text : text;
}

function plainText_(text) {
  return text.charAt(0) === '\u200B' ? text.slice(1) : text;
}

// ---------------------------------------------------------------------------
// Tabs

function columnsOf_(spec) {
  const columns = spec.inner.concat(spec.outer);
  return spec.amount ? columns.concat([AMOUNT_COLUMN]) : columns;
}

/** Makes the tab if it is missing, and writes its header. */
function prepareTab_(book, spec) {
  const columns = columnsOf_(spec);
  const sheet = book.getSheetByName(spec.tab) || book.insertSheet(spec.tab);
  ensureSize_(sheet, 2, columns.length);
  sheet.getRange(1, 1, 1, columns.length)
    .setNumberFormat('@')
    .setValues([names_(columns)]);
  sheet.setFrozenRows(1);
  return sheet;
}

/** Replaces the rows. Columns to the right of ours are not touched. */
function writeRows_(sheet, spec, rows) {
  const columns = columnsOf_(spec);
  ensureSize_(sheet, rows.length + 1, columns.length);
  const height = sheet.getMaxRows() - 1;
  sheet.getRange(2, 1, height, columns.length).clearContent();
  // The format first: otherwise Sheets turns "2026-11-30" into a date.
  columns.forEach(function (column, index) {
    const format = column.type === 'int' ? '0'
      : column.type === 'amount' ? AMOUNT_FORMAT : '@';
    sheet.getRange(2, index + 1, height, 1).setNumberFormat(format);
  });
  if (rows.length > 0) {
    sheet.getRange(2, 1, rows.length, columns.length).setValues(rows);
  }
}

/** Finds each column by its header, so a moved column still works. */
function readRows_(sheet, spec) {
  const values = sheet.getDataRange().getValues();
  const header = values[0].map(function (name) { return String(name).trim(); });
  const place = {};
  spec.inner.concat(spec.outer).forEach(function (column) {
    const index = header.indexOf(column.name);
    if (index < 0) {
      throw fail_('setup',
        'The tab ' + spec.tab + ' has no column ' + column.name + '.');
    }
    place[column.name] = index;
  });
  const used = Object.keys(place).map(function (name) { return place[name]; });
  return values.slice(1)
    .filter(function (row) {
      return used.some(function (index) { return row[index] !== ''; });
    })
    .map(function (row) {
      const pick = function (columns) {
        const object = {};
        columns.forEach(function (column) {
          const value = fromCell_(column, row[place[column.name]]);
          if (value === null && column.omitEmpty) return;
          object[column.name] = value;
        });
        return object;
      };
      if (!spec.nested) return pick(spec.inner);
      const item = {};
      item[spec.nested] = pick(spec.inner);
      return Object.assign(item, pick(spec.outer));
    });
}

/**
 * A wrong value typed by hand is passed on as it is. The app checks every
 * row before it replaces anything.
 */
function fromCell_(column, value) {
  if (value === '' || value === null || value === undefined) return null;
  if (column.type === 'int') return value;
  if (column.type === 'flag') {
    const text = String(value).trim().toLowerCase();
    if (text === 'true') return true;
    return text === 'false' ? null : value;
  }
  if (Object.prototype.toString.call(value) === '[object Date]') {
    return column.name === 'occurred_on'
      ? Utilities.formatDate(value, TIME_ZONE, 'yyyy-MM-dd')
      : value.toISOString();
  }
  return plainText_(String(value));
}

function ensureSize_(sheet, rows, columns) {
  const missingRows = rows - sheet.getMaxRows();
  if (missingRows > 0) sheet.insertRowsAfter(sheet.getMaxRows(), missingRows);
  const missingColumns = columns - sheet.getMaxColumns();
  if (missingColumns > 0) {
    sheet.insertColumnsAfter(sheet.getMaxColumns(), missingColumns);
  }
}

// ---------------------------------------------------------------------------
// Meta tab

function readMeta_(book) {
  const sheet = book.getSheetByName(META_TAB);
  const meta = {};
  if (!sheet) return meta;
  sheet.getDataRange().getValues().slice(1).forEach(function (row) {
    if (row[0] !== '') meta[String(row[0])] = String(row[1]);
  });
  return meta;
}

function writeMeta_(book, meta) {
  const sheet = book.getSheetByName(META_TAB) || book.insertSheet(META_TAB);
  const rows = [['key', 'value']].concat(
    Object.keys(meta).map(function (key) { return [key, meta[key]]; }));
  ensureSize_(sheet, rows.length, 2);
  // One write: there is no moment without a revision.
  while (rows.length < sheet.getMaxRows() && rows.length < 20) {
    rows.push(['', '']);
  }
  sheet.getRange(1, 1, rows.length, 2).setNumberFormat('@').setValues(rows);
  sheet.setFrozenRows(1);
}

function revisionOf_(meta) {
  if (meta.revision === undefined) return 0;
  if (!/^\d+$/.test(meta.revision)) {
    throw fail_('setup', 'The revision in the Meta tab is not a number.');
  }
  return Number(meta.revision);
}

// ---------------------------------------------------------------------------
// Helpers

function savedKey_() {
  const key = PropertiesService.getScriptProperties().getProperty('SYNC_KEY');
  return (key || '').trim();
}

/** Compares every character, so the time does not show where they differ. */
function sameText_(a, b) {
  let different = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) {
    different |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return different === 0;
}

function names_(columns) {
  return columns.map(function (column) { return column.name; });
}

function isObject_(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function fail_(code, message, extra) {
  const error = new Error(message);
  error.syncCode = code;
  error.extra = extra;
  return error;
}

function failure_(code, message, extra) {
  return Object.assign(
    { ok: false, error: { code: code, message: message } }, extra || {});
}

function reply_(body) {
  return ContentService.createTextOutput(JSON.stringify(body))
    .setMimeType(ContentService.MimeType.JSON);
}
