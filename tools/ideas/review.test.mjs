import { test } from 'node:test';
import assert from 'node:assert/strict';
import { validate, ballot, eligible } from './review.mjs';
import { handoff } from './queue.mjs';

const cards = 'H1 H2 H3 U1 U2 U3 D1 D2 D3'.split(' ').map(id => ({
  id, title: 'Title', pitch: 'Play with the cat.', localNotes: 'private'
}));
const rows = cards.map(({id}, i) => ({ id, score: 10 - i, reason: 'Good choice.' }));

test('only the public fields of the nine pitches are submitted', () => {
  assert.deepEqual(Object.keys(validate(cards)[0]), ['id', 'title', 'pitch']);
  assert.throws(() => validate(cards.slice(1)));
  assert.throws(() => validate([...cards.slice(0, -1), cards[0]]));
  assert.throws(() => validate([{...cards[0], pitch: 'Read https://example.org'}, ...cards.slice(1)]));
});

test('an incomplete, duplicated, foreign or out-of-range vote cannot pass', () => {
  assert.throws(() => ballot({ranked: rows.slice(1)}, cards));
  for (const bad of [{id:'H2'}, {id:'Z1'}, {score:11}, {score:'9'}, {reason:''}]) {
    assert.throws(() => ballot({ranked: [{...rows[0], ...bad}, ...rows.slice(1)]}, cards));
  }
  assert.deepEqual(ballot({ranked: [...rows].reverse()}, cards), rows);
});

test('both top-four positions and two strong scores are required', () => {
  const other = rows.map((r,i) => ({...r, id: rows[(i + 2) % 9].id}));
  assert.deepEqual(eligible(rows, other).map(x => x.id), ['H3', 'U1']);
  assert.deepEqual(eligible(rows, other.map(r => ({...r, score: 6}))), []);
  assert.deepEqual(eligible(rows, [...rows].reverse()), []);
  assert.deepEqual(eligible(rows, []), []);
});

test('the scout can pass, decline, or withhold ideas but cannot add others', () => {
  const picks = eligible(rows, rows);
  assert.deepEqual(handoff('Send none', []), []);
  assert.deepEqual(handoff('Send H2 H1', picks), ['H2', 'H1']);
  assert.deepEqual(handoff('Send H1', picks), ['H1']);
  for (const line of ['Send H2 H2', 'Send H1 H2 H3', 'Send D3', 'Send', 'Send ../']) {
    assert.throws(() => handoff(line, picks));
  }
});
