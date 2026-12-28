import test from 'node:test';
import assert from 'node:assert/strict';
import {pipeline} from './loop.mjs';

test('the next scout round starts alongside the designer, who immediately revisits a draft', {timeout:3000}, async () => {
  const calls = [];
  const ticket = '0003/D1';
  const state = {next:'0003', unfinished:[], inbox:[], drafts:[]};
  let finish;
  const ongoing = new Promise(resolve => {finish=resolve;});
  const pair = pipeline({
    scan:async () => structuredClone(state),
    scout:async round => {
      calls.push('round ' + round);
      if (round === '0004') {await ongoing; return;}
      state.inbox.push(ticket);
      state.next = '0004';
      return 'Send D1';
    },
    designer:async q => {
      if (q.drafts.length) {
        calls.push('revise ' + q.drafts[0]);
        state.drafts = [];
        pair.halt();
        finish();
      } else {
        calls.push('draft ' + q.inbox[0]);
        state.drafts = state.inbox;
        state.inbox = [];
      }
      return 'ok';
    },
    report:() => {}, delay:async () => {throw new Error('No sleeps on success');}
  });
  await pair.finished;
  assert.deepEqual(calls,['round 0003','round 0004','draft '+ticket,'revise '+ticket]);
});

test('an unavailable reviewer retries the same open round and leaves the designer idle', {timeout:3000}, async () => {
  const calls = [];
  const pair = pipeline({
    scan:async () => ({next:'0005',unfinished:['0004'],drafts:[],inbox:[]}),
    scout:async round => {
      calls.push(round);
      if (calls.length===1) throw new Error('quota');
      pair.halt();
      return 'Send none';
    },
    report:() => {}, designer:async () => {throw new Error('No selection');},
    delay:async ms => calls.push(ms)
  });
  await pair.finished;
  assert.deepEqual(calls,['0004',600000,'0004']);
});
