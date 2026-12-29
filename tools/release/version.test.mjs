import {test} from 'node:test';
import assert from 'node:assert/strict';
import {betaVersion, bump, checkRelease} from './version.mjs';

test('beta APKs can be replaced by the original stable APK', () => {
  const base = '2.6.0+24102';
  for (const n of [1, 2, 11]) {
    const name = '2.7.0-beta.' + n;
    assert.equal(betaVersion(base, 'v' + name, base), name + '+24102');
  }
  for (const tag of ['v2.6.0-beta.1', 'v2.7.0-beta.0', 'v2.7.0-beta.01', 'v2.7.0']) {
    assert.throws(() => betaVersion(base, tag, base));
  }
  assert.throws(() => betaVersion('2.6.0+24103', 'v2.7.0-beta.1', base));
  assert.equal(bump(base, 'minor'), '2.7.0+24103');
});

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
