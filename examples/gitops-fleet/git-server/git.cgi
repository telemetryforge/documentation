#!/bin/sh
export GIT_PROJECT_ROOT=/repos GIT_HTTP_EXPORT_ALL=1
exec git -c safe.directory='*' http-backend
