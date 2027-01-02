// What the page does with a report from SyncBloom: when Stremio and the trackers (animeo) hear it. With a pretend Stremio, no window.
// Use: node tests/watched.mjs [watched.js]     Without a file it takes the one in patches/0010. About 2 seconds.
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

const patch = () => readFileSync(new URL('../patches/0010-watched-in-syncbloom.patch', import.meta.url), 'utf8')
    .split(/^diff --git /m).find((part) => part.startsWith('a/src/app/ipc/watched.js '))
    .split('\n').filter((line) => line.startsWith('+') && !line.startsWith('+++')).map((line) => line.slice(1)).join('\n');
const code = process.argv[2] ? readFileSync(process.argv[2], 'utf8') : patch();

let bad = 0;
const ok = (what, got, want) => {
    const right = JSON.stringify(got) === JSON.stringify(want);
    console.log(right ? 'ok   ' : 'WRONG', what, right ? '' : `got ${JSON.stringify(got)}, expected ${JSON.stringify(want)}`);
    if (!right) bad += 1;
};

const open = () => {
    const page = { asked: [], sent: [], tracker: true, answers: [] };
    const addon = (name, resource, official) => ({
        transportUrl: `https://${name}.example/manifest.json`, flags: { official },
        manifest: { name, resources: [resource], types: ['series'], idPrefixes: ['tt'] },
    });
    const addons = [addon('meta', 'meta', true), addon('subs', 'subtitles', true), addon('tracker', 'subtitles', false)];
    const store = {};
    let player = {};
    const core = {
        getState: async (name) => (name === 'ctx' ? { profile: { addons } } : player),
        dispatch: async ({ action, args }) => {
            if (action === 'Load') {
                const { metaRequest, streamRequest } = args.args;
                player = { selected: { metaRequest, streamRequest }, metaItem: { type: 'Ready' }, libraryItem: { state: {} } };
            } else if (action === 'Unload') player = {};
            else page.sent.push([args.action, args.args?.time]);
        },
    };
    const window = { core, ipc: { postMessage: (text) => page.answers.push(JSON.parse(text).args[1][1]) } };
    page.location = { hash: '#/' };
    vm.runInNewContext(code, {
        window, location: page.location, URL, AbortSignal, setTimeout, console: { error() {} },
        localStorage: { getItem: (name) => store[name] ?? null, setItem: (name, value) => { store[name] = value; } },
        fetch: async (address) => {
            if (address.startsWith('https://meta.')) {
                return { ok: true, json: async () => ({ meta: { videos: [{ id: 'tt1:1:1' }, { id: 'tt1:1:2' }] } }) };
            }
            page.asked.push(decodeURIComponent(address.split('/').pop()));
            if (address.startsWith('https://subs.')) page.asked.push('OFFICIAL');
            return { ok: page.tracker, status: 500, json: async () => ({ subtitles: [] }) };
        },
    });
    let count = 0;
    page.tell = (video, time, finished = false, id = `r${count += 1}`) => window.strembloomWatched({
        id, type: 'series', meta: 'tt1', video, link: `http://127.0.0.1:11470/${'a'.repeat(40)}/0`,
        time: time * 1000, duration: 1440000, played: 5000, finished,
    });
    return page;
};

let page = open();
ok('the start is accepted', await page.tell('tt1:1:1', 5), 'ok');
ok('Stremio gets the time, so it is in Continue Watching', page.sent, [['Seek', 0], ['TimeChanged', 0], ['TimeChanged', 5000]]);
ok('trackers hear the start', page.asked, ['tt1:1:1.json']);
await page.tell('tt1:1:1', 185); await page.tell('tt1:1:1', 365);
ok('not again while it plays on', page.asked.length, 1);
await page.tell('tt1:1:1', 1300, true);
ok('again when it is finished', page.asked, ['tt1:1:1.json', 'tt1:1:1.json']);
ok('and Stremio hears the end', page.sent.at(-1)[0], 'Ended');
await page.tell('tt1:1:2', 5);
ok('the next episode at its own start', page.asked.at(-1), 'tt1:1:2.json');

page = open();
await page.tell('tt1:1:1', 5); await page.tell('tt1:1:1', 185); await page.tell('tt1:1:1', 5);
ok('opened again from the start: told again, like in Stremio itself', page.asked.length, 2);

page = open(); page.tracker = false;
ok('the tracker does not answer: later', await page.tell('tt1:1:1', 5), 'later');
page.tracker = true;
ok('and then it is told again', [await page.tell('tt1:1:1', 65), page.asked.length], ['ok', 2]);

page = open(); page.location.hash = '#/player/x';
ok('a video plays in Stremio itself: later, nothing is touched', [await page.tell('tt1:1:1', 5), page.sent.length, page.asked.length], ['later', 0, 0]);

page = open();
ok('an episode that does not exist: no, nothing is touched', [await page.tell('tt1:9:9', 5), page.sent.length, page.asked.length], ['no', 0, 0]);

page = open();
await page.tell('tt1:1:1', 1300, true, 'same'); const sent = page.sent.length;
await page.tell('tt1:1:1', 1300, true, 'same');
ok('the same end twice counts once in Stremio', page.sent.length, sent);

console.log(bad ? 'RESULT WRONG' : 'RESULT all right');
process.exit(bad ? 1 : 0);
