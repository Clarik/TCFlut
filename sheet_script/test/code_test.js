// Runs Code.gs against a small in-memory stand-in for Google Sheets.
// From the sheet_script folder: node --test test/code_test.js
// It cannot prove how the real Google Sheets behaves; the curl checks in
// Google_Sheet_Sync_Plan.md section 8.2 do that.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

const KEY = 'k'.repeat(44);
const source = fs.readFileSync(path.join(__dirname, '..', 'Code.gs'), 'utf8');

class FakeSheet {
  constructor(name) {
    this.name = name;
    this.cells = Array.from({ length: 1000 }, () => Array(26).fill(''));
    this.formats = Array.from({ length: 1000 }, () => Array(26).fill(''));
  }
  getMaxRows() { return this.cells.length; }
  getMaxColumns() { return this.cells[0].length; }
  insertRowsAfter(_, count) {
    for (let i = 0; i < count; i++) {
      this.cells.push(Array(this.getMaxColumns()).fill(''));
      this.formats.push(Array(this.getMaxColumns()).fill(''));
    }
  }
  insertColumnsAfter(_, count) {
    for (const row of [...this.cells, ...this.formats]) {
      row.push(...Array(count).fill(''));
    }
  }
  setFrozenRows() {}
  getDataRange() {
    let rows = 1;
    let columns = 1;
    this.cells.forEach((row, r) => row.forEach((value, c) => {
      if (value === '') return;
      rows = Math.max(rows, r + 1);
      columns = Math.max(columns, c + 1);
    }));
    return this.getRange(1, 1, rows, columns);
  }
  getRange(row, column, height, width) {
    const sheet = this;
    assert.ok(row + height - 1 <= sheet.getMaxRows(), 'range below the sheet');
    assert.ok(column + width - 1 <= sheet.getMaxColumns(), 'range too wide');
    const each = (action) => {
      for (let r = 0; r < height; r++) {
        for (let c = 0; c < width; c++) action(r, c);
      }
    };
    const range = {
      getValues: () => sheet.cells.slice(row - 1, row - 1 + height)
        .map((line) => line.slice(column - 1, column - 1 + width)),
      setNumberFormat(format) {
        each((r, c) => { sheet.formats[row - 1 + r][column - 1 + c] = format; });
        return range;
      },
      clearContent() {
        each((r, c) => { sheet.cells[row - 1 + r][column - 1 + c] = ''; });
        return range;
      },
      setValues(values) {
        assert.equal(values.length, height);
        each((r, c) => {
          const value = values[r][c];
          if (typeof value === 'string' && value !== '') {
            // The traps in real Sheets: formulas, and dates without '@'.
            assert.ok(!value.startsWith('='), 'a formula');
            assert.equal(sheet.formats[row - 1 + r][column - 1 + c], '@');
          }
          sheet.cells[row - 1 + r][column - 1 + c] = value;
        });
        return range;
      },
    };
    return range;
  }
}

function newScript({ key = KEY } = {}) {
  const sheets = new Map();
  const state = { lockFree: true, released: 0, logs: [] };
  const book = {
    getSheetByName: (name) => sheets.get(name) || null,
    insertSheet(name) {
      if (state.failOn === name) throw new Error('secret row data');
      sheets.set(name, new FakeSheet(name));
      return sheets.get(name);
    },
    setSpreadsheetTimeZone() {},
  };
  const context = vm.createContext({
    console: { log() {}, error: (text) => state.logs.push(text) },
    SpreadsheetApp: { getActiveSpreadsheet: () => book, flush() {} },
    PropertiesService: {
      getScriptProperties: () => ({ getProperty: () => key }),
    },
    LockService: {
      getScriptLock: () => ({
        tryLock: () => state.lockFree,
        releaseLock: () => { state.released++; },
      }),
    },
    ContentService: {
      MimeType: { JSON: 'json' },
      createTextOutput: (text) => ({ text, setMimeType() { return this; } }),
    },
    Utilities: {
      formatDate: (date, timeZone) =>
        new Intl.DateTimeFormat('en-CA', { timeZone }).format(date),
    },
  });
  vm.runInContext(source, context);
  const raw = (contents) =>
    JSON.parse(context.doPost({ postData: { contents } }).text);
  return {
    sheets, state, context, raw,
    send: (action, extra = {}) =>
      raw(JSON.stringify({ key: KEY, action, deviceId: 'test', ...extra })),
  };
}

