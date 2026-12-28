import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, unlink, rmdir } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { packet } from './review.mjs';
import { queue } from './queue.mjs';

test('a live runner rechecks open work and caches only fully settled cuts', async t => {
  const base = await mkdtemp(join(tmpdir(), 'housecat-queue-test-'));
  const dir = join(base, '0001');
  await mkdir(dir);
  const files = new Set();
  t.after(async () => {
    for (const f of files) await unlink(f);
    await rmdir(dir);
    await rmdir(base);
  });
  async function save(name, text) {
    const path = join(dir, name);
    await writeFile(path, text);
    files.add(path);
  }
  const completed = new Map();
  const scan = () => queue(base, completed);
  assert.deepEqual((await scan()).unfinished, ['0001']);
  assert.equal(completed.size, 0);

  const cards = 'H1 H2 H3 U1 U2 U3 D1 D2 D3'.split(' ').map(id => ({id, title: id, pitch: 'Test'}));
  await save('pitches.json', JSON.stringify(cards));
  const { digest } = await packet(dir);
  const ranked = cards.map(({id}, i) => ({id, score: 10 - i, reason: 'Test'}));
  await save('cut.md', 'Send H1 H2');
  await save('gemini.json', JSON.stringify({model: 'gemini-4-neon-high', digest, ranked}));
  await assert.rejects(scan(), /missing/);
  assert.equal(completed.size, 0);
  await save('claude.json', JSON.stringify({model: 'claude-opus-test', digest, ranked}));
  await save('H1.md', '# First\nStage: Ready');
  assert.deepEqual((await scan()).inbox, ['0001/H2']);
  assert.equal(completed.size, 0);
  await save('H2.md', '# Second\nStage: Draft');
  assert.deepEqual((await scan()).drafts, ['0001/H2']);
  assert.equal(completed.size, 0);
  await save('H2.md', '# Second\nStage: Parked');
  const settled = await scan();
  assert.equal(settled.ready, 1);
  assert.equal(settled.parked, 1);
  assert.equal(completed.size, 1);

  await save('cut.md', 'invalid');
  assert.deepEqual(await scan(), settled);
  await assert.rejects(queue(base), /Invalid handoff/);
  await save('cut.md', 'Send none');
  completed.clear();
  assert.equal((await scan()).ready, 0);
  assert.equal(completed.size, 1);
});
