/**
 * AdonisJS for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool
 * in the sites folders, their functions, argparse, the first feature and the Node.js script of the
 * test app under core/scripts/plugins/adonisjs/, and its AI items (ai/ in this package) in the folder of
 * their kind: the agents in AI Agents, the skill in AI Skills, the command in AI Commands, the prompts in
 * AI Prompts. The dashboard needs nothing drawn for it: the builder is in the Build list because it is a
 * cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other. What
 * register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the
 * dashboard's own files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/** The plugin's name. An AdonisJS project has the DDEV project type generic: the plugin knows it by its files. */
export const PLATFORM = 'adonisjs';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-adonisjs-project.sh', 'cmd-tools-adonisjs-ace.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['adonisjs-site-builder', 'adonisjs-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['adonisjs-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['adonisjs-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['adonisjs-build-and-test', 'adonisjs-scenarios-for-a-page'];

/** What the assistant is told about AdonisJS in this workspace. */
export function assistantContext(): string {
  return [
    'AdonisJS (a plugin, @webship.co/workspace-adonisjs): an AdonisJS app is built with',
    '`bash cmd-adonisjs-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos), made with the official installer (create-adonisjs)',
    'from an official starter kit: `--kit hypermedia` (pages rendered on the server, the default), `--kit react` or `--kit vue` (a single-page app),',
    'each with a login, a sign-up and a dashboard, and its default accounts (administrator@example.com, editor@example.com); `--development` serves the development server.',
    'It runs in a container like every other project (DDEV project type generic, the app in site/, Node.js 24, SQLite, served by the web container) at https://<name>.ddev.site.',
    '`bash cmd-tools-adonisjs-ace.sh <name>` says what the app is; `--run "<ace command>"` runs ace in it, `--npm "<arguments>"` npm,',
    '`--build` serves a new production build, `--dev` the development server, `--restart`, `--add-users` and `--cancel-users` do what they say.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the AdonisJS step pack; `--run` runs the suite.',
    `For AdonisJS work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <app>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Never run node, npm or ace on the host for a project.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
