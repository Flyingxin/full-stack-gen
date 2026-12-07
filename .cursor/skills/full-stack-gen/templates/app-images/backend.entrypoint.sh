#!/bin/sh
set -eu
./node_modules/.bin/prisma migrate deploy
exec node "dist/${APP}/src/main.js"
