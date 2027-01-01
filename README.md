# house-control-system

Brings the parts of HomeNET together at fixed versions and holds the tests of the whole system.

## What is here

| Folder | What it is |
|---|---|
| `house-control-cloud` | Cloud back end and web app |
| `house-control-core` | Tablet back end |
| `house-control-front` | Tablet front end |
| `house-control-requirements` | Requirements and test cases |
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

```
git submodule update --remote house-control-cloud
git add house-control-cloud
git commit -m "Update house-control-cloud"
```

This takes the latest commit of that repository's default branch. Make changes to a part in its own repository, not here.
