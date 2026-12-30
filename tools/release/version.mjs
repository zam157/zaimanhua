import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync, appendFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const file = 'pubspec.yaml';
const line = /^version: (\d+\.\d+\.\d+\+\d+)\r?$/m;
const stable = /^v(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/;
const beta = /^v(\d+\.\d+\.\d+)-beta\.([1-9]\d*)$/;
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

export function betaVersion(current, tag, previous) {
  const match = beta.exec(tag);
  const target = bump(previous, 'minor').split('+')[0];
  if (!match || match[1] !== target || current !== previous) {
    throw Error('Expected a next-minor beta based on the latest stable version');
  }
  return tag.slice(1) + '+' + parse(previous).code;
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
    if (arg.includes('-beta.')) {
      if (arg !== betaVersion(current, 'v' + arg.split('+')[0], current)) {
        throw Error('Beta must reuse the stable Android versionCode');
      }
    } else {
      parse(arg);
    }
    if (current !== arg) writeFileSync(file, source.replace(line, 'version: ' + arg));
    return;
  }
  if (command !== 'plan') throw Error('Use plan or apply');
  const mode = process.env.GITHUB_EVENT_NAME === 'push' ? 'tag' : arg;
  const ref = process.env.GITHUB_REF;
  const refTag = ref?.replace(/^refs\/tags\//, '');
  const prerelease = mode === 'tag' && ref?.startsWith('refs/tags/') && beta.test(refTag);
  const publish = mode !== 'test';
  const automatic = publish && mode !== 'tag';
  let value = automatic ? bump(current, mode) : current;
  const {code} = parse(value);
  if (prerelease) {
    const base = git('tag', '--sort=-version:refname', '--list', 'v*')
      .split('\n').find(t => stable.test(t));
    if (base !== 'v' + parse(current).name) throw Error('Stale beta base');
    git('merge-base', '--is-ancestor', base, 'HEAD');
    if (git('rev-parse', 'HEAD') !== git('rev-parse', 'origin/feat/material-ui-redesign')) {
      throw Error('Beta must point to the UI redesign branch tip');
    }
    value = betaVersion(current, refTag, version(git('show', base + ':' + file)));
    const url = 'https://github.com/zam157/zaimanhua/releases/download/' + base;
    writeFileSync('release-notes.md', [
      '## Material 3 界面公测',
      '本版重做导航、首页、搜索、书架、详情、评论和阅读器，支持明暗主题与宽屏布局。欢迎反馈机型、窗口尺寸和复现步骤。',
      '## 安装与回退',
      'Beta 与正式版共用本地数据。请先备份重要数据，回退不会撤销试用期间的设置或云端同步。',
      '- Android ARM64 下载下方 APK 覆盖安装。回退时直接安装 [' + base + ' 正式版 APK](' + url + '/ZAI-X-android.apk)，无需卸载。两版使用相同签名和版本码 ' + code + '。如系统拒绝安装，请保留数据并反馈。',
      '- Windows x64 退出程序，运行下方的 Setup.exe。回退时退出 Beta，前往 [' + base + ' 正式版](https://github.com/zam157/zaimanhua/releases/tag/' + base + ') 重新安装。如果该版仅提供 ZIP，先卸载 Beta，再解压运行正式版。',
      '应用内检查更新只跟踪正式版，后续 Beta 请从 GitHub Releases 手动下载。',
    ].join('\n\n') + '\n');
  }
  const name = value.split('+')[0];
  const tag = 'v' + name;
  if (publish && !prerelease) {
    const branch = process.env.DEFAULT_BRANCH;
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
  const outputs = {value, name, code, tag, publish, automatic, prerelease};
  for (const [key, val] of Object.entries(outputs)) {
    appendFileSync(process.env.GITHUB_OUTPUT, key + '=' + val + '\n');
  }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) main();
