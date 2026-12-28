#!/usr/bin/env bash
# Checks that a website works: the login page, every page in the sitemap, and the styles and scripts of the home page.
# Usage: check-website.sh https://www.example.com
set -euo pipefail

url=${1:?Usage: check-website.sh URL}
export work
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fetch() {
  curl --silent --show-error --location --max-time 30 --retry 3 --retry-delay 5 "$@"
}

# Prints a line and fails if the page is not complete.
check_page() {
  local file status
  file=$(mktemp -p "$work")
  status=$(fetch --output "$file" --write-out '%{http_code}' "$1") || true
  if [[ $status != 200 ]]; then
    echo "FAILED  $1 (status $status)"
    return 1
  elif ! grep -qi '</html>' "$file"; then
    echo "FAILED  $1 (incomplete page)"
    return 1
  fi
  echo "ok      $1"
}

check_file() {
  local status
  status=$(fetch --output /dev/null --write-out '%{http_code}' "$1") || true
  if [[ $status != 200 ]]; then
    echo "FAILED  $1 (status $status)"
    return 1
  fi
}
export -f fetch check_page check_file

locations() {
  grep -oE '<loc>[^<]+' | sed 's/<loc>//'
}

result=0

pages=$(fetch --fail "$url/sitemaps.xml" | locations | while read -r sitemap; do fetch --fail "$sitemap" | locations; done) || true
if [[ -z $pages ]]; then
  echo "FAILED  $url/sitemaps.xml (no pages found)"
  result=1
fi
printf '%s\n' "$url/" "$url/core/wp-login.php" $pages | sort -u | xargs -P 4 -I{} bash -c 'check_page "$1"' _ {} || result=1

files=$(fetch "$url/" | grep -oE "(src|href)=[\"']$url/[^\"']+\.(css|js)[^\"']*" | sed -E "s/^[a-z]+=.//; s/&#038;|&amp;/\&/g" | sort -u) || true
if [[ -z $files ]]; then
  echo "FAILED  $url/ (no styles or scripts found)"
  result=1
else
  xargs -P 4 -I{} bash -c 'check_file "$1"' _ {} <<< "$files" || result=1
  echo "Checked $(wc -l <<< "$files") styles and scripts"
fi

exit $result
