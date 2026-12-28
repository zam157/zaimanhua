import {test} from 'node:test';
import assert from 'node:assert/strict';
import {bump, checkRelease} from './version.mjs';

test('stable releases reset lower components and increment Android build number', () => {
  for (const [mode, name] of [['patch','2.4.2'], ['minor','2.5.0'], ['major','3.0.0']]) {
    const next = bump('2.4.1+24100', mode);
    assert.equal(next, name + '+24101');
    checkRelease(next, 'v' + name, '2.4.1+24100');
  }
  assert.equal(bump('2.4.9+24109', 'patch'), '2.4.10+24110');
});

test('reject repeated, malformed, skipped or inconsistent releases', () => {
  for (const [value, tag] of [
    ['2.4.1+24101', 'v2.4.1'], ['2.4.2+24100', 'v2.4.2'],
    ['2.4.2+24101', 'v2.4.3'], ['2.4.2+24101', 'v2.4.2-beta'],
    ['2.04.2+24101', 'v2.04.2'], ['2.5.1+24101', 'v2.5.1'],
  ]) assert.throws(() => checkRelease(value, tag, '2.4.1+24100'));
  assert.throws(() => bump('2.4.1+2100000000', 'patch'));
  assert.throws(() => bump('2.4.1+24100', 'oops'));
});
