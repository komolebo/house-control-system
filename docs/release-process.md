# Release process

This repository records which versions of the parts belong together. Each `house-control-*` folder is a Git submodule that points to one commit of the part's own repository.

**The rule:** to release a part, push a tag like `v1.2.0` in its repository. The rest happens by itself, up to a pull request here that waits for approval.

## Release a part

1. Merge everything that belongs to the release into the part's default branch: `main` in cloud and requirements, `master` in core, front, devices, proto and bridge.
2. Choose the version number, `vMAJOR.MINOR.PATCH`:

   | Change | Example |
   |---|---|
   | Other parts must change too, or something stops working | `v1.4.2` to `v2.0.0` |
   | Something new, the other parts keep working | `v1.4.2` to `v1.5.0` |
   | Only fixes | `v1.4.2` to `v1.4.3` |

3. In the part's own repository, tag the latest commit and push the tag. For example in `house-control-proto`:

   ```
   git switch master
   git pull
   git tag -a v1.2.0 -m "v1.2.0"
   git push origin v1.2.0
   ```

4. A minute or two later, review and merge the [pull request in this repository](https://github.com/komolebo/house-control-system/pulls).

Only tags of exactly this form count. `v1.2.0-rc1`, `v1.2` and `1.2.0` are ignored.

## What happens after the tag

1. The part's "Notify system repo" workflow starts the "Update submodules" workflow here.
2. "Update submodules" looks at all the parts and finds the newest release tag of each.
3. It opens one pull request that moves the submodules to those tags. If one is already open, it is updated, so several releases can share one pull request.
4. If a major version changed (`v1.4.2` to `v2.0.0`), the pull request gets the `breaking` label. Check that the other parts still work with it before merging.
5. `main` changes only when the pull request is merged.

Good to know:

- The workflow also runs once a day, in case a notification was missed.
- A part without a release tag stays at its commit. A part is never moved back to an older commit.
- If you close the pull request without merging, the daily run does not open it again for the same versions. The next release tag or a start by hand does.

## Start the update by hand

On GitHub, open Actions, "Update submodules", "Run workflow". Or run:

```
gh workflow run update-submodules.yml -R komolebo/house-control-system
```

To only see what would change, run this in Git Bash or Ubuntu, in this repository's folder:

```
bash .github/scripts/update-submodules.sh --dry-run
```

## Renew the token

The notification uses a GitHub token, saved in every part's repository as the secret `SYSTEM_REPO_TOKEN`. When the token expires, "Notify system repo" fails with "Bad credentials". The daily run still finds new releases.

1. Open your [fine-grained tokens](https://github.com/settings/personal-access-tokens), open the token and choose "Regenerate token". If you create a new one instead, give it access to `house-control-system` only, with the repository permission "Actions: Read and write".
2. Run this in PowerShell. It needs the [GitHub CLI](https://cli.github.com/), logged in.

   ```powershell
   $s = Read-Host 'Paste the token' -AsSecureString; $t = [Net.NetworkCredential]::new('', $s).Password.Trim(); try { Invoke-RestMethod https://api.github.com/user -Headers @{ Authorization = "Bearer $t" } -ErrorAction Stop | Out-Null; foreach ($r in 'cloud','core','front','requirements','devices','proto','bridge') { gh secret set SYSTEM_REPO_TOKEN -R "komolebo/house-control-$r" --body $t } } catch { "Not saved: $($_.Exception.Message)" }
   ```

3. When it asks, copy the token, right-click in the window to paste it, and press Enter. It is saved in all seven parts only if GitHub accepts it.

Never write the token in a file, an issue or a chat.

## GitHub settings this depends on

- In this repository: Settings, Actions, General, "Allow GitHub Actions to create and approve pull requests" is on.
- GitHub turns off the daily run after 60 days without activity in this repository. Turn it on again on the Actions page.
- A new part needs three things: its submodule here, its own `.github/workflows/notify-system-repo.yml` (copy it from another part) and the secret `SYSTEM_REPO_TOKEN`.
