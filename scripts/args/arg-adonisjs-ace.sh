#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The AdonisJS app in this workspace.')
parser.add_argument('-r', '--run',
                    default="_none_",
                    help='An ace command of the app, with its arguments, run where the app runs (the production build, or the source on the development server). Example: --run "list:routes"')
parser.add_argument('-m', '--npm',
                    default="_none_",
                    help='npm in the source of the app, with its arguments. Example: --npm "ls @adonisjs/core"')
parser.add_argument('-b', '--build',
                    action='store_true',
                    default=False,
                    help='Build the app for production (node ace build), migrate its database and serve the new build.')
parser.add_argument('-d', '--dev',
                    action='store_true',
                    default=False,
                    help='Serve the development server (node ace serve --hmr) instead of the production build; --build goes back.')
parser.add_argument('-s', '--restart',
                    action='store_true',
                    default=False,
                    help='Serve the app again, as it was served (production or development).')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Add the default accounts. An account that is already there gets its name and password back.')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Remove the default accounts.')
ARGEOF
