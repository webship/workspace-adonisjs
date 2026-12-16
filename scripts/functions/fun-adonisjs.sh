#!/usr/bin/env bash

# AdonisJS for the Webship Workspace: make an app with the official installer (create-adonisjs) from
# an official starter kit (hypermedia, React or Vue), build it for production and serve it, run ace
# and npm on it, add its accounts, and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install adonisjs` in core/scripts/plugins/adonisjs/functions/, where
# bootstrap sources it after the core's own functions. Everything runs in the project's container
# (DDEV by default), never on the host: the app is a Node.js project in the project's site/ folder,
# the web container builds it and serves it as a daemon (the production build in site/build, or the
# development server), and the router serves that at the project's address. The starter kits keep
# their data in SQLite: no database container.
#
# DDEV has no project type for AdonisJS, so an AdonisJS project is recognised by a file
# (.ddev/config.adonisjs.yaml, written by the builder), and four names are the ones the core's tools
# look for:
#   set_adonisjs_users          the default accounts               (cmd-tools-add-users.sh <project> adonisjs)
#   add_adonisjs_users          write them into the app            (the same tool, and --add-users of the builder)
#   cancel_adonisjs_users       remove them                        (cmd-tools-cancel-users.sh <project> adonisjs)
#   testing_configure_adonisjs  the step pack in the testing stack (cmd-tools-testing.sh <project>)

# The step pack an AdonisJS app is tested with, and the release line it is required at.
readonly ADONISJS_STEPS_PACKAGE='@webship-js/adonisjs-steps';
readonly ADONISJS_STEPS_VERSION='^2.0.0';

# Where the app lives in the web container, and the port its server listens on.
readonly ADONISJS_SITE='/var/www/html/site';
readonly ADONISJS_PORT='3333';

# The official installer, and the commit of the official starter kits an app is made from (the
# release the step pack was proven on: @adonisjs/core 7.7).
readonly ADONISJS_CREATE_VERSION='3.4.1';
readonly ADONISJS_KITS_REF='efc5e3183fc6d4bd6fd1ae8e2fa2ba99dad0717f';

# The Node.js script the plugin places with itself in core/scripts/plugins/adonisjs/: the route and
# the seeder of the step pack, and the list of the app's accounts.
ADONISJS_TEST_APP="${WORKSPACE_SCRIPTS}/plugins/adonisjs/adonisjs-test-app.cts";

# The default accounts, the ones a scenario logs in as. The starter kits have no roles: both can do
# everything. Accounts are configuration, created once in the app; a test suite never creates or
# deletes one. The app logs in by email.
#   administrator  administrator@example.com  Administrator
#   editor         editor@example.com         Editor
function set_adonisjs_users() {
  users=(administrator editor);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_fullname='Administrator' ;
  user_editor_fullname='Editor' ;
}

# Is this folder an AdonisJS project? The builder leaves .ddev/config.adonisjs.yaml in it.
function adonisjs_is_project() {
  local project_path="$1";
  [ -f "${project_path}/.ddev/config.adonisjs.yaml" ] ;
}

# Which starter kit the project has: hypermedia, react or vue (the builder writes it in .ddev/adonisjs-kit).
function adonisjs_kit() {
  local project_path="${1:-.}";
  cat "${project_path}/.ddev/adonisjs-kit" 2>/dev/null || echo hypermedia ;
}

# How the app is served: production or development (.ddev/adonisjs-mode).
function adonisjs_mode() {
  local project_path="${1:-.}";
  cat "${project_path}/.ddev/adonisjs-mode" 2>/dev/null || echo production ;
}

# The folder of the web container the app runs from: its production build, or its source.
function adonisjs_run_dir() {
  if [ "$(adonisjs_mode)" == 'development' ] ; then echo "${ADONISJS_SITE}" ; else echo "${ADONISJS_SITE}/build" ; fi
}

