# house-control-system

Brings the parts of HomeNET together at fixed versions and holds the tests of the whole system.

## What is here

| Folder | What it is |
|---|---|
| `house-control-cloud` | Cloud back end and web app |
| `house-control-core` | Tablet back end |
| `house-control-front` | Tablet front end |
| `house-control-devices` | Sensor firmware |
| `house-control-bridge` | Firmware of the Bluetooth bridge between the sensors and the tablet |
| `house-control-proto` | Interface specifications between the parts |
| `house-control-requirements` | Requirements and test cases |
| `compose.yaml`, `seed` | Containers that run the parts together, and their test data |
| `tests` | System and acceptance tests (none written yet) |

The `house-control-*` folders are Git submodules. Each one points to a fixed commit of its own repository.

## Get everything

```
git clone --recurse-submodules https://github.com/komolebo/house-control-system.git
```

If you already cloned without the submodules:

```
git submodule update --init
```

After pulling new changes, run `git submodule update --init` again to get the versions they point to.

## Move a part to a newer version

This happens by itself when a part gets a release tag:

1. Push a tag like `v1.2.0` in the part's own repository. Only tags of this form count, so `v1.2.0-rc1` is ignored.
2. That repository starts the "Update submodules" workflow here. The workflow also runs once a day, in case a notification was missed.
3. The workflow opens a pull request that moves the part to the tagged commit. If that pull request is already open, it is updated instead, so several new releases share one.
4. If the first number changed (`v1.4.0` to `v2.0.0`), the pull request gets the `breaking` label.
5. Nothing changes on `main` until the pull request is approved and merged.

A part without a release tag stays at its commit, and a part is never moved back to an older commit. If you close the pull request without merging, the daily run does not open it again for the same versions.

To start it by hand, open Actions, "Update submodules", "Run workflow", or:

```
gh workflow run update-submodules.yml -R komolebo/house-control-system
```

To only see what would change, run `bash .github/scripts/update-submodules.sh --dry-run` in Git Bash or Ubuntu.

Make changes to a part in its own repository, not here.

### One-time setup

- In this repository: Settings, Actions, General, turn on "Allow GitHub Actions to create and approve pull requests".
- In every part's repository: a secret named `SYSTEM_REPO_TOKEN`. It holds a fine-grained personal access token that can reach only `house-control-system`, with the permission "Actions: Read and write". When the token expires, make a new one and replace the secret. Until then the daily run still finds new releases.
- GitHub turns off the daily run after 60 days without activity in this repository. Turn it on again on the Actions page.

## Run everything in containers

You need Docker with Docker Compose. On Windows it can run inside Ubuntu (WSL).

The settings and test passwords are in `.env`, which is not committed. `start.sh` creates it from `.env.example` the first time.

Run these commands in this folder:

| What | Command |
|---|---|
| Start everything | `./start.sh` |
| See what is running | `docker compose ps` |
| Read the messages of one part | `docker compose logs -f cloud-back` |
| Stop, keep the data | `./stop.sh` |
| Stop and delete all test data | `./stop.sh -v` |

If Docker runs in Ubuntu (WSL), open Ubuntu and go to this folder first, for example `cd /mnt/d/HomeNet/house-control-system`. To start everything from PowerShell instead:

```
wsl -d Ubuntu --cd /mnt/d/HomeNet/house-control-system ./start.sh
```

| Part | Name in Compose | Address |
|---|---|---|
| Cloud web app | `cloud-web` | http://127.0.0.1:3001 |
| Cloud back end | `cloud-back` | http://127.0.0.1:3000 |
| Tablet front end | `tablet-web` | http://127.0.0.1:3004 |
| Tablet back end | `tablet-back` | http://127.0.0.1:8000/api/sensors/ |
| Mail sent by the cloud | `mail` | http://127.0.0.1:8025 |

Log in to the cloud web app as `owner` or `guest`, with `TEST_USER_PASSWORD` from `.env`. Mail never leaves the computer: it all arrives at the mail address above.

### Test a change in one part

1. By default the versions fixed in this repository run. To run your own clone instead, set its folder in `.env`, for example `CORE_DIR=../house-control-core`. The clone needs the `Dockerfile` and the address settings from this setup.
2. Rebuild and restart only that part: `./start.sh tablet-back`

### Known limits

- The tablet screen connects, but shows no sensors: this version of the tablet back end does not answer the request for the list.
- The tablet view inside the cloud web app (Start button) shows built-in sample sensors. Its `tablet-front` package has a fixed address.
- Do not test changing a profile photo: that part is not replaced by a test version.
