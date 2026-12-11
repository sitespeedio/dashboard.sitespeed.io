#!/bin/bash

# We use the autobuild to always test our new functionality. But YOU should not do that!
# Instead use the latest tagged version as the next row
# DOCKER_CONTAINER=sitespeedio/sitespeed.io:44.0.0
# The testrunner runs the tests with its own SITESPEED_IO_CONTAINER, set it to the same image.

DOCKER_CONTAINER=sitespeedio/sitespeed.io-autobuild:main
DOCKER_SETUP="--rm -v "$(pwd)":/sitespeed.io -v /etc/localtime:/etc/localtime:ro"
DESKTOP_BROWSERS=(chrome firefox)
EMULATED_MOBILE_BROWSERS=(chrome)

# The browser tests go to the onlinetest testrunner on this machine through
# the API of online.sitespeed.io. The location only takes tests from the API,
# and the testrunner adds the secrets in /config, so they never go through the API.
API_SETUP="--api.hostname online.sitespeed.io --api.port 443 --api.location monitoring --api.key $(cat /config/onlinetest-api-key)"

# Send one test and wait for the result. A test that waits in the queue for
# a testrunner that does not run must not stop the loop forever.
function runTest() {
    local config=$1 browser=$2 test=$3
    [[ -f "$config" ]] && echo "Using config file $config" || echo "Missing config file $config"
    timeout 2h docker run $DOCKER_SETUP $DOCKER_CONTAINER --config $config -b $browser $test $API_SETUP < /dev/null
}

# The API takes one URL in each test, so a .txt file sends one test for each URL
function runTests() {
    local folder=$1
    shift
    local browsers=("$@")
    for file in $folder/*.{txt,js} ; do
        [[ -f "$file" ]] || continue
        FILENAME=$(basename -- "$file")
        CONFIG_FILE="config/${FILENAME%.*}.json"
        for browser in "${browsers[@]}" ; do
            if [[ "$file" == *.txt ]]; then
                while read -r url || [[ -n "$url" ]]; do
                    [[ -z "$url" ]] && continue
                    runTest $CONFIG_FILE $browser $url
                    control
                done < "$file"
            else
                runTest $CONFIG_FILE $browser $file
                control
            fi
        done
    done
}

runTests tests/docker/desktop "${DESKTOP_BROWSERS[@]}"
runTests tests/docker/emulatedMobile "${EMULATED_MOBILE_BROWSERS[@]}"
# Run a couple of tests using WebPageReplay
# The testrunner records the page and replays it, because the config has webpagereplay
runTests tests/docker/webpagereplay "${DESKTOP_BROWSERS[@]}"

# CrUX starts no browser, so it runs here and not on the testrunner
docker run $DOCKER_SETUP -v /config:/config:ro $DOCKER_CONTAINER --config config/crux.json tests/crux/crux.txt
control

# Remove the current container so we fetch the latest autobuild the next time
# If you run a stable version (as YOU should), you don't need to remove the container,
# instead make sure you remove all volumes (of data)
# docker volume prune -f
docker system prune --all --volumes -f
sleep 20