# Go to the project a tool was asked about, or say why not.
function adonisjs_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! adonisjs_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not an AdonisJS project (it has no .ddev/config.adonisjs.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# What the container tool is told about the app: the router sends the project's address to the app's
# server, which the web container runs as a daemon. The web container is capped at 1.5 GB.
function adonisjs_write_ddev_config() {
  local project_path="$1" kit="$2";
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cat > "${project_path}/.ddev/config.adonisjs.yaml" <<YAMLEOF
# AdonisJS in this project. Written by the AdonisJS builder of the workspace; build again rather than
# editing by hand. The web container serves no files of its own: the router sends ports 80 and 443 of
# the project's address to the app's server on port ${ADONISJS_PORT}, which the web container runs as a
# daemon (.ddev/adonisjs-serve.sh): the production build, or the development server.
web_extra_exposed_ports:
  - name: adonisjs
    container_port: ${ADONISJS_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: adonisjs
    command: "bash /var/www/html/.ddev/adonisjs-serve.sh"
    directory: /var/www/html
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.adonisjs-memory.yaml" <<'YAMLEOF'
# A memory cap, so a build on a shared machine never takes more than its share.
# Written by the AdonisJS builder of the workspace.
services:
  web:
    mem_limit: 1536m
YAMLEOF
  cat > "${project_path}/.ddev/adonisjs-serve.sh" <<SERVEEOF
#!/usr/bin/env bash
# Serves the app on port ${ADONISJS_PORT}: its production build (site/build/bin/server.js), or the
# development server (node ace serve --hmr) when .ddev/adonisjs-mode says "development". Run by the
# web container's supervisor. Written by the AdonisJS builder of the workspace.
mode="\$(cat /var/www/html/.ddev/adonisjs-mode 2>/dev/null || echo production)"
if [ "\$mode" = "development" ]; then
  cd ${ADONISJS_SITE} 2>/dev/null && [ -f .env ] || { sleep 5; exit 1; }
  # The development server answers at the project's address, not only at localhost.
  export __VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS=.ddev.site
  exec node ace serve --hmr
fi
cd ${ADONISJS_SITE}/build 2>/dev/null && [ -f bin/server.js ] && [ -d node_modules ] && [ -f .env ] || { sleep 5; exit 1; }
exec node bin/server.js
SERVEEOF
  chmod +x "${project_path}/.ddev/adonisjs-serve.sh" ;
  echo production > "${project_path}/.ddev/adonisjs-mode" ;
  echo "${kit}" > "${project_path}/.ddev/adonisjs-kit" ;
}

# A command in a folder of the web container, with stdin closed: an open stdin pipe keeps some tools
# waiting for input when a builder runs in the background.
function adonisjs_exec_in() {
  local dir="$1" ; shift ;
  ddev exec -d "${dir}" "$*" < /dev/null ;
}

# ace where the app runs, and npm in its source.
function adonisjs_ace() {
  adonisjs_exec_in "$(adonisjs_run_dir)" "node ace $*" ;
}

function adonisjs_npm() {
  adonisjs_exec_in "${ADONISJS_SITE}" "npm $*" ;
}

# The release of the framework the app has installed.
function adonisjs_version() {
  ddev exec "node -p \"JSON.parse(require('fs').readFileSync('${ADONISJS_SITE}/node_modules/@adonisjs/core/package.json')).version\"" < /dev/null 2>/dev/null | tr -d '\r' ;
}

# Stop the app's server, and wait until its port is free.
function adonisjs_stop_server() {
  ddev exec "supervisorctl stop webextradaemons:adonisjs" < /dev/null > /dev/null 2>&1 ;
  ddev exec "for i in \$(seq 1 20); do fuser ${ADONISJS_PORT}/tcp >/dev/null 2>&1 || exit 0; sleep 1; done; fuser -k -TERM ${ADONISJS_PORT}/tcp >/dev/null 2>&1; sleep 2; fuser -k -KILL ${ADONISJS_PORT}/tcp >/dev/null 2>&1; exit 0" < /dev/null ;
  return 0 ;
}

# Wait until the app's server answers on its own port.
function adonisjs_wait() {
  local attempt ;
  for attempt in $(seq 1 90) ; do
    if ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${ADONISJS_PORT}/" < /dev/null > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 2 ;
  done
  echo "The app's server did not start; what it said:" ;
  docker logs --tail 40 "ddev-${PROJECT_NAME}-web" 2>&1 | tail -40 ;
  return 1 ;
}

# The settings of the app (.env) in the folder it runs from: the key of the source's .env, the
# project's address, and the mode.
function adonisjs_write_env() {
  local dir="$1" mode="$2" key ;
  key="$(grep '^APP_KEY=' site/.env 2>/dev/null | cut -d= -f2-)" ;
  if [ -z "${key}" ] ; then echo "site/.env has no APP_KEY: make the app again." ; return 1 ; fi
  cat > "${dir}/.env" <<ENVEOF
TZ=UTC
PORT=${ADONISJS_PORT}
HOST=0.0.0.0
NODE_ENV=${mode}
LOG_LEVEL=info
APP_KEY=${key}
APP_URL=https://${PROJECT_NAME}.ddev.site
SESSION_DRIVER=cookie
DB_DATABASE=db.sqlite3
ENVEOF
}

# Serve the app: "production" builds it (node ace build), installs the build's packages, keeps the
# database of the earlier build, migrates it and serves the build; "development" serves the
# development server from the source.
function adonisjs_serve() {
  local mode="${1:-production}" ;
  adonisjs_stop_server ;
  echo "${mode}" > .ddev/adonisjs-mode ;
  if [ "${mode}" == 'production' ] ; then
    echo "Building the app for production (node ace build)." ;
    if [ -f site/build/tmp/db.sqlite3 ] ; then cp site/build/tmp/db.sqlite3 .ddev/adonisjs-db.sqlite3 ; fi
    adonisjs_exec_in "${ADONISJS_SITE}" "node ace build" || { echo "The build of the app failed." ; return 1 ; } ;
    adonisjs_write_env site/build production || return 1 ;
    # --ignore-scripts: the SQLite driver ships prebuilt binaries; its install script would compile it
    # again, with tools the container does not have.
    adonisjs_exec_in "${ADONISJS_SITE}/build" "npm ci --omit=dev --ignore-scripts --no-audit --no-fund" || return 1 ;
    mkdir -p site/build/tmp ;
    if [ -f .ddev/adonisjs-db.sqlite3 ] ; then mv .ddev/adonisjs-db.sqlite3 site/build/tmp/db.sqlite3 ; fi
  else
    adonisjs_write_env site development || return 1 ;
  fi
  adonisjs_exec_in "$(adonisjs_run_dir)" "mkdir -p tmp && node ace migration:run --force" || return 1 ;
  ddev exec "supervisorctl start webextradaemons:adonisjs" < /dev/null > /dev/null || return 1 ;
  adonisjs_wait ;
}

# Run the plugin's test app script (adonisjs-test-app.cts) in a folder of the app; the script is in
# that folder only for the call.
function adonisjs_test_app() {
  local dir="$1" ; shift ;
  if [ ! -f "${ADONISJS_TEST_APP}" ] ; then
    echo "The plugin's test app script is missing: ${ADONISJS_TEST_APP} (install the plugin again)." ;
    return 1 ;
  fi
  local host_dir="${dir#/var/www/html/}" ;
  cp "${ADONISJS_TEST_APP}" "${host_dir}/.webship-test-app.cts" || return 1 ;
  local status=0 ;
  adonisjs_exec_in "${dir}" "node .webship-test-app.cts $*" || status=$? ;
  rm -f "${host_dir}/.webship-test-app.cts" ;
  return ${status} ;
}

# Make the app in site/ with the official installer, from the starter kit at the pinned commit, and
# add the route and the seeder of the step pack. The installer installs the packages and writes the
# app's key.
function adonisjs_make() {
  local kit="$1" path ;
  case "${kit}" in
    react) path=inertia-react ;;
    vue) path=inertia-vue ;;
    *) path=hypermedia ;;
  esac
  echo "Making the app with the official installer (the ${kit} starter kit). This takes a few minutes." ;
  ddev exec -d /var/www/html "npx -y create-adonisjs@${ADONISJS_CREATE_VERSION} site --kit=github:adonisjs/starter-kits/${path}#${ADONISJS_KITS_REF} --pkg=npm --skip-migrations" < /dev/null \
    || { echo "The official installer could not make the app." ; return 1 ; } ;
  adonisjs_test_app "${ADONISJS_SITE}" files . ;
}

