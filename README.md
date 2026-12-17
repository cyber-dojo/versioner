[![Github Action (main)](https://github.com/cyber-dojo/versioner/actions/workflows/main.yml/badge.svg)](https://github.com/cyber-dojo/versioner/actions)

# cyberdojo/versioner docker image

To create a new versioner image, after there's been a deployment of one or more microservices in 
[aws-prod](https://app.kosli.com/cyber-dojo/environments/aws-prod/snapshots/)
(eg runner, saver, web, languages-start-points, etc), simply:
- run the [record-aws-prod-versions](https://github.com/cyber-dojo/versioner/actions/workflows/record-aws-prod-versions.yml) workflow
- it opens a pull-request titled `[RELEASE=x.y.z] ...`, the release after the highest one in history
- squash- or rebase-merge it (a merge commit loses the RELEASE, so the image is not tagged `:latest`)

The workflow runs `make all_files`, which reads the aws-prod snapshot from the private
cyber-dojo Kosli org. To run it locally, first `export KOSLI_API_TOKEN=<your Kosli API key>`.


The `entrypoint` for a `cyberdojo/versioner` docker image simply prints a self-consistent, working set of 
image-name, commit-sha, image-tag, image-digest, and port-number, environment variables
for public images in dockerhub. For example:
<pre>
$ docker run --rm <b>cyberdojo/versioner:latest</b>
...
CYBER_DOJO_RUNNER_IMAGE=cyberdojo/runner
CYBER_DOJO_RUNNER_TAG=c31ef46
CYBER_DOJO_RUNNER_SHA=c31ef46df438c57268be5356e2717eaa822e8334
CYBER_DOJO_RUNNER_DIGEST=42fb72727fd50a0c1127be2ef036f2ee0a6aa9be9df5838055e65e55a37cd7ea
CYBER_DOJO_RUNNER_PORT=4597
...
CYBER_DOJO_WEB_IMAGE=cyberdojo/web
CYBER_DOJO_WEB_TAG=2498759
CYBER_DOJO_WEB_SHA=2498759f03851b85e85de2611a3a3742d54f3a6e
CYBER_DOJO_WEB_DIGEST=dbc41524d532e74b01f4da90ff15b737ac0e33132bf7338b4e20bb027e79d456
CYBER_DOJO_WEB_PORT=3000
...
</pre>

The main [cyber-dojo](https://github.com/cyber-dojo/commander/blob/master/cyber-dojo)
bash script uses these environment variables to:
- control the image identity and port number of all cyber-dojo microservice containers.
- control the [START_POINTS_BASE](https://github.com/cyber-dojo/start-points-base/actions) identity when running `cyber-dojo start-point create ...`

For example, suppose `cyberdojo/versioner:latest` is a tag for `cyberdojo/versioner:0.1.409`
(which we can see a fragment of above), and we bring up a cyber-dojo server:
<pre>
$ cyber-dojo up
Using version=<b>0.1.409</b> (public)
...
Using runner=<a href="https://github.com/cyber-dojo/runner/tree/c31ef46df438c57268be5356e2717eaa822e8334">cyberdojo/runner:c31ef46</a>
Using web=<a href="https://github.com/cyber-dojo/web/tree/2498759f03851b85e85de2611a3a3742d54f3a6e">cyberdojo/web:2498759</a>
...
</pre>

- Note: the runner service identity is `${CYBER_DOJO_RUNNER_IMAGE}:${CYBER_DOJO_RUNNER_TAG}`
- Note: the web service identity is `${CYBER_DOJO_WEB_IMAGE}:${CYBER_DOJO_WEB_TAG}`
- Note: The TAG is currently always the first seven chars of the SHA

- - - -
Integration tests can `export` these environment variables, and use them
in a `docker-compose.yml` file to bring up dependent services.
For example:
```bash
#!/usr/bin/env bash
set -Eeu
echo_env_vars() { docker run --rm cyberdojo/versioner:latest; }
export $(echo_env_vars)
docker compose --file docker-compose.yml up --detach
# ...wait for all services to be ready
# ...run your tests which depend on, eg, runner...
#
```
```yml
# docker-compose.yml
services:
  my_app:  
    depends_on:
      - runner
    ...

  runner:
    image: ${CYBER_DOJO_RUNNER_IMAGE}:${CYBER_DOJO_RUNNER_TAG}
    ...
```

- - - -
If you are working on cyber-dojo, from source,
and you want to run a cyber-dojo server which uses your
locally built image(s) one option is to explicitly replace
specific environment variables.
For example:
```bash
#!/usr/bin/env bash
set -Eeu
echo_env_vars()
{
  # Echoes all current service env-vars. See above.
  docker --log-level=ERROR run --rm cyberdojo/versioner:latest
  # Now override specific env-vars for local work-in-progress
  echo CYBER_DOJO_RUNNER_SHA=c93a9c650a8c4e7cc83545ce3f9108c2c76746d8
  echo CYBER_DOJO_RUNNER_TAG=c93a9c6
  # 
  echo CYBER_DOJO_SAVER_SHA=13b14d947fa9e873820d3e4a1e2f593735e9410a
  echo CYBER_DOJO_SAVER_TAG=13b14d9
  # ...
}
# Now export all echoed env-vars
export $(echo_env_vars)
...
```

- - - -
Alternatively you can build a `cyberdojo/versioner:latest` _fake_ _image_
which prints SHA/TAG values for your locally built image(s) (eg for runner).
You will need to hand-edit the git commit SHA values into `/bin/build_fake_image.sh`
and then run:
```bash
$ make build_fake_image
```
After use, be sure to replace it with:
```bash
$ docker pull --platform=linux/amd64 cyberdojo/versioner
```
- - - -

![cyber-dojo.org home page](https://github.com/cyber-dojo/cyber-dojo/blob/main/shared/home_page_snapshot.png)
