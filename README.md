# playserv-world

The command-line tool of PlayServ. It uploads the build of your game server, from your computer or from CI.

## Install

macOS and Linux:

```bash
curl -fsSL https://github.com/playserv1/playserv-world/releases/latest/download/install.sh | sh
```

Windows, in PowerShell:

```powershell
irm https://github.com/playserv1/playserv-world/releases/latest/download/install.ps1 | iex
```

Then check it:

```bash
playserv-world version
```

If the terminal does not find the program, open a new one, or run the `export PATH` line the installer printed.

It runs on macOS (Apple silicon and Intel), Linux x64 with glibc (Ubuntu, Debian, Fedora) and Windows x64.
Nothing else is needed to run it. Uploading a build also needs Docker with buildx on the same machine.

Run the same command again to update. To install a particular version, set `PLAYSERV_WORLD_VERSION`, for example `0.1.0`.
To choose the folder, set `PLAYSERV_WORLD_DIR`.

## Upload a build

Create an API key with the permission Builds in the admin, then:

```bash
export PLAYSERV_URL='<the address the admin shows>'
export PLAYSERV_TOKEN='<your API key>'
playserv-world build upload --src ./LinuxServer --start MyGameServer.sh
```

In PowerShell, set a variable with `$env:PLAYSERV_URL = '...'`.

The command waits until PlayServ has started the build once and checked it. `playserv-world help` lists every command.

## GitHub Actions

The same command installs it on a runner, and the next steps find it. Keep the API key in a secret of your repository.

```yaml
jobs:
  upload:
    runs-on: ubuntu-latest
    steps:
      # ... the steps that build your server into ./LinuxServer
      - name: Install playserv-world
        run: curl -fsSL https://github.com/playserv1/playserv-world/releases/latest/download/install.sh | sh
      - name: Upload the build
        env:
          PLAYSERV_URL: <the address the admin shows>
          PLAYSERV_TOKEN: ${{ secrets.PLAYSERV_API_KEY }}
        run: playserv-world build upload --src ./LinuxServer --start MyGameServer.sh --comment "$GITHUB_SHA"
```

## Download by hand

Every [release](https://github.com/playserv1/playserv-world/releases) has a file for each system and `SHA256SUMS` with
their checksums.
