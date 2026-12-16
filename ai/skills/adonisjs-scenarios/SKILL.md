---
name: adonisjs-scenarios
description: Write and run webship-js scenarios for an AdonisJS app in the Webship Workspace with the AdonisJS step pack (`@webship-js/adonisjs-steps`) — the phrases of the pack by area (the page ready, rendered on the server or drawn in the browser, forms and the errors of the server's checks, the fields kept, one-time messages, the security token of forms, the session and its cookie, the pages that need a login, the error pages), the handles of the users registry, and the workspace command that runs them in the app's container. Use when asked to "write a scenario for this AdonisJS app", "test the sign-up refusals", "which step is there for a field's error", "add a feature for the 404 page", or when a `.feature` file of an AdonisJS project is being written or fixed.
argument-hint: '<app> [what to cover]'
---

# adonisjs-scenarios

Scenarios for an AdonisJS app in a Webship Workspace (`~/workspace`, container-based, DDEV by default),
written from the steps of [`@webship-js/adonisjs-steps`](https://github.com/webship/adonisjs-steps) and
of [webship-js](https://github.com/webship/webship-js) itself, and run in the app's container by the
workspace's own command. It comes with the AdonisJS plugin (`@webship.co/workspace-adonisjs`), like the
builder (`cmd-adonisjs-project.sh`), the ace tool (`cmd-tools-adonisjs-ace.sh`) and the agents
`adonisjs-site-builder` and `adonisjs-tester`.

## Where everything is

| What | Where |
| --- | --- |
| The app | `~/workspace/<folder>/<app>`, at `https://<app>.ddev.site` (`<folder>` is a sites folder: `dev`, `test`, `sandboxes`, `demos`) |
| Its code | `<app>/site/`, its production build `<app>/site/build/` (which starter kit: `<app>/.ddev/adonisjs-kit`, `hypermedia`, `react` or `vue`) |
| The suite's configuration | `<app>/cucumber.js`: the step definitions it loads, the tags, the users registry (`worldParameters.users`), the session settings (`worldParameters.session`) |
| The features | `<app>/tests/features/*.feature` (`site.feature` is the first one the setup wrote) |
| The pack's steps | `<app>/node_modules/@webship-js/adonisjs-steps/tests/step-definitions/*.steps.js` |
| webship-js's steps | `<app>/node_modules/webship-js/tests/step-definitions/*.js` |
| The reports | `<app>/tests/reports/` |

## The order of work

1. **Make sure the testing stack is there.** From the sites folder:
   ```bash
   cd ~/workspace/<folder>
   bash cmd-tools-testing.sh <app>
   ```
   It adds webship-js, the step pack, the tags, the users registry, the session settings and
   `tests/features/site.feature`. It is safe to run again: it adds what is missing and keeps what was
   changed.
2. **Read the installed steps before writing a phrase.** They are the source of truth: the pack moves,
   and a phrase from memory is a guess.
   ```bash
   grep -hE "^(Given|When|Then)\(" <app>/node_modules/@webship-js/adonisjs-steps/tests/step-definitions/*.steps.js
   ```
3. **Look at the page in the Playwright MCP browser first**, in a tab of your own, as the account of
   the scenario: what it shows, what it does while it loads or sends a form, the exact messages.
4. **Match every step, then run**, narrow first:
   ```bash
   bash cmd-tools-testing.sh <app> --dry-run --path tests/features/<name>.feature
   bash cmd-tools-testing.sh <app> --run --path tests/features/<name>.feature
   ```

## The phrases, by area

The session: `Given I am a logged in user with the "editor" user`, `When I log in as "editor" with the
login form`, `When I log in with the email "editor@example.com" and the password "wrong-password"`,
`When I fill in the login form as "editor"`, `When I log out`, `Then I should be logged in` (or `should not
be logged in`; `as "editor"` on a page drawn in the browser), `Then I should see the login form`, `Then the
page "/dashboard" should ask for a login`, `Then the page "/login" should send me to "/"`.

**The page**

| Step | What it does |
| --- | --- |
| `When I open "/login"` | Opens an address and waits until the page is ready |
| `When I wait for the page to be ready` | Loaded, drawn, its components started, no visit waiting for the server |
| `Then the page should be rendered on the server` / `drawn in the browser` | The server's answer holds the page's words, or only its page object |
| `Then the page should show the "auth/login" component` | The component of the page object (a page drawn in the browser) |
| `Then the app should be served as a production build` / `by the development server` | The development server's client or debug page, or not |
| `Then the link "Dashboard" should be marked as the current page` | `aria-current="page"` |
| `When I follow the link "Create an account" without a full page reload` / `with a full page reload` | A visit drawn in the browser, or a new document |
| `Then every form of the page should carry a security token` | A hidden `_csrf` field, or the `XSRF-TOKEN` cookie |

**Forms**

| Step | What it does |
| --- | --- |
| `When I send the form with "Sign in"` | Presses the button and waits for the answer |
| `When I send the form with "Log out" and an expired security token` | The form's token changed first: the server must refuse it |
| `Then the form should have been sent back to me` | The server refused it and sent the browser back |
| `Then the field "Email" should show the error "The email field must be defined"` | The error of a field, the field marked invalid |
| `Then the field "Email" should show no error` | Neither an error nor `aria-invalid` |
| `Then the fields should show these errors only:` | A table of fields and their errors |
| `Then the field "Email" should still hold "editor@example.com"` / `the field "Password" should be empty again` | What a refused form kept |
| `Then I should see the message "Invalid user credentials"` | An alert, a status message, a live region or a toast |
| `Then the message "Invalid user credentials" should be shown only once` | Gone when the page is opened again |
| `Then the session cookie should be kept from scripts and sent over HTTPS only` | HttpOnly, Secure, SameSite |

**The error pages**

| Step | What it does |
| --- | --- |
| `Then I should be on a 404 page` | The status of the page's address is 404 |
| `Then I should be on an error page with the status 500` | An error page with that status |
| `Then the page should not show the details of the error` / `should show` | The debug page or a stack trace: only the development server shows them |
| `Then the debug page should name the error "..."` | The exception on the development server's debug page |

```gherkin
Scenario: An address no route matches shows the 404 page, with no details
  Given I open "/nowhere"
  Then I should be on a 404 page
  And I should see "Not found."
  And the page should not show the details of the error

Scenario: A page that fails shows the 500 page
  Given I open "/failing"
  Then I should be on an error page with the status 500
  And the page should not show the details of the error
  And the app should be served as a production build
```

The scenarios that open an error page carry `@js-off`. webship-js's own steps say the rest: `I should see "..."`, `I fill in "Email" with "..."`, `I should be
on "/dashboard"`, `the response header "x-frame-options" should contain the value "DENY"`.

## What apps do that a scenario meets

- **A refused form is sent back** with the error of each field. A page rendered on the server gets the
  fields back from the server (never a password); a page drawn in the browser keeps what was typed.
- **A one-time message goes away by itself** after a few seconds (an alert, or a toast): the message steps
  count a message once it was shown.
- **The browser logs "Failed to load resource" for a 404 or a 500**: tag those scenarios `@js-off`. The
  kits ship no `favicon.ico`, and `cucumber.js` ignores the 404 the browser logs for it.
- **One kind of page per run**: `@server-rendered` and `@browser-drawn` mark the scenarios that hold for
  one kind only; the tags of `cucumber.js` leave out the other kind.

## Rules

- **Never create an account in a suite.** The accounts are in the app before the suite runs; a sign-up
  form is tested through its refusals only.
- **No password in a feature file**, except where a wrong password is the subject.
- **No platform name in a step phrase**: `I send the form with "Sign in"`, never a phrase that names the
  framework or its libraries. The same holds for a custom step.
- **A custom step is the last resort**: look in the pack and in webship-js first, write it in
  `<app>/tests/step-definitions/` with a comment block and examples, and say it may belong in the pack.
- **Everything runs in the container**, through `cmd-tools-testing.sh`. Never `npx cucumber-js` or `npx
  playwright` on the host.
- **A failing scenario is a result.** No `@wip`, no longer timeout, no looser assertion to turn a run
  green: say what the app did.

## Examples that run

`examples/` holds three features that pass on an app built with `bash cmd-adonisjs-project.sh <app>
--install --add-users` (any starter kit), and leave it as they found it. Copy one into the suite and run
it:

- `examples/session.feature`: the login form, the pages that need a login and those only for visitors, the logout.
- `examples/forms.feature`: the errors of each field, a refused login and its one-time message, the sign-up refusals.
- `examples/protections.feature`: the security token of every form, an expired token refused, the security headers and the session cookie.

```bash
cp ~/workspace/ai-skills/adonisjs-scenarios/examples/forms.feature ~/workspace/<folder>/<app>/tests/features/
cd ~/workspace/<folder>
bash cmd-tools-testing.sh <app> --run --path tests/features/forms.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For AdonisJS.** Start with `ch07-waiting-dynamic-content.md` (waiting on the app's own signals, never
  on a clock), `ch10-authentication-authorization.md` (logins, sessions and protected pages),
  `ch27-testing-spa.md` (pages drawn in the browser) and `ch21-when-tests-go-bad.md` (flaky, brittle and
  slow scenarios).
