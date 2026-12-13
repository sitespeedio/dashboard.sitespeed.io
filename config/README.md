# Configuration files

Each test file in [tests](../tests) uses the configuration file with the same name here. Most of them extend [desktop.json](desktop.json) or [emulatedMobile.json](emulatedMobile.json). The passwords and keys are in a file that only exists on the test server. The testrunner adds it to each test (`SITESPEEDIO_API_CONFIG_FILE`), so it does not go through the API of online.sitespeed.io. Do not let a configuration file here extend it: the sitespeed.io API client sends the content of extended files with the test. The CrUX test does not use the testrunner and extends its own file with the CrUX API key.

Chrome runs with `--force-prefers-reduced-motion`. Wikipedia then stops the pulsing dot under the watchlist star, which otherwise animates for as long as the video records: Last Visual Change was the end of the recording (about 6 seconds) and the videos were long. With it, Last Visual Change is about 0.5 seconds, and the requests and the paint metrics are the same. An `args` list in a file that extends another file replaces the list in that file, so [webpagereplay.json](webpagereplay.json) has the flag in its own list too.

**/config/secrets.json** looks something like this:

```json
{
  "graphite": {
    "host": "OUR_HOST",
    "auth": "THE_AUTH",
    "annotationScreenshot": true
  },
  "slack": {
    "hookUrl": "https://hooks.slack.com/services/THE/SECRET/S"
  },
  "resultBaseURL": "https://s3.amazonaws.com/results.sitespeed.io",
  "wikipedia": {
    "user": "THE_USER",
    "password": "THE_PASSWORD"
  },
  "s3": {
    "key": "S3_KEY",
    "secret": "S3_SECRET",
    "bucketname": "BUCKET_NAME",
    "removeLocalResult": true
  }
}
```

**/config/crux.json** has the Graphite settings and the [CrUX API key](https://www.sitespeed.io/documentation/sitespeed.io/crux/):

```json
{
  "graphite": {
    "host": "OUR_HOST",
    "auth": "THE_AUTH"
  },
  "crux": {
    "key": "YOUR_CRUX_API_KEY"
  }
}
```

You can follow the same pattern or have another setup if your repository is private.

[Read the documentation on how to configure sitespeed.io](https://www.sitespeed.io/documentation/sitespeed.io/configuration/).
