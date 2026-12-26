// SPDX-License-Identifier: GPL-2.0-or-later
// Opens the Web build in Chrome, without a window, and sees whether the game
// comes up:
//
//   node packaging/try-web.mjs FOLDER PICTURE [CHROME]
//
// FOLDER holds the unpacked build. PICTURE is the PNG file that gets what the
// page shows at the end. The run fails if the game does not start within two
// minutes, if it says that something is wrong, or if the page stays of one
// colour. It needs Node 22 or newer and nothing else.
import { spawn } from 'node:child_process';
import { createReadStream, existsSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { extname, join, normalize, resolve, sep } from 'node:path';

const START_SECONDS = 120;
const LOOK_SECONDS = 8;
const TYPES = {
  '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm',
  '.png': 'image/png', '.svg': 'image/svg+xml', '.pck': 'application/octet-stream',
};

const [folder, picture, chrome = 'google-chrome'] = process.argv.slice(2);
if (!folder || !picture) {
  console.error('Usage: node try-web.mjs FOLDER PICTURE [CHROME]');
  process.exit(2);
}
const pause = (ms) => new Promise((done) => setTimeout(done, ms));

// A plain static host, as docs/building.md asks for.
const root = resolve(folder);
const server = createServer((request, answer) => {
  const path = decodeURIComponent(new URL(request.url, 'http://localhost').pathname);
  const file = normalize(join(root, path.endsWith('/') ? path + 'index.html' : path));
  if (!file.startsWith(root + sep) || !existsSync(file)) {
    answer.writeHead(404).end();
    return;
  }
  answer.writeHead(200, { 'Content-Type': TYPES[extname(file)] ?? 'application/octet-stream' });
  createReadStream(file).pipe(answer);
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const address = `http://127.0.0.1:${server.address().port}/index.html`;

const profile = mkdtempSync(join(tmpdir(), 'try-web-'));
const browser = spawn(chrome, [
  '--headless=new', '--no-sandbox', '--no-first-run', '--disable-extensions',
  '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--mute-audio',
  '--autoplay-policy=no-user-gesture-required', '--window-size=1280,720',
  '--remote-debugging-port=0', `--user-data-dir=${profile}`, 'about:blank',
], { stdio: ['ignore', 'ignore', 'pipe'] });

const problems = [];
let socket;
let failed = true;
try {
  // Chrome says on which port it listens.
  const endpoint = await new Promise((done, fail) => {
    let said = '';
    browser.on('error', fail);
    browser.on('exit', () => fail(new Error('Chrome did not start:\n' + said)));
    browser.stderr.on('data', (data) => {
      said += data;
      const found = said.match(/DevTools listening on ws:\/\/([^/]+)\//);
      if (found) done(found[1]);
    });
  });
  const pages = await (await fetch(`http://${endpoint}/json/list`)).json();
  socket = new WebSocket(pages.find((page) => page.type === 'page').webSocketDebuggerUrl);
  await new Promise((done, fail) => { socket.onopen = done; socket.onerror = fail; });

  let last = 0;
  const waiting = new Map();
  const ask = (method, params = {}) => new Promise((done) => {
    waiting.set(++last, done);
    socket.send(JSON.stringify({ id: last, method, params }));
  });
  socket.onmessage = (event) => {
    const message = JSON.parse(event.data);
    if (message.id) {
      waiting.get(message.id)?.(message.result ?? {});
      waiting.delete(message.id);
    } else if (message.method === 'Runtime.consoleAPICalled') {
      const text = message.params.args.map((part) => part.value ?? part.description).join(' ');
      console.log(`[${message.params.type}] ${text}`);
      if (/\bERROR:/.test(text)) problems.push(text);
    } else if (message.method === 'Runtime.exceptionThrown') {
      const details = message.params.exceptionDetails;
      problems.push(details.exception?.description ?? details.text);
    }
  };
  const evaluate = async (expression) =>
    (await ask('Runtime.evaluate', { expression, awaitPromise: true })).result?.value;

  await ask('Runtime.enable');
  await ask('Page.enable');
  await ask('Page.navigate', { url: address });

  // The page of the engine takes its loading bar away when the game runs, and
  // writes into a notice if it cannot.
  let state = '';
  for (let waited = 0; waited < START_SECONDS && state !== 'running'; waited++) {
    await pause(1000);
    state = await evaluate(`(() => {
      const notice = document.getElementById('status-notice');
      if (notice && notice.textContent.trim()) return 'notice: ' + notice.textContent.trim();
      const canvas = document.getElementById('canvas');
      return canvas && !document.getElementById('status') ? 'running' : 'loading';
    })()`) ?? '';
    if (state.startsWith('notice: ')) break;
  }
  if (state === 'running') {
    await pause(LOOK_SECONDS * 1000);
    const shot = (await ask('Page.captureScreenshot', { format: 'png' })).data;
    writeFileSync(picture, Buffer.from(shot, 'base64'));
    // How many different colours the picture has, on a coarse grid.
    const colours = await evaluate(`(async () => {
      const image = await createImageBitmap(await (await fetch('data:image/png;base64,${shot}')).blob());
      const canvas = new OffscreenCanvas(image.width, image.height);
      const paper = canvas.getContext('2d');
      paper.drawImage(image, 0, 0);
      const seen = new Set();
      for (let x = 0; x < image.width; x += 10)
        for (let y = 0; y < image.height; y += 10)
          seen.add(paper.getImageData(x, y, 1, 1).data.join());
      return seen.size;
    })()`);
    console.log(`The game runs; its picture has ${colours} colours.`);
    if (!(colours >= 8)) problems.push('The page shows next to nothing.');
  } else {
    problems.push(state.startsWith('notice: ') ? `The page says: ${state.slice(8)}`
      : `The game did not start within ${START_SECONDS} seconds.`);
  }
  failed = problems.length > 0;
} catch (error) {
  problems.push(String(error?.stack ?? error));
} finally {
  socket?.close();
  browser.removeAllListeners('exit');
  browser.kill();
  server.close();
  server.closeAllConnections();
  await pause(1000);
  try {
    rmSync(profile, { recursive: true, force: true });
  } catch {
    // Chrome may still hold a file of its profile; it is a temporary folder.
  }
}
for (const problem of problems) console.error(`PROBLEM ${problem}`);
process.exit(failed ? 1 : 0);
