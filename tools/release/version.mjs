import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync, appendFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const file = 'pubspec.yaml';
const line = /^version: (\d+\.\d+\.\d+\+\d+)\r?$/m;
const stable = /^v(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/;
const git = (...args) => execFileSync('git', args, {encoding: 'utf8'}).trim();

function parse(value) {
  const [name, code] = value.split('+');
  if (!stable.test('v' + name) || !/^[1-9]\d*$/.test(code) ||
      Number(code) > 2100000000 || !name.split('.').map(Number).every(Number.isSafeInteger)) {
    throw Error('Invalid release version: ' + value);
  }
  return {name, code: Number(code)};
}

export function bump(value, mode) {
  const {name, code} = parse(value);
  const index = ['major', 'minor', 'patch'].indexOf(mode);
  if (index < 0) throw Error('Unknown bump');
  const parts = name.split('.').map(Number);
  parts[index]++;
  parts.fill(0, index + 1);
  const next = parts.join('.') + '+' + (code + 1);
  parse(next);
  return next;
}

export function checkRelease(value, tag, previous) {
  const {name, code} = parse(value);
  const prior = parse(previous);
  if (tag !== 'v' + name || code <= prior.code ||
      !['major', 'minor', 'patch'].some(mode => bump(previous, mode).split('+')[0] === name)) {
    throw Error('Expected a matching stable tag, one SemVer bump and a higher versionCode');
  }
}

function version(text) {
  const value = text.match(line)?.[1];
  if (!value) throw Error('Missing version in pubspec.yaml');
  parse(value);
  return value;
}

function main() {
  const [command, arg] = process.argv.slice(2);
  const source = readFileSync(file, 'utf8');
  const current = version(source);
  if (command === 'apply') {
    parse(arg);
    if (current !== arg) writeFileSync(file, source.replace(line, 'version: ' + arg));
    return;
  }
  if (command !== 'plan') throw Error('Use plan or apply');
  const mode = process.env.GITHUB_EVENT_NAME === 'push' ? 'tag' : arg;
  const publish = mode !== 'test';
  const automatic = publish && mode !== 'tag';
  const value = automatic ? bump(current, mode) : current;
  const {name, code} = parse(value);
  const tag = 'v' + name;
  if (publish) {
    const branch = process.env.DEFAULT_BRANCH;
    const ref = process.env.GITHUB_REF;
    if (ref !== (automatic ? 'refs/heads/' + branch : 'refs/tags/' + tag)) {
      throw Error('Release requires the default branch or a matching version tag');
    }
    if (git('rev-parse', 'HEAD') !== git('rev-parse', 'origin/' + branch)) {
      throw Error('Release must point to the current default branch tip');
    }
    const tags = git('tag', '--sort=-version:refname', '--list', 'v*')
      .split('\n').filter(t => stable.test(t));
    if (automatic && tags.includes(tag)) throw Error('Tag already exists');
    const prior = tags.find(t => t !== tag);
    // The fork shipped 2.4.1 locally before it had GitHub tags.
    const base = prior ?? '5e1344920a9fb010b770352e98638ab11f997b87';
    const previous = version(git('show', base + ':' + file));
    if (prior && prior !== 'v' + parse(previous).name) throw Error('Previous tag mismatch');
    checkRelease(value, tag, previous);
    git('merge-base', '--is-ancestor', base, 'HEAD');
    const changes = git('log', '--no-merges', '--format=- %s (%h)', base + '..HEAD');
    writeFileSync('release-notes.md', '## 更新记录\n\n' + (changes || '- 版本更新') + '\n');
  }
  const outputs = {value, name, code, tag, publish, automatic};
  for (const [key, val] of Object.entries(outputs)) {
    appendFileSync(process.env.GITHUB_OUTPUT, key + '=' + val + '\n');
  }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) main();
