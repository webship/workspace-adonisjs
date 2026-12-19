# @webship.co/workspace-adonisjs

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-adonisjs) · [GitHub](https://github.com/webship/workspace-adonisjs) · [Issues](https://github.com/webship/workspace-adonisjs/issues) · [Changelog](https://github.com/webship/workspace-adonisjs/blob/1.0.x/CHANGELOG.md) · [Docs](https://webship.co/docs/webship-workspace/1.0.x/plugins/adonisjs) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

AdonisJS for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that
makes a real AdonisJS app in a container with the official installer (`create-adonisjs`) from an
official starter kit — hypermedia (pages rendered on the server), React or Vue (a single-page app),
each with a login, a sign-up and a dashboard — built for production and served, with the default
accounts on request; an ace tool that runs `node ace` and npm; the
[AdonisJS step pack](https://github.com/webship/adonisjs-steps) wired into the workspace's testing
setup; and its AI items — two agents, a skill, a command and two prompts — each listed in the
workspace folder of its kind.

The workspace is container-based (DDEV by default): an AdonisJS project is a row like any other, so the
row menus the core draws (start, stop, launch, backup, clone, remove, tests, users) work on it
unchanged.

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its app the
way the React Router plugin runs its own: a generic container project whose web container serves the
app.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-adonisjs --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate adonisjs --with-needs                         # plugins.adonisjs in settings.yml
bash core/scripts/plugins.sh --install adonisjs                                       # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure adonisjs                                     # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require adonisjs --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is
idempotent. `--uninstall` removes what it placed; an AI item you edited stays.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active
workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-adonisjs-project.sh`, `cmd-tools-adonisjs-ace.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `adonisjs-site-builder`, `adonisjs-tester` | `ai-agents/` |
| The skill `adonisjs-scenarios` | `ai-skills/` |
| The command `/adonisjs-test` | `ai-commands/` |
| The prompts `adonisjs-build-and-test`, `adonisjs-scenarios-for-a-page` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate adonisjs --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install adonisjs
```

Everything the builder runs for an app runs in the app's own container, through the container tool the
workspace already needs: the installer, npm, `node ace build` and the app's server all run there, with
the Node.js of the workspace (24). The plugin asks for no command of its own on the machine.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-adonisjs-project.sh` | The builder, in the Build list as **AdonisJS (an official starter kit: hypermedia, React or Vue)**, installed into every sites folder |
| `commands/cmd-tools-adonisjs-ace.sh` | ace and npm for one app: what the app is, an ace command, npm, a production build, the development server, a restart, the default accounts |
| `scripts/functions/fun-adonisjs.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_adonisjs_users`, `add_adonisjs_users`, `cancel_adonisjs_users`, `testing_configure_adonisjs`) |
| `scripts/args/arg-adonisjs.sh`, `arg-adonisjs-ace.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/node/adonisjs-test-app.cts` | The step pack's route (`/failing`) and seeder of the accounts (the same as `site/` of the step pack), added to the app, and the list of its accounts |
| `testing/site.feature` | The first feature a project gets when testing is set up |
| `ai/agents/adonisjs-site-builder.md` | The agent that builds and maintains AdonisJS apps with these commands |
| `ai/agents/adonisjs-tester.md` | The agent that writes and runs scenarios with the AdonisJS step pack |
| `ai/skills/adonisjs-scenarios/` | The skill: the step pack's phrases by area, the traps found on real apps, three example features |
| `ai/commands/adonisjs-test.md` | The slash command `/adonisjs-test <app>`: set up, match every step, run, report |
| `ai/prompts/adonisjs-build-and-test.md`, `adonisjs-scenarios-for-a-page.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about AdonisJS here |
| `features/adonisjs.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a platform with a project type

DDEV has no project type for AdonisJS. The plugin keeps the shape of the reference and changes only
this:

| | WordPress (the reference) | AdonisJS |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic --docroot=""` with no database container (the starter kits keep their data in SQLite): the router sends the project's address to the app's server on port 3333, which the web container runs as a daemon (the production build, or `node ace serve --hmr`); the web container is capped at 1.5 GB |
| Layout | The site at the project root | The app in `site/` (its production build in `site/build/`), the testing stack at the top of the project: the app's own `package.json` stays apart |
| Recognised by | The DDEV project type | Its claim, `.ddev/config.adonisjs.yaml` (the daemon and the port), and `.ddev/adonisjs-kit` (`hypermedia`, `react` or `vue`) |
| Getting the code | `wp core download` | `create-adonisjs` from the official starter kits at a pinned commit, with the step pack's route and seeder |
| Install | `wp core install` | `node ace build`, the build's packages, `node ace migration:run`, then `node bin/server.js` |
| Accounts | WP-CLI | `node ace db:seed` with the step pack's seeder |

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with its role in AdonisJS.

| User | Role in AdonisJS | What they can do |
| --- | --- | --- |
| `administrator` | none: the starter kits have no roles | Everything the app offers |
| `editor` | none, as the other one | Everything the app offers |

The app signs in by email; the addresses, the password and how to add or remove them are under [The default accounts](#the-default-accounts).

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build an app

```bash
cd ~/workspace/dev
bash cmd-adonisjs-project.sh myapp --install --add-users
```

| Flag | What it does |
| --- | --- |
| `--kit <x>` | `hypermedia` (the default): pages rendered on the server from templates. `react` or `vue`: a single-page app, the server sends a page object and the browser draws the page. Each has a login, a sign-up and a dashboard |
| `--install` | Build the app for production, migrate its database and serve it |
| `--add-users` | With `--install`: add the default accounts |
| `--development` | With `--install`: serve the development server instead of the production build |
| `--launch` | Open the app when it is ready |

The app answers at `https://myapp.ddev.site`. The build runs `ddev config --project-type=generic` with
the Node.js of the workspace (24), makes the app in `site/`, and with `--install` builds, migrates and
serves it. The build's packages are installed with `--ignore-scripts`: the SQLite driver ships prebuilt
binaries, and its install script would compile it again with tools the container does not have. The
development server is told the project's address is an allowed host. A project of the same name is
deleted first. The database of the production build (`site/build/tmp/db.sqlite3`) is kept when the app
is built again.

### Work on an app

```bash
bash cmd-tools-adonisjs-ace.sh myapp                            # release, kit, address, how it is served, accounts
bash cmd-tools-adonisjs-ace.sh myapp --run "list:routes"        # an ace command, with its arguments, where the app runs
bash cmd-tools-adonisjs-ace.sh myapp --npm "ls @adonisjs/core"
bash cmd-tools-adonisjs-ace.sh myapp --build                    # a new production build, migrated and served
bash cmd-tools-adonisjs-ace.sh myapp --dev                      # the development server instead
bash cmd-tools-adonisjs-ace.sh myapp --restart                  # served again, as it was served
bash cmd-tools-adonisjs-ace.sh myapp --add-users                # the default accounts
bash cmd-tools-adonisjs-ace.sh myapp --cancel-users             # remove them
```

### The default accounts

| Handle in the tests | Email | Name | What it may do |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | Administrator | everything (the starter kits have no roles) |
| `editor` | `editor@example.com` | Editor | everything, as the other one |

The app logs in by email. Each account has the password of the workspace's other default lists. They
are for local apps and for tests.

The project carries the plugin's claim (`.ddev/config.adonisjs.yaml`), so the core's Tests and Users
menus of its row give it these accounts, and `bash cmd-tools-add-users.sh <name> adonisjs` adds them
from the command line. The ace tool does the same: `bash cmd-tools-adonisjs-ace.sh <name> --add-users`
adds them (an account that is there already gets its name and password back),
`bash cmd-tools-adonisjs-ace.sh <name> --cancel-users` removes them, and
`bash cmd-tools-adonisjs-ace.sh <name>` lists the accounts of the app.

### Test an app

```bash
bash cmd-tools-testing.sh myapp                 # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh myapp --run           # run the suite in the container
bash cmd-tools-testing.sh myapp --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For an AdonisJS project it also adds
`@webship-js/adonisjs-steps` to `package.json`, lists its step definitions in `cucumber.js` after
webship-js's own, writes the tags of a normal run (the pack's assertions that must fail, the
development server's scenarios and the scenarios of the other kind of page stay out), the session
settings, the users registry (the handles above, overridable with `ADONISJS_<HANDLE>_USERNAME`,
`ADONISJS_<HANDLE>_PASSWORD` and `ADONISJS_<HANDLE>_NAME`), ignores the browser line every page logs
(the kits ship no `favicon.ico`), and places `tests/features/site.feature` when the project has none.
The testing stack lives at the top of the project, beside `site/`. Run it again and it adds what is
missing and keeps what you changed.

`tests/features/site.feature` passes on an app built with `--install --add-users`, on any kit:

```gherkin
Scenario: A visitor who opens the dashboard is sent to the login form
  Given I open "/"
  Then the page "/dashboard" should ask for a login
  And I should see the login form
  And I should not be logged in

Scenario: The login form shows the error of each field, as a production build
  Given I open "/login"
  When I send the form with "Sign in"
  Then the field "Email" should show the error "The email field must be defined"
  And the app should be served as a production build
  And every form of the page should carry a security token
```

The features of the step pack run on it as they are: the app and the accounts are the same as the
pack's own build.

## The AI items

| Item | Kind | What it does |
| --- | --- | --- |
| `adonisjs-site-builder` | agent | Builds, maintains and removes AdonisJS apps with the builder, the ace tool and the workspace's own tools; containers only |
| `adonisjs-tester` | agent | Writes and runs scenarios with the step pack: the Playwright MCP browser first, then the scenario; never an account created by a suite, never a platform name in a step phrase |
| `adonisjs-scenarios` | skill | The step pack's phrases by area, the traps found on real apps, three example features that pass on the starter kits |
| `/adonisjs-test <app>` | command | Set the testing stack up when missing, match every step, run the suite (or a feature, or a tag), report |
| `adonisjs-build-and-test` | prompt | A new session that builds an app and runs its first feature |
| `adonisjs-scenarios-for-a-page` | prompt | A new session that writes and runs the scenarios of one page: ready, forms and their errors, messages, the login |

Every phrase an item shows is a phrase of the step pack or of webship-js
(`tests/fixtures/step-definitions.txt`, read from the pack at the version the builder pins), and every
command and flag it names exists: the tests check both.

## Develop it

```bash
npm install
npm run lint && npm test         # the manifest, the commands, the functions, the items, the test app's script
git ls-files -z '*.sh' | xargs -0 -n1 bash -n
```

The plugin is TypeScript throughout. `scripts/node/adonisjs-test-app.cts` is not compiled: the builder
copies it into the app for the time of a call and the app's Node.js runs it as it is (type stripping).
It is a CommonJS module with erasable syntax only; `npm run lint` type-checks it
(`tsconfig.scripts.json`) and `npm test` runs it. It carries the files of `site/` of the step pack:
change them there first, then here.

Prove it in a throwaway workspace before a release: `webship-workspace init`, then require the plugin
from its packed tarball, activate and install it with `--with-needs`; check that Settings lists it, the
Build list of `dev` offers the builder, and each AI folder lists its items; build one real app with
`--install --add-users`, run `cmd-tools-testing.sh <name>` and its first feature; then uninstall and
check that nothing is left behind.

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json` and `i18n/fr.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic or French the plugin's menus, pages and settings labels are in that language; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
