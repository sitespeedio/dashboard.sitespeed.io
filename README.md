# Tests running dashboard.sitespeed.io

[![Lint](https://github.com/sitespeedio/dashboard.sitespeed.io/actions/workflows/lint.yml/badge.svg)](https://github.com/sitespeedio/dashboard.sitespeed.io/actions/workflows/lint.yml)

This is a working example of how you can use sitespeed.io to monitor the performance of your web site. The tests run on a server at Hetzner and send the metrics to [dashboard.sitespeed.io](https://dashboard.sitespeed.io). That server uses our [docker-compose file](https://github.com/sitespeedio/sitespeed.io/blob/main/docker/docker-compose.yml), and its Grafana provisions the dashboards from [the sitespeed.io repository](https://github.com/sitespeedio/sitespeed.io/tree/main/docker/grafana/provisioning), so a dashboard change that is merged there shows up on the demo.

Use this repository as an example of what you can set up yourself. The idea is to make it easy to add new URLs to test and new user journeys. You start a script ([**loop.sh**](loop.sh)) on your server that runs forever. For each iteration it runs `git pull`, so new URLs and scripts are picked up automatically.

Read the [full documentation](https://www.sitespeed.io/documentation/sitespeed.io/continuously-run-your-tests/) for how it works.

## How the tests run

The browser tests run on an [onlinetest](https://github.com/sitespeedio/onlinetest) testrunner on the test server. [run.sh](run.sh) sends each test to the API of [online.sitespeed.io](https://online.sitespeed.io) with the location `monitoring` and waits for the result before it sends the next test, so only one test runs at a time. Each URL in a *.txt* file is a test of its own, because the API takes one URL in each test.

The `monitoring` location takes tests only from the API (`LOCATION_API_ONLY=true`), so users of online.sitespeed.io cannot run tests on it or run our tests again. The testrunner adds the passwords and keys from */config/secrets.json* on the test server to each test (`SITESPEEDIO_API_CONFIG_FILE`), so they do not go through the API, Redis or the database of online.sitespeed.io.

## What we test and where the data goes

| Test | Browsers | Sends to | Dashboards |
|---|---|---|---|
| [tests/docker/desktop](tests/docker/desktop) (URLs, and the user journey that logs in to Wikipedia) | Chrome, Firefox | Graphite | Page metrics, Leaderboard, User journey |
| [tests/docker/emulatedMobile](tests/docker/emulatedMobile) | Chrome | Graphite | Page metrics, Leaderboard |
| [tests/docker/webpagereplay](tests/docker/webpagereplay) ([WebPageReplay](https://www.sitespeed.io/documentation/sitespeed.io/webpagereplay/)) | Chrome, Firefox | Graphite, OpenSearch (also every run), and the [compare plugin](https://www.sitespeed.io/documentation/sitespeed.io/compare/) | Page metrics (Regressions tab), OpenSearch |
| [tests/crux/crux.txt](tests/crux/crux.txt) (runs in Docker from run.sh, not on the testrunner) | No browser, only the Chrome User Experience Report API | Graphite | Chrome User Experience Report |

The WebPageReplay test runs 11 iterations and compares each test with a baseline using a Mann-Whitney U test that looks for regressions. In a simulation on months of WebPageReplay data from Wikimedia, 11 runs found as many slowdowns as 21 with the trend plugin, at half the test time. The first test on Saturday saves a new baseline (`baselineMaxAge` and `baselineDays` in [config/webpagereplay.json](config/webpagereplay.json)), so the week is compared with the weekend, when the page changes less. If the tests fail on Saturday, the first test on Sunday saves it. WebPageReplay replays the same recorded responses every time, so a significant change there comes from the browser or the page code, not from the network. The baselines are saved as JSON files in the baseline folder of the testrunner (`DOCKER_BASELINEDIR`).

All tests also use the [trend plugin](https://www.sitespeed.io/documentation/sitespeed.io/compare/#find-regressions-over-time), which compares the medians of the last 4 tests of a page with the 28 tests before. That finds pages that got slower over time, also for the live tests with only a few runs, where comparing single runs with a baseline gives many false alerts. The history is one JSON file for each page in */monitoring/trend*, a folder on the test server that the testrunner mounts in each test, and the plugin starts to compare when a page has 32 tests. The WebPageReplay test counts a change of 2% and 10 ms as slower, the other tests 10% and 100 ms. The trend follows Largest and First Contentful Paint, Cumulative Layout Shift (Chrome and Edge only) and the size of the JavaScript that Wikipedia serves itself, which grows with a deploy before the timings show it. Wikipedia has no third-party JavaScript, so the demo does not follow it.

Only the WebPageReplay test sends data to OpenSearch. In the OpenSearch dashboard, pick it with *Test*: `webpagereplay` (the `--slug` of the test).

## How it is organised

```
.
├── config                  # One configuration file for each test file
├── grafana/alerting        # Alert rules for the Grafana on the dashboard server
├── loop.sh                 # Runs forever: git pull, then run.sh
├── run.sh                  # Sends every test in each folder to the testrunner, in a set of browsers
└── tests
    ├── crux                # Runs in Docker from run.sh, no browser
    └── docker
        ├── desktop
        ├── emulatedMobile
        └── webpagereplay
```

Each test file needs a configuration file with the same name in [config](config): *tests/docker/desktop/desktop.txt* uses *config/desktop.json*. A *.txt* file is a list of URLs and a *.js* file is a user journey script. To add a test, add the file and its configuration file and push.

The passwords and keys are in files that only exist on the test server. See [config/README.md](config/README.md). You do not need that setup if your repository is private.

## Install
Run your tests on a Linux machine. You need Docker and Git. Follow [Docker's documentation](https://docs.docker.com/engine/install/ubuntu/), or on Ubuntu:

```bash
sudo apt-get update
sudo apt-get install ca-certificates curl git -y
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
sudo apt-get install docker-ce docker-ce-cli containerd.io -y
```

Then install an onlinetest testrunner on the same machine, with its own location that only takes tests from the API. Follow the testrunner steps in the [onlinetest production guide](https://github.com/sitespeedio/onlinetest/blob/main/deploy/PRODUCTION.md), and add these lines to its `.env`. Use one space between the Docker parameters:

```bash
LOCATION_NAME=monitoring
LOCATION_API_ONLY=true
# The passwords and keys for the tests, see config/README.md
SITESPEEDIO_API_CONFIG_FILE=/config/secrets.json
# The same value as resultBaseURL in /config/secrets.json, or the result links break
RESULT_BASE_URL="https://s3.amazonaws.com/results.sitespeed.io"
# No upload to SeaweedFS, the tests upload to S3 from /config/secrets.json
SITESPEED_IO_S3_ENDPOINT=
SITESPEED_IO_CONTAINER=sitespeedio/sitespeed.io-autobuild:main
DOCKER_EXTRAPARAMETERS="--cap-add=NET_ADMIN --shm-size=4g --tmpfs /tmp:rw,size=2g -v /config:/config:ro -v /home/sitespeedio/monitoring:/monitoring -v /etc/localtime:/etc/localtime:ro -e MAX_OLD_SPACE_SIZE=3072"
DOCKER_BASELINEDIR=/home/sitespeedio/monitoring/baseline
```

Put the API key for online.sitespeed.io in */config/onlinetest-api-key*. run.sh reads it from there.

Then [set up the firewall](https://www.digitalocean.com/community/tutorials/how-to-set-up-a-firewall-with-ufw-on-ubuntu). On the server that runs Graphite, OpenSearch and Grafana, only let the test server reach Graphite (port 2003) and OpenSearch (port 9200): both accept data from anyone who can reach them.

## Run

```bash
git clone https://github.com/sitespeedio/dashboard.sitespeed.io.git
cd dashboard.sitespeed.io
sudo mkdir -p /var/log/sitespeed.io
nohup ./loop.sh &
```

Clone your own repository instead of ours :) To check that everything works, follow the log: `tail -f /var/log/sitespeed.io/sitespeed.io.log`

## Stop your tests

When the tests start, they create a file named **sitespeed.run** in the current folder. The loop runs until you remove that file:
`rm sitespeed.run`

The loop stops when the current run(s) are finished.

## Start on reboot
We run the loop as a systemd service, [sitespeedio-loop.service](sitespeedio-loop.service), so it starts when the server starts and again when it fails. Change the user and the paths to where you cloned the repository, then:

```bash
sudo cp sitespeedio-loop.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now sitespeedio-loop
```

When you remove **sitespeed.run**, the loop stops with success, so systemd does not start it again. `sudo systemctl start sitespeedio-loop` starts it again. `sudo systemctl stop sitespeedio-loop` stops it at once, also in the middle of a test.

If you do not use systemd, add this to the crontab with `crontab -e` (change the path to where you cloned the repository):

```bash
@reboot rm /root/dashboard.sitespeed.io/sitespeed.run;cd /root/dashboard.sitespeed.io/ && ./loop.sh
```

## Alerts
[grafana/alerting](grafana/alerting) has the alert rules for the Grafana on the dashboard server. *Test stopped sending data* fires for each test (path and test name) that has not sent metrics to Graphite for 12 hours. When you remove a test, also remove its folder in Graphite, or the rule fires for it.

*onlinetest.yaml* has the alert rules for [online.sitespeed.io](https://online.sitespeed.io). They read the Prometheus metrics of the onlinetest server, from the data source with uid `prometheus`, and fire when the server or Redis is down, a location has no testrunner, tests fail or wait too long, or a testrunner machine is busy or low on memory or disk. The [onlinetest dashboard](https://dashboard.sitespeed.io/d/onlinetest-server) shows the same numbers.

*regressions.yaml* has *Page got slower over time*. It fires for each page where the [trend plugin](https://www.sitespeed.io/documentation/sitespeed.io/compare/#find-regressions-over-time) found that a metric got slower, and the value is the number of metrics. It replaces the *Page got slower* rule from the sitespeed.io repository, which fires on each comparison with the baseline: our WebPageReplay test records the live Wikipedia page in each test, so every edit of a page and the daily new Main Page made that rule fire, and so did changes of 1%. The file also removes that rule from Grafana (`deleteRules`). The trend needs 32 tests of a page before it can fire. The *Pages that got slower* panel on the Welcome dashboard still shows the comparisons with the baseline.

Grafana only reads files directly in its alerting folder, not in subfolders. So the server mounts this folder as that folder:

```yaml
- /root/dashboard.sitespeed.io-repo/grafana/alerting:/etc/grafana/provisioning/alerting
```

The path is a clone of this repository. */root/dashboard.sitespeed.io* on the server is not a clone: it has the Docker Compose file and the server configuration.

Grafana reads alert rules when it starts. After you change a rule, pull the change in */root/dashboard.sitespeed.io-repo* and restart Grafana.
