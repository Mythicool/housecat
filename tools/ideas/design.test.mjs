import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdir, mkdtemp, readFile, readdir, rmdir, unlink, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { design } from './design.mjs';
import { packet } from './review.mjs';
import { queue } from './queue.mjs';

test('only validated drafts reach disk and a new pass resolves them without changing the votes', async t => {
  const project = await mkdtemp(join(tmpdir(), 'housecat-design-'));
  const docs = join(project,'docs');
  const base = join(docs,'ideas');
  const root = join(base,'rounds');
  const dir = join(root,'0001');
  await mkdir(dir, {recursive:true});
  const game = join(project,'game');
  const src = join(game,'src');
  const core = join(src,'core');
  await mkdir(core,{recursive:true});
  t.after(async () => {
    for (const d of [dir,root,base,docs,core,src,game,project]) {
      for (const name of await readdir(d)) await unlink(join(d,name));
      await rmdir(d);
    }
  });
  const board = join(base,'README.md');
  await writeFile(board, '# Board');
  await writeFile(join(base,'LOOPS.md'), 'Workflow');
  await writeFile(join(docs,'DESIGN.md'), 'Source');
  const cards = 'H1 H2 H3 U1 U2 U3 D1 D2 D3'.split(' ').map(id => ({id,title:'Design '+id,pitch:'Test.'}));
  await writeFile(join(dir,'pitches.json'), JSON.stringify(cards));
  const {digest} = await packet(dir);
  const ranked = cards.map(({id},i) => ({id,score:10-i,reason:'Test.'}));
  for (const [name,model] of [['gemini','gemini-4-neon-high'],['claude','claude-opus-test']]) {
    await writeFile(join(dir,name+'.json'), JSON.stringify({model,digest,ranked}));
  }
  await writeFile(join(dir,'cut.md'), 'Send H1 H2');
  const controls = join(core,'controls.gd');
  await writeFile(controls, '"jump": [["Space"], [], []],');
  const state = await queue(root);
  const result = {
    key:'0001/H1', stage:'Draft', summary:'Try the toy.', moment:'A toy appears.', play:'Prototype play. '.repeat(28),
    revision:'Show the toy before the jump.', recovery:'Jump again.', prototype:'One toy and one jump.', lesson:'Check timing.'
  };
  const answer = (prompt,schema) => {
    assert.match(prompt,/Space/);
    assert.ok(schema.required.includes('revision'));
    return '```json\n'+JSON.stringify(result)+'\n```';
  };
  const invalid = async change => {
    const saved = structuredClone(result);
    Object.assign(result, change);
    await assert.rejects(design(state,answer,root));
    Object.assign(result,saved);
    assert.equal(await readFile(board,'utf8'),'# Board');
    assert.equal((await readdir(dir)).length,4);
  };
  await invalid({key:'../H2'});
  await invalid({stage:'Ready'});
  await invalid({play:result.play+'[link](bad)'});
  await design(state,answer,root);
  const next = await queue(root);
  assert.deepEqual(next.drafts,['0001/H1']);
  assert.match(await readFile(join(dir,'H1.md'),'utf8'),/^# Design H1\nStage: Draft/);
  result.stage='Ready';
  await design(next,answer,root);
  result.key='0001/H2';
  result.stage='Draft';
  await design(await queue(root),answer,root);
  result.stage='Parked';
  await design(await queue(root),answer,root);
  const completed = await queue(root);
  assert.equal(completed.ready,1);
  assert.equal(completed.parked,1);
  assert.equal(await design(completed,() => assert.fail('idle should not call a model'),root),'');
  assert.match(await readFile(board,'utf8'),/10 \/ 10 \| Ready for prototype/);
});
