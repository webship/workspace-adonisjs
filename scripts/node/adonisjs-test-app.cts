// The test app of the AdonisJS plugin: the one route of the step pack's own (/failing, a page that
// fails, for the 500 page) and the seeder that writes the accounts, added to an app the official
// installer made from a starter kit; and the accounts the app holds.
//
// The same files as site/ of the step pack (github.com/webship/adonisjs-steps); change them there first.
//
//   node adonisjs-test-app.cts files <app folder>   add the route and the seeder to the app, once
//   node adonisjs-test-app.cts accounts list        the accounts of the app (email and name), from its
//                                                  database (tmp/db.sqlite3 of the folder this runs in)
//
// The accounts are written and removed by the seeder (node ace db:seed), never by this script.

const fs = require('node:fs') as typeof import('node:fs');
const path = require('node:path') as typeof import('node:path');

const ROUTE: string = "\n/*\n| The one route of the test app's own (the webship-js step pack): a page that\n| fails, so the suite can check the page of a server error.\n*/\nrouter.get('failing', () => {\n  throw new Error('The test app failed on purpose (the /failing route).')\n})\n";
const SEEDER: string = "import User from '#models/user'\nimport { BaseSeeder } from '@adonisjs/lucid/seeders'\n\n/**\n * The accounts of the test suite (webship-js), written by the build: each one is\n * created, or its name and password are set again. WEBSHIP_ACCOUNTS is a JSON\n * list of { email, fullName }; ACCOUNT_PASSWORD is their password. With\n * WEBSHIP_ACCOUNTS_REMOVE=1 the listed accounts are deleted instead.\n */\nexport default class WebshipAccountsSeeder extends BaseSeeder {\n  async run() {\n    const accounts: { email: string; fullName: string }[] = JSON.parse(process.env.WEBSHIP_ACCOUNTS || '[]')\n    for (const { email, fullName } of accounts) {\n      if (process.env.WEBSHIP_ACCOUNTS_REMOVE === '1') {\n        await User.query().where('email', email).delete()\n        continue\n      }\n      await User.updateOrCreate({ email }, { fullName, password: process.env.ACCOUNT_PASSWORD || 'dD.123123ddd' })\n    }\n  }\n}\n";
const MARKER = 'router.get(\'failing\'';

function files(dir: string): void {
  const routes = path.join(dir, 'start', 'routes.ts');
  if (!fs.existsSync(routes)) {
    console.error(`${routes} is not there: this is not an app the official installer made.`);
    process.exit(1);
  }
  const src = fs.readFileSync(routes, 'utf8');
  if (!src.includes(MARKER)) fs.writeFileSync(routes, src + ROUTE);
  const seeders = path.join(dir, 'database', 'seeders');
  fs.mkdirSync(seeders, { recursive: true });
  fs.writeFileSync(path.join(seeders, 'webship_accounts_seeder.ts'), SEEDER);
}

function list(): void {
  const file = path.join(process.cwd(), 'tmp', 'db.sqlite3');
  if (!fs.existsSync(file)) {
    console.log('  (no database yet: build the app first)');
    return;
  }
  const Database = require(require.resolve('better-sqlite3', { paths: [process.cwd()] }));
  const db = new Database(file, { readonly: true });
  const rows: { email: string; full_name: string | null }[] = db.prepare('select email, full_name from users order by email').all();
  if (!rows.length) console.log('  (none)');
  for (const row of rows) console.log(`  ${row.email}  ${row.full_name || ''}`.trimEnd());
}

const [command, sub] = process.argv.slice(2);
if (command === 'files' && sub) files(sub);
else if (command === 'accounts' && sub === 'list') list();
else {
  console.error('Usage: node adonisjs-test-app.cts files <app folder> | accounts list');
  process.exit(2);
}