# Build an AdonisJS app from nothing: the container, the app, and with --install the production build,
# migrated and served (with its accounts when asked for).
function adonisjs_build() {
  trim_project_name ;
  local kit="${KIT:-hypermedia}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # A generic web server with no database container: the app's own server answers, SQLite keeps its data.
  ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  adonisjs_write_ddev_config "${project_path}" "${kit}" || exit 1 ;
  ddev_up start -y || exit 1 ;

  adonisjs_make "${kit}" || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    if [ "${DEVELOPMENT}" == 'yes' ] ; then
      adonisjs_serve development || exit 1 ;
    else
      adonisjs_serve production || exit 1 ;
    fi
    if [ "${ADD_USERS}" == 'yes' ] ; then
      set_adonisjs_users ;
      add_adonisjs_users || exit 1 ;
      cd "${project_path}" || exit 1 ;
    fi
    if [ "${DEVELOPMENT}" == 'yes' ] ; then
      echo "${doc_name} ${PROJECT_NAME} is served by the development server: AdonisJS $(adonisjs_version) (the ${kit} starter kit)." ;
    else
      echo "${doc_name} ${PROJECT_NAME} has been built and is served: AdonisJS $(adonisjs_version) (the ${kit} starter kit), a production build." ;
    fi
    echo "Go to https://${PROJECT_NAME}.ddev.site" ;
  else
    echo "${doc_name} ${PROJECT_NAME} is ready to build: AdonisJS $(adonisjs_version) (the ${kit} starter kit)." ;
    echo "Build and serve it with: bash cmd-tools-adonisjs-ace.sh ${PROJECT_NAME} --build   (or build with --install)" ;
  fi

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The accounts as the seeder reads them: a JSON list of { email, fullName }.
function adonisjs_accounts_json() {
  local user list="" m f n ;
  for user in "${users[@]}" ; do
    m="user_${user}_mail"; n="user_${user}_name"; f="user_${user}_fullname";
    list="${list:+${list},}{\"email\":\"${!m}\",\"fullName\":\"${!f:-${!n}}\"}" ;
  done
  echo "[${list}]" ;
}

# The seeder of the accounts, where the app runs: the compiled one of the build, or the source's.
function adonisjs_seeder() {
  if [ "$(adonisjs_mode)" == 'development' ] ; then echo ./database/seeders/webship_accounts_seeder.ts ; else echo ./database/seeders/webship_accounts_seeder.js ; fi
}

# Write the default accounts into the app (the step pack's seeder, through ace); an account that is
# there already gets its name and password back. The app must be built first.
function add_adonisjs_users() {
  adonisjs_enter_project || return 1 ;
  local user m p f n ;
  for user in "${users[@]}" ; do
    m="user_${user}_mail"; p="user_${user}_password"; n="user_${user}_name"; f="user_${user}_fullname";
    echo " ---------------------------------------------------------------- ";
    echo "          Email: ${!m}";
    echo "  User password: ${!p}";
    echo "           Name: ${!f:-${!n}}";
    echo " ================================================================= ";
  done
  local first="${users[0]}" ; p="user_${first}_password" ;
  adonisjs_exec_in "$(adonisjs_run_dir)" "WEBSHIP_ACCOUNTS='$(adonisjs_accounts_json)' ACCOUNT_PASSWORD='${!p}' node ace db:seed --files=$(adonisjs_seeder)" ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# Remove the default accounts from the app (the same seeder, told to remove them).
function cancel_adonisjs_users() {
  adonisjs_enter_project || return 1 ;
  adonisjs_exec_in "$(adonisjs_run_dir)" "WEBSHIP_ACCOUNTS='$(adonisjs_accounts_json)' WEBSHIP_ACCOUNTS_REMOVE=1 node ace db:seed --files=$(adonisjs_seeder)" ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# What cmd-tools-adonisjs-ace.sh does: the first of --run, --npm, --build, --dev, --restart,
# --add-users, --cancel-users that was asked for; with none of them, what the app is.
function adonisjs_ace_tool() {
  trim_project_name ;
  adonisjs_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  local kit ; kit="$(adonisjs_kit)" ;
  if [ ! "${RUN}" == '_none_' ] ; then
    # Unquoted on purpose: --run "list:routes" is a command and its arguments.
    adonisjs_ace ${RUN} ;
    exit $? ;
  fi
  if [ ! "${NPM}" == '_none_' ] ; then
    adonisjs_npm ${NPM} ;
    exit $? ;
  fi

  if [ "${BUILD}" == 'yes' ] ; then
    adonisjs_serve production || exit 1 ;
    echo "AdonisJS $(adonisjs_version): the new production build is served at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${DEV}" == 'yes' ] ; then
    adonisjs_serve development || exit 1 ;
    echo "AdonisJS $(adonisjs_version): the development server answers at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${RESTART}" == 'yes' ] ; then
    adonisjs_stop_server ;
    ddev exec "supervisorctl start webextradaemons:adonisjs" < /dev/null > /dev/null || exit 1 ;
    adonisjs_wait || exit 1 ;
    echo "AdonisJS $(adonisjs_version): served again ($(adonisjs_mode)) at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_adonisjs_users ;
    add_adonisjs_users || exit 1 ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_adonisjs_users ;
    cancel_adonisjs_users || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: AdonisJS $(adonisjs_version) (the ${kit} starter kit) at https://${PROJECT_NAME}.ddev.site" ;
    echo "" ;
    if [ -f site/build/bin/server.js ] ; then
      echo "Production build: site/build, built $(date -r site/build/bin/server.js '+%Y-%m-%d %H:%M')" ;
    else
      echo "Production build: none yet; build it with --build" ;
    fi
    echo "Served: $(adonisjs_mode)$(ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${ADONISJS_PORT}/" < /dev/null > /dev/null 2>&1 && echo ', answering' || echo ', not answering: serve it again with --restart')" ;
    echo "Accounts:" ;
    adonisjs_test_app "$(adonisjs_run_dir)" accounts list ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of an AdonisJS project. The core's testing_configure calls this
# in the project folder once webship-js is scaffolded and before the dependencies are installed; for a
# project that is not AdonisJS it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own,
# adds the tags (the pack's assertions that must fail, the development server's scenarios and the
# scenarios of the other kind of page stay out of a normal run), the session settings, the users
# registry and the browser line every page logs (the kits ship no favicon.ico); then it writes a first
# feature when the project has none of its own. Every part is skipped when it is already there, so a
# second run adds what the first missed and never resets a suite. The suite is the project's (its
# package.json, cucumber.js and tests/ are next to site/, not in it).
function testing_configure_adonisjs() {
  local project_path="$1";
  adonisjs_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  AdonisJS: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the AdonisJS step pack (${ADONISJS_STEPS_PACKAGE} ${ADONISJS_STEPS_VERSION}).";
  local kit ; kit="$(adonisjs_kit "${project_path}")" ;
  local other='@browser-drawn' ;
  if [ "${kit}" != 'hypermedia' ] ; then other='@server-rendered' ; fi
  set_adonisjs_users ;
  local registry="" user m p f n ;
  for user in "${users[@]}" ; do
    m="user_${user}_mail"; n="user_${user}_name"; p="user_${user}_password"; f="user_${user}_fullname";
    registry="${registry}${user}|${!m}|${!p}|${!f:-${!n}}"$'\n' ;
  done

  python3 - "${project_path}" "${ADONISJS_STEPS_PACKAGE}" "${ADONISJS_STEPS_VERSION}" 'ADONISJS' "${registry}" "${other}" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, other = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

# cucumber.js: the pack's step definitions after webship-js's own, the tags, the session settings,
# the users registry and the browser line every page logs.
cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail, the development server's scenarios and the scenarios of the",
            pad + "// other kind of page (%s) are no part of a normal run." % other,
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail and not @development and not %s'," % other,
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags of a normal run')

rows = [r.split('|') for r in registry.splitlines() if r.strip()]
world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*session:[ \t]*\{", src, re.M):
    additions += [
        pad + "// The app's login page, the address its logout form posts to, a page only a signed-in account may",
        pad + "// open, and the name of its session cookie.",
        pad + "session: { loginPath: '/login', logoutPath: '/logout', homePath: '/dashboard', cookieName: 'adonis-session' },",
    ]
    print('  cucumber.js: the session settings')
if rows and not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of this app (the default",
        pad + "// accounts: cmd-tools-adonisjs-ace.sh --add-users). The app logs in by email. Override one with",
        pad + "// %s_<HANDLE>_USERNAME, %s_<HANDLE>_PASSWORD and %s_<HANDLE>_NAME." % (prefix, prefix, prefix),
        pad + "users: {",
    ]
    for handle, email, password, name in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { username: process.env.%s_USERNAME || '%s', password: process.env.%s_PASSWORD || '%s', name: process.env.%s_NAME || '%s' }," % (handle, env, email, env, password, env, name))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The starter kits ship no favicon.ico: the browser logs a 404 for it on every page. That line is not a
# fault of the app, so the JavaScript error check ignores it.
if 'favicon' not in src:
    js = re.search(r"^([ \t]*)javascript:[ \t]*\{(.*)\},?[ \t]*$", src, re.M)
    world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
    if js and 'ignore:' not in js.group(2):
        line = js.group(0).replace('javascript: {', "javascript: { ignore: 'favicon\\\\.ico',", 1)
        src = src[:js.start()] + line + src[js.end():]
        print('  cucumber.js: the browser line every page logs (favicon.ico) is ignored')
    elif not js and world:
        pad = world.group(1) + '  '
        block = [
            pad + "// JavaScript errors the page raises are reported; the 404 the browser logs for favicon.ico on every",
            pad + "// page (the starter kits ship none) is not a fault of the app. The scenarios that open an error page carry @js-off.",
            pad + "javascript: { mode: 'warn', levels: ['error'], ignore: 'favicon\\\\.ico', beforeScenario: false, afterScenario: true },",
        ]
        src = src[:world.end()] + '\n' + '\n'.join(block) + src[world.end():]
        print('  cucumber.js: the browser line every page logs (favicon.ico) is ignored')

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the app yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/adonisjs/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the app" ;
  fi

  if [ ! -f "${project_path}/site/build/bin/server.js" ] && [ "$(adonisjs_mode "${project_path}")" != 'development' ] ; then
    echo "  the app has no production build yet: build it (cmd-tools-adonisjs-ace.sh ${PROJECT_NAME} --build) before the suite runs" ;
  fi
}
