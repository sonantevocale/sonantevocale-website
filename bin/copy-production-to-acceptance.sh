#!/usr/bin/env bash
# Runs on the hosting provider. Replaces the acceptance database and uploads with a copy of production.
# Production is only read. The database logins come from ~/.my.cnf. Usage: copy-production-to-acceptance.sh <production webroot> <acceptance webroot>
set -euo pipefail

PRODUCTION_WEBROOT=${1:?production webroot is missing}
ACCEPTANCE_WEBROOT=${2:?acceptance webroot is missing}
PRODUCTION_URL='https://www.sonantevocale.nl'
ACCEPTANCE_URL='https://acceptatie.sonantevocale.nl'

fail() { echo "ERROR: $*" >&2; exit 1; }
database() { mysql --defaults-group-suffix="$1" --skip-column-names --batch --execute='select database()'; }
wp() { command wp --skip-plugins --skip-themes "$@"; }

cd "$ACCEPTANCE_WEBROOT"
type -P wp >/dev/null || fail 'WP-CLI (wp) is not installed on the hosting provider'
[ "$(realpath "$PRODUCTION_WEBROOT")" != "$(realpath "$ACCEPTANCE_WEBROOT")" ] || fail 'production and acceptance are the same directory'

production_db=$(database production)
acceptance_db=$(database acceptance)
[ -n "$production_db" ] && [ "$production_db" != NULL ] || fail 'no production database in ~/.my.cnf'
[ -n "$acceptance_db" ] && [ "$acceptance_db" != NULL ] || fail 'no acceptance database in ~/.my.cnf'
[ "$production_db" != "$acceptance_db" ] || fail 'production and acceptance use the same database'
[ "$(wp config get DB_NAME)" = "$acceptance_db" ] || fail '.env of acceptance does not point to the acceptance database'
[ "$(wp config get WP_HOME)" = "$ACCEPTANCE_URL" ] || fail ".env of acceptance does not contain WP_HOME=$ACCEPTANCE_URL"

echo '== Copy database'
mysqldump --defaults-group-suffix=production --single-transaction --no-tablespaces "$production_db" |
    mysql --defaults-group-suffix=acceptance

echo '== Convert URLs'
# WP-CLI also corrects the lengths in serialized data. A plain text replace would break Beaver Builder pages.
# guid is an identifier, not a link, and must never change.
replace() { wp search-replace "$1" "$2" --all-tables --skip-columns=guid --precise --report-changed-only; }
replace "$PRODUCTION_URL/wp-content/uploads" "$ACCEPTANCE_URL/uploads"
replace "$PRODUCTION_URL" "$ACCEPTANCE_URL"

echo '== Adjust settings'
wp transient delete --all
wp option update blog_public 0 # keep search engines out

echo '== Copy uploads'
# Before going live, production still has the default WordPress layout.
if [ -d "$PRODUCTION_WEBROOT/public_html/uploads" ]; then
    uploads="$PRODUCTION_WEBROOT/public_html/uploads"
else
    uploads="$PRODUCTION_WEBROOT/public_html/wp-content/uploads"
fi
[ -d "$uploads" ] || fail "no uploads found in $PRODUCTION_WEBROOT"
mkdir -p public_html/uploads
rsync --recursive --times --delete --exclude='/bb-plugin/cache/' --exclude='/bbpowerpack/cache/' "$uploads/" public_html/uploads/
# Generated CSS contains URLs; Beaver Builder rebuilds it on the next visit.
rm -rf public_html/uploads/bb-plugin/cache public_html/uploads/bbpowerpack/cache

echo '== Done'