const entry = (changes = {}) => ({
  id: '0012', account_id: 'a1', kind: 'sent',
  amount_minor: 5000000, balance_delta_minor: 5000000,
  occurred_on: '2026-11-30', recorded_at: '2026-11-30T01:02:03.000Z',
  recorded_by: 'owner', updated_at: null, updated_by: null,
  category: 'Groceries', detail: null, source_ref: null, ...changes,
});

const snapshot = (changes = {}) => ({
  appSchema: '2',
  accounts: [{ id: 'a1', display_name: 'Mom' }],
  transactions: [
    entry(),
    entry({
      id: 'e2', kind: 'received', balance_delta_minor: -5000000,
      occurred_on: null, detail: '=1+1', position: 0, settlement: true,
    }),
    entry({ id: 'e3', detail: "'quoted", category: '+62', source_ref: '\u200Bx' }),
    entry({ id: 'e4', amount_minor: 99999999999999,
      balance_delta_minor: 99999999999999, detail: 'baris 1\nbaris 2 🍜' }),
  ],
  categories: [{ name: 'Groceries', last_used_at: '2026-11-30T01:02:03.000Z' }],
  deleted: [{
    entry: entry({ id: 'e5', settlement: true }),
    deleted_at: '2026-12-01T00:00:00.000Z', deleted_by: 'owner',
  }],
  deletedAccounts: [{
    account: { id: 'a2', display_name: 'Sam' },
    deleted_at: '2026-12-01T00:00:00.000Z', deleted_by: 'owner',
  }],
  ...changes,
});

const push = (script, changes = {}) => script.send('push', {
  baseRevision: 0, pushId: 'p1', force: false, snapshot: snapshot(), ...changes,
});

test('push, then pull, gives exactly the same data', () => {
  const script = newScript();
  script.context.setup();
  assert.deepEqual(push(script), { ok: true, revision: 1 });
  assert.deepEqual(script.send('pull'),
    { ok: true, revision: 1, snapshot: snapshot() });
});

test('push works on an empty Sheet without setup()', () => {
  const script = newScript();
  assert.equal(script.send('ping').revision, 0);
  assert.equal(push(script).ok, true);
  assert.deepEqual(script.send('pull').snapshot, snapshot());
});

test('ping: revision, counts, last push', () => {
  const script = newScript();
  push(script);
  const reply = script.send('ping');
  assert.deepEqual(reply.counts, {
    accounts: 1, transactions: 4, categories: 1, deleted: 1, deletedAccounts: 1,
  });
  assert.equal(reply.lastPushId, 'p1');
  assert.equal(reply.complete, true);
  assert.equal(reply.scriptVersion, 1);
});

test('the amount column is readable, and not sent back', () => {
  const script = newScript();
  push(script);
  const rows = script.sheets.get('Transactions').cells;
  const column = rows[0].indexOf('amount');
  assert.equal(rows[1][column], 50000);
  assert.ok(!('amount' in script.send('pull').snapshot.transactions[0]));
});

test('a shorter push leaves no old rows', () => {
  const script = newScript();
  push(script);
  const empty = {
    appSchema: '2', accounts: [], transactions: [], categories: [],
    deleted: [], deletedAccounts: [],
  };
  assert.equal(
    push(script, { baseRevision: 1, pushId: 'p2', snapshot: empty }).revision, 2);
  assert.deepEqual(script.send('pull').snapshot, empty);
});

test('more rows than the tab has', () => {
  const script = newScript();
  const transactions =
    Array.from({ length: 2500 }, (_, i) => entry({ id: 'n' + i }));
  push(script, { snapshot: snapshot({ transactions }) });
  assert.deepEqual(script.send('pull').snapshot.transactions, transactions);
});

test('the same pushId again does not write again', () => {
  const script = newScript();
  push(script);
  assert.deepEqual(push(script), { ok: true, revision: 1 });
});

test('an old revision is a conflict; force replaces', () => {
  const script = newScript();
  push(script);
  const reply = push(script, { pushId: 'p2' });
  assert.equal(reply.error.code, 'conflict');
  assert.equal(reply.revision, 1);
  assert.equal(push(script, { pushId: 'p2', force: true }).revision, 2);
});

test('a wrong, empty or missing key gets nothing', () => {
  const script = newScript();
  push(script);
  for (const key of ['', 'k', KEY + 'k', 'x' + KEY.slice(1), null, undefined, 5]) {
    const reply = script.raw(JSON.stringify({ key, action: 'pull' }));
    assert.deepEqual(Object.keys(reply), ['ok', 'error']);
    assert.equal(reply.error.code, 'bad_key');
  }
});

