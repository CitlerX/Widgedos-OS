// node hypr/tools/shell-test.js: runs plain functions taken out of the shell's QML files (no Quickshell needed)
const fs = require('fs'), path = require('path'), assert = require('assert');
const read = f => fs.readFileSync(path.join(__dirname, '../shell', f + '.qml'), 'utf8');
const fn = (src, name, env = {}) => { const m = src.match(new RegExp(`function ${name}\\([\\s\\S]*?\\n    \\}\\n`)) , one = src.match(new RegExp(`function ${name}\\(.*\\}`));
    const code = one && one[0].split('{').length === one[0].split('}').length ? one[0] : m[0]; return new Function(...Object.keys(env), 'return (' + code + ')')(...Object.values(env)) };
const A = read('AppKit'), F = read('Find'), W = read('Widgets');

// weekend countdown
const wk = new Function('d', 'o', 'p2', A.match(/case "weekend": (\{[\s\S]*?bigSize: 0\.8 \} \})/)[1]), at = (day, h) => wk(new Date(2026, 11, day, h), { day: 5, hour: 16 }, n => String(n).padStart(2, '0')).big;
assert.strictEqual(at(25, 15), '0d 01:00'); assert.strictEqual(at(21, 16), '4d 00:00'); // Friday, Monday
for (const [d, h] of [[25, 17], [26, 12], [27, 12]]) assert.strictEqual(at(d, h), "It's the weekend!");

// sums, and the calculator widget's one bracket key
const calc = fn(F, 'calc');
for (const [q, v] of [['50%', 0.5], ['50%*200', 100], ['200/50%', 400], ['(10+40)%', 0.5], ['7%3', 1], ['2*(3+4)', 14], ['2^3', 8], ['(2+3', null], ['abc', null]]) assert.strictEqual(calc(q), v, q);
const s = {}, key = fn(A, 'calcKey', { Find: { calc } }); for (const k of ['2', '*', '()', '3', '+', '4', '()', '=']) key(s, k); assert.strictEqual(s.disp, '14');

// what you write in the Widgets panel is kept, also when the widget before it is removed
const data = { items: [{ id: 'calendar-1', type: 'calendar' }], board: {} }, Prefs = { boardWidgets: ['weather', 'notes'] };
const env = { data, Prefs, get items() { return data.items }, save: l => { data.items = l } };
const w = name => fn(W, name, { data, Prefs, items: data.items, board: data.board, save: env.save, edit: (id, c) => w('edit')(id, c) });
w('setNote')('board-notes', 'milk'); w('boardAdd')('notes'); const two = Prefs.boardWidgets[2]; assert.ok(/^notes#\d+$/.test(two));
w('setStyle')('board-' + two, 'hue', 'red'); w('boardRemove')(0);
assert.deepStrictEqual(Prefs.boardWidgets, ['notes', two]); assert.deepStrictEqual(data.board, { 'board-notes': { note: 'milk' }, ['board-' + two]: { hue: 'red' } });
w('setNote')('calendar-1', 'x'); assert.strictEqual(data.items[0].note, 'x');

// Super+Tab: normal, and so quick that letting go arrives before Tab
for (const quick of [false, true]) {
    const St = { switcherOpen: false, closeAll() {} }, focused = [], X = read('Switcher');
    const code = ['step', 'commit'].map(n => X.match(new RegExp(`function ${n}\\([\\s\\S]*?\\n    \\}\\n`))[0]).join('\n');
    const sw = new Function('ShellState', 'Hypr', 'keys', 'collect', `let apps = [], releasedAt = 0; ${code}; return { step, commit }`)(St, { focusSoon: w => focused.push(w) }, { forceActiveFocus() {} }, () => [{ wins: ['a'] }, { wins: ['b'] }]);
    if (quick) sw.commit(); sw.step(1); assert.strictEqual(St.switcherOpen, !quick); if (!quick) sw.commit();
    assert.deepStrictEqual(focused, ['b']); assert.strictEqual(St.switcherOpen, false);
}

// file names with # and %
assert.strictEqual(fn(read('Walls'), 'url')('/home/a/50% #1.jpg'), 'file:///home/a/50%25%20%231.jpg');
console.log('shell functions ok');
