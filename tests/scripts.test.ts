import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-adonisjs.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled.
 * An AdonisJS project has .ddev/config.adonisjs.yaml and says which starter kit it has in .ddev/adonisjs-kit.
 */
function project(kind: 'hypermedia' | 'react' | 'drupal') {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'adonisjs-plugin-'));
  const dir = path.join(root, 'dev', 'app1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.mkdirSync(path.join(dir, 'site', 'build'), { recursive: true });
  if (kind === 'drupal') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), 'name: app1\ntype: drupal11\ndocroot: web\n');
  } else {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), 'name: app1\ntype: generic\ndocroot: ""\n');
    fs.writeFileSync(path.join(dir, '.ddev', 'config.adonisjs.yaml'), 'web_extra_daemons: []\n');
    fs.writeFileSync(path.join(dir, '.ddev', 'adonisjs-kit'), `${kind}\n`);
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'app1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  fs.mkdirSync(path.join(scripts, 'plugins', 'adonisjs'), { recursive: true });
  for (const f of ['testing/site.feature', 'scripts/node/adonisjs-test-app.cts']) {
    fs.copyFileSync(path.join(PKG, f), path.join(scripts, 'plugins', 'adonisjs', path.basename(f)));
  }
  return { root, dir, scripts };
}

/** Run bash with the plugin's functions sourced and `ddev` replaced by a recorder. */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = 'ddev() { echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ; return 0 ; }';
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\nADONISJS_TEST_APP="\${WORKSPACE_SCRIPTS}/plugins/adonisjs/adonisjs-test-app.cts"\n${script}`],
    { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts are two, by email, with the workspace password', () => {
  const r = bash('set_adonisjs_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; f="user_${u}_fullname" ; echo "${!n}|${!m}|${!p}|${!f}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  assert.deepStrictEqual(r.stdout.trim().split('\n'), [
    'administrator|administrator@example.com|dD.123123ddd|Administrator',
    'editor|editor@example.com|dD.123123ddd|Editor',
  ]);
});

test('the accounts are written and removed by the step pack\'s seeder, where the app runs', () => {
  const p = project('hypermedia');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'app1', DDEV_LOG: log };
  let r = bash('set_adonisjs_users ; add_adonisjs_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  let written = fs.readFileSync(log, 'utf8');
  assert.match(written, /^ddev exec -d \/var\/www\/html\/site\/build WEBSHIP_ACCOUNTS='\[\{"email":"administrator@example\.com","fullName":"Administrator"\},\{"email":"editor@example\.com","fullName":"Editor"\}\]' ACCOUNT_PASSWORD='dD\.123123ddd' node ace db:seed --files=\.\/database\/seeders\/webship_accounts_seeder\.js$/m);
  fs.writeFileSync(log, '');
  r = bash('set_adonisjs_users ; cancel_adonisjs_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  written = fs.readFileSync(log, 'utf8');
  assert.match(written, /WEBSHIP_ACCOUNTS_REMOVE=1 node ace db:seed --files=\.\/database\/seeders\/webship_accounts_seeder\.js$/m);
  assert.doesNotMatch(written, /ACCOUNT_PASSWORD/, 'removing needs no password');
});

test('on the development server the accounts are written from the source, with its own seeder', () => {
  const p = project('hypermedia');
  fs.writeFileSync(path.join(p.dir, '.ddev', 'adonisjs-mode'), 'development\n');
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_adonisjs_users ; add_adonisjs_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'app1', DDEV_LOG: log });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /^ddev exec -d \/var\/www\/html\/site .*--files=\.\/database\/seeders\/webship_accounts_seeder\.ts$/m);
});

test('a tool asked about a project that is not an AdonisJS app says so', () => {
  const p = project('drupal');
  const r = bash('add_adonisjs_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'app1' });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /dev\/app1 is not an AdonisJS project/);
});

test('the testing hook wires the pack, the tags, the session settings and the users registry, once', () => {
  const p = project('hypermedia');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'app1' };
  let r = bash(`testing_configure_adonisjs ${p.dir}`, env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/adonisjs-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/adonisjs-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail and not @development and not @browser-drawn',/, 'a kit rendered on the server leaves out the scenarios of pages drawn in the browser');
  assert.match(cucumber, /session: \{ loginPath: '\/login', logoutPath: '\/logout', homePath: '\/dashboard', cookieName: 'adonis-session' \},/);
  assert.match(cucumber, /administrator: \{ username: process\.env\.ADONISJS_ADMINISTRATOR_USERNAME \|\| 'administrator@example\.com', password: process\.env\.ADONISJS_ADMINISTRATOR_PASSWORD \|\| 'dD\.123123ddd', name: process\.env\.ADONISJS_ADMINISTRATOR_NAME \|\| 'Administrator' \},/);
  assert.match(cucumber, /editor: \{ username: process\.env\.ADONISJS_EDITOR_USERNAME \|\| 'editor@example\.com'/);
  const loaded = spawnSync(process.execPath, ['-e', `const c = require(${JSON.stringify(path.join(p.dir, 'cucumber.js'))}).default; if (!c.worldParameters.users.editor || c.worldParameters.session.homePath !== '/dashboard') process.exit(1);`], { encoding: 'utf8' });
  assert.strictEqual(loaded.status, 0, `cucumber.js loads: ${loaded.stderr}`);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8'), fs.readFileSync(path.join(PKG, 'testing', 'site.feature'), 'utf8'), 'the first feature');
  assert.match(r.stdout, /no production build yet/);
  const loadedJs = spawnSync(process.execPath, ['-e', `const c = require(${JSON.stringify(path.join(p.dir, 'cucumber.js'))}).default; const j = c.worldParameters.javascript; if (j.mode !== 'warn' || !new RegExp(j.ignore).test('/favicon.ico')) process.exit(1);`], { encoding: 'utf8' });
  assert.strictEqual(loadedJs.status, 0, `a scaffold without a javascript line gets one that ignores the favicon line: ${loadedJs.stderr}`);
  // A second run adds nothing.
  r = bash(`testing_configure_adonisjs ${p.dir}`, env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'a second run changes nothing');
  assert.doesNotMatch(r.stdout, /package\.json:|cucumber\.js:|site\.feature:/);
});

test('the testing hook leaves out the scenarios of pages rendered on the server for a single-page kit, and ignores the favicon line', () => {
  const p = project('react');
  fs.writeFileSync(path.join(p.dir, 'cucumber.js'), SCAFFOLD.replace("      launchUrl:", "      javascript: { mode: 'warn', levels: ['error'] },\n      launchUrl:"));
  const r = bash(`testing_configure_adonisjs ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'app1' });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /and not @server-rendered',/);
  assert.match(cucumber, /javascript: \{ ignore: 'favicon\\\\\.ico', mode: 'warn'/);
  const loaded = spawnSync(process.execPath, ['-e', `const c = require(${JSON.stringify(path.join(p.dir, 'cucumber.js'))}).default; if (!new RegExp(c.worldParameters.javascript.ignore).test('/favicon.ico')) process.exit(1);`], { encoding: 'utf8' });
  assert.strictEqual(loaded.status, 0, `the ignore line is a pattern that matches: ${loaded.stderr}`);
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const before = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  const r = bash(`testing_configure_adonisjs ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'app1' });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), before);
  assert.strictEqual(r.stdout, '');
});

/** Run the plugin's test app script in a folder of its own. */
function testApp() {
  const app = fs.mkdtempSync(path.join(os.tmpdir(), 'adonisjs-test-app-'));
  fs.copyFileSync(path.join(PKG, 'scripts', 'node', 'adonisjs-test-app.cts'), path.join(app, '.webship-test-app.cts'));
  return { app, run: (args: string[]) => spawnSync(process.execPath, ['.webship-test-app.cts', ...args], { cwd: app, encoding: 'utf8' }) };
}

test('the test app script adds the step pack\'s route and seeder to an app the installer made, once', () => {
  const t = testApp();
  fs.mkdirSync(path.join(t.app, 'start'), { recursive: true });
  fs.writeFileSync(path.join(t.app, 'start', 'routes.ts'), "import router from '@adonisjs/core/services/router'\n");
  let r = t.run(['files', '.']);
  assert.strictEqual(r.status, 0, r.stderr);
  const routes = fs.readFileSync(path.join(t.app, 'start', 'routes.ts'), 'utf8');
  assert.match(routes, /router\.get\('failing', \(\) => \{\n  throw new Error\(/);
  assert.match(fs.readFileSync(path.join(t.app, 'database', 'seeders', 'webship_accounts_seeder.ts'), 'utf8'), /User\.updateOrCreate\(\{ email \}/);
  r = t.run(['files', '.']);
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(t.app, 'start', 'routes.ts'), 'utf8'), routes, 'the route is added once');
});

test('the test app script refuses a folder that is not an app, and lists no account before a build', () => {
  const t = testApp();
  let r = t.run(['files', '.']);
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stderr, /not an app the official installer made/);
  r = t.run(['accounts', 'list']);
  assert.strictEqual(r.status, 0, r.stderr);
  assert.match(r.stdout, /no database yet/);
  r = t.run(['nothing']);
  assert.strictEqual(r.status, 2);
});

test('the route and the seeder are the step pack\'s own files', () => {
  const src = fs.readFileSync(path.join(PKG, 'scripts', 'node', 'adonisjs-test-app.cts'), 'utf8');
  assert.match(src, /The same files as site\/ of the step pack/);
  assert.doesNotMatch(src, /password: ['"][^'"]/, 'no password is written into the seeder');
});
