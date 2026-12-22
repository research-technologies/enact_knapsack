#!/bin/sh
set -e

dir=$(dirname "$0")
"$dir/service-wait.sh" "$DB_HOST:$DB_PORT"
"$dir/service-wait.sh" "$SOLR_HOST:$SOLR_PORT"

if ! bundle exec rails db:abort_if_pending_migrations; then
  bundle exec rails db:create
  bundle exec rails db:migrate
  bundle exec rails db:seed
fi

echo 'all migrations have been run'
