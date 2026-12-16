#!/usr/bin/env bash

# Installed by the AdonisJS plugin (plugins.sh --install adonisjs); __WORKSPACE__ is the workspace it was installed into.
#
# ace and npm for an AdonisJS app of this workspace, in its container: what the app is, an ace
# command, npm, a new production build, the development server, a restart, and the default accounts.

# Bootstrap.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

distribution_name="adonisjs";

ARGPARSE_DESCRIPTION="Run ace and npm for an AdonisJS app of __WORKSPACE__: status, an ace command, npm, the production build, the development server, the default accounts"
source ${WORKSPACE_SCRIPTS}/plugins/adonisjs/args/arg-adonisjs-ace.sh || exit 1 ;

shift $#;

adonisjs_ace_tool ;