test('no SYNC_KEY: refused, and setup() says so', () => {
  const script = newScript({ key: null });
  assert.equal(script.send('ping').error.code, 'setup');
  assert.throws(() => script.context.setup(), /SYNC_KEY/);
  assert.throws(() => newScript({ key: 'short' }).context.setup(), /SYNC_KEY/);
});

test('GET, bad JSON and unknown actions', () => {
  const script = newScript();
  assert.equal(JSON.parse(script.context.doGet().text).error.code, 'setup');
  for (const body of ['', 'null', '[]', '<html>']) {
    assert.equal(script.raw(body).error.code, 'invalid');
  }
  assert.equal(script.send('toString').error.code, 'invalid');
});

test('a bad snapshot is refused before anything is written', () => {
  const script = newScript();
  push(script);
  const bad = [
    undefined,
    snapshot({ appSchema: undefined }),
    snapshot({ accounts: undefined }),
    snapshot({ accounts: [null] }),
    snapshot({ transactions: [entry({ amount_minor: 12.5 })] }),
    snapshot({ transactions: [entry({ amount_minor: '12' })] }),
    snapshot({ transactions: [entry({ id: null })] }),
    snapshot({ transactions: [entry({ settlement: 'yes' })] }),
    snapshot({ transactions: [entry({ new_field: 1 })] }),
    snapshot({ deleted: [{ deleted_at: 'x', deleted_by: 'y' }] }),
    snapshot({ newList: [] }),
  ];
  bad.forEach((value, i) => {
    const reply = push(script, { baseRevision: 1, pushId: 'b' + i, snapshot: value });
    assert.equal(reply.error && reply.error.code, 'invalid', 'case ' + i);
  });
  assert.deepEqual(script.send('pull'),
    { ok: true, revision: 1, snapshot: snapshot() });
});

test('a save that stops halfway is not handed out, and can be repeated', () => {
  const script = newScript();
  script.state.failOn = 'Categories';
  const reply = push(script);
  assert.equal(reply.error.code, 'internal');
  assert.ok(!JSON.stringify(reply).includes('secret row data'));
  assert.equal(script.send('ping').complete, false);
  assert.equal(script.send('pull').error.code, 'incomplete');
  script.state.failOn = null;
  assert.equal(push(script).revision, 1);
  assert.deepEqual(script.send('pull').snapshot, snapshot());
});

test('the lock: busy when taken, always released', () => {
  const script = newScript();
  script.state.lockFree = false;
  assert.equal(script.send('ping').error.code, 'busy');
  assert.equal(script.state.released, 0);
  script.state.lockFree = true;
  push(script);
  push(script, { pushId: 'p2' }); // a conflict
  assert.equal(script.state.released, 2);
});

test('hand edits: moved and extra columns, blank rows, real dates', () => {
  const script = newScript();
  push(script);
  const sheet = script.sheets.get('Transactions');
  for (const row of sheet.cells) row.unshift(row.splice(5, 1)[0]);
  sheet.cells[0][20] = 'my notes';
  sheet.cells[1][20] = 'hello';
  sheet.cells.splice(2, 0, Array(26).fill(''));
  assert.deepEqual(script.send('pull').snapshot, snapshot());
  // Midnight in Jakarta is the day before in UTC.
  sheet.cells[1][0] = vm.runInContext(
    "new Date('2026-11-29T17:00:00Z')", script.context);
  assert.equal(
    script.send('pull').snapshot.transactions[0].occurred_on, '2026-11-30');
});

test('a missing tab or column is an error, not an empty list', () => {
  const script = newScript();
  push(script);
  script.sheets.get('Accounts').cells[0][1] = 'name';
  assert.equal(script.send('pull').error.code, 'setup');
  script.sheets.delete('Accounts');
  assert.equal(script.send('pull').error.code, 'setup');
});

test('other tabs and columns to the right are not touched', () => {
  const script = newScript();
  push(script);
  script.sheets.set('Summary', new FakeSheet('Summary'));
  script.sheets.get('Summary').cells[0][0] = 'mine';
  script.sheets.get('Transactions').cells[1][20] = 'mine';
  push(script, { baseRevision: 1, pushId: 'p2' });
  assert.equal(script.sheets.get('Summary').cells[0][0], 'mine');
  assert.equal(script.sheets.get('Transactions').cells[1][20], 'mine');
});
