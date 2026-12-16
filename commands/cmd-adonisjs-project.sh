#!/usr/bin/env bash

# workspace-name: AdonisJS (an official starter kit: hypermedia, React or Vue)

# Installed by the AdonisJS plugin (plugins.sh --install adonisjs); __WORKSPACE__ is the workspace it was installed into.
#
# Build an AdonisJS app in a container, made with the official installer (create-adonisjs) from an
# official starter kit, at https://<name>.ddev.site: hypermedia (pages rendered on the server, the
# default), or with --kit react or --kit vue a single-page app. With --install the app is built for
# production and served; --add-users adds the default accounts.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="adonisjs";
distribution_title="AdonisJS";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build an ${distribution_title} app in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/adonisjs/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/adonisjs/args/arg-adonisjs.sh || exit 1 ;

shift $#;

adonisjs_build ;
