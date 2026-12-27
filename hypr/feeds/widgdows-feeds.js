#!/usr/bin/env node
// Widgdows OS: live data for the desktop widgets. Runs the Widgdows app's own feeds.js (Discord, crypto,
// news, stocks, sun, air quality, ...) outside Electron. Talks over stdin/stdout, one JSON line each way:
//   in:  {"id": 1, "kind": "crypto", "arg": "bitcoin|usd"}     out: {"id": 1, "data": ...}
const Module = require('module'), fs = require('fs'), path = require('path'), os = require('os');
const { execFile, execFileSync } = require('child_process');
const dir = path.join(os.homedir(), '.config', 'widgdows');
// what feeds.js expects from Electron, done the Linux way
const electron = {
  clipboard: {
    readText: () => { try { return execFileSync('wl-paste', ['--no-newline', '--type', 'text'], { timeout: 1500, stdio: ['ignore', 'pipe', 'ignore'] }).toString() } catch { return '' } },
    writeText: t => { try { execFileSync('wl-copy', [], { input: String(t), timeout: 1500 }) } catch {} }
  },
  shell: { openExternal: u => { execFile('xdg-open', [u], () => {}) } }
};
const load = Module._load;
Module._load = function (req, ...rest) { return req === 'electron' ? electron : load.call(this, req, ...rest) };
// the Discord bot token is kept readable only by you (Linux has no Windows secure storage here)
const safeStorage = { isEncryptionAvailable: () => true, encryptString: s => Buffer.from(String(s)), decryptString: b => Buffer.from(b).toString() };
const app = { getPath: () => { fs.mkdirSync(dir, { recursive: true }); return dir } };
const handlers = {};
const ipcMain = { handle: (name, fn) => { handlers[name] = fn } };
const net = { fetch: (u, o) => fetch(u, o) };
require('./feeds.js')({ ipcMain, net, safeStorage, app, fs, path });
try { fs.chmodSync(path.join(dir, 'discord.bin'), 0o600) } catch {}

// two more the app keeps in main.js: weather per city, and song lyrics
const enc = encodeURIComponent, wx = new Map();
const getJSON = async u => { const r = await fetch(u, { headers: { 'User-Agent': 'Widgdows OS' } }); if (!r.ok) throw new Error('http ' + r.status); return r.json() };
const extra = {
  weather: async city => {
    const k = city.toLowerCase(), c = wx.get(k); if (c && Date.now() - c.at < 6e5) return c.d;
    const g = await getJSON('https://geocoding-api.open-meteo.com/v1/search?count=1&name=' + enc(city)), p = g.results && g.results[0]; if (!p) return { error: 'city' };
    const j = await getJSON(`https://api.open-meteo.com/v1/forecast?latitude=${p.latitude}&longitude=${p.longitude}&current=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=1`);
    const d = { city: p.name, temp: Math.round(j.current.temperature_2m), code: j.current.weather_code, day: j.current.is_day === 1, hi: Math.round(j.daily.temperature_2m_max[0]), lo: Math.round(j.daily.temperature_2m_min[0]) };
    wx.set(k, { at: Date.now(), d }); return d;
  },
  lyrics: async arg => {
    const [artist, title, dur] = arg.split('|');
    try { return await getJSON(`https://lrclib.net/api/get?artist_name=${enc(artist)}&track_name=${enc(title)}${dur ? '&duration=' + Math.round(+dur) : ''}`) } catch { return null }
  },
  gpu: async () => { // AMD and Intel: the kernel says how busy the GPU is; NVIDIA: the app's nvidia-smi way
    for (const c of fs.readdirSync('/sys/class/drm').filter(x => /^card\d+$/.test(x))) {
      const d = `/sys/class/drm/${c}/device/`, rd = f => { try { return fs.readFileSync(d + f, 'utf8').trim() } catch { return null } };
      const busy = rd('gpu_busy_percent'); if (busy == null) continue;
      let temp = 0; try { const h = fs.readdirSync(d + 'hwmon')[0]; temp = Math.round(+fs.readFileSync(`${d}hwmon/${h}/temp1_input`, 'utf8') / 1000) } catch {}
      let name = 'GPU'; try { name = execFileSync('lspci', ['-s', path.basename(fs.realpathSync(d)), '-mm'], { timeout: 1500 }).toString().split('"')[5] || 'GPU' } catch {}
      return { name, util: +busy, mem: Math.round((+rd('mem_info_vram_used') || 0) / 1048576), memTotal: Math.round((+rd('mem_info_vram_total') || 0) / 1048576), temp };
    }
    return handlers.feed(null, 'gpu', '');
  },
  'discord-token': async tok => handlers['discord-token'](null, tok),
  'discord-status': async () => handlers['discord-status'](null)
};
let buf = '', pending = 0, ended = false;
process.stdin.on('data', d => {
  buf += d; let i;
  while ((i = buf.indexOf('\n')) >= 0) {
    const line = buf.slice(0, i); buf = buf.slice(i + 1);
    let q; try { q = JSON.parse(line) } catch { continue }
    pending++;
    const done = data => { process.stdout.write(JSON.stringify({ id: q.id, data: data === undefined ? null : data }) + '\n'); if (--pending === 0 && ended) process.exit(0) };
    const fn = extra[q.kind];
    (fn ? fn(String(q.arg || '')) : handlers.feed(null, q.kind, q.arg)).then(done, () => done({ error: 'net' }));
  }
});
process.stdin.on('end', () => { ended = true; if (!pending) process.exit(0) });
