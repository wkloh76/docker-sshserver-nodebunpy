# Docker Deploy NodeBunPy

![Static Badge](https://img.shields.io/badge/License-Mulan_PSL_v2-_)
![Static Badge](https://img.shields.io/badge/NodeJS-V24.22.1-_)
![Static Badge](https://img.shields.io/badge/BunJS-V1.4.3-_)
![Static Badge](https://img.shields.io/badge/Kimi_Code_CLI-V2.3.0-_)
![Static Badge](https://img.shields.io/badge/Python3-Latest-__?style=flat)
![Static Badge](https://img.shields.io/badge/OS-Ubuntu_24.04-_?style=flat)

## Objective

Design Docker images for code development with `NodeJS`, `BunJS`, and `Python3` on an SSH server. The main advantage is keeping your host machine environment clean.

## Architecture Map

```
Container filesystem (Ubuntu 24.04 + s6-overlay):

/opt/share/                    ← Development tree, created by helper --proc=devsetup
├── prj/<project>/             ← Project skeleton (working project)
├── framework/                 ← Framework contents copied here — no <framework-name> subfolder
├── atomic/                    ← Shared atomic modules: atom, molecule, organism, template, page
└── components/<comp>/         ← Component repo (cloned from Gitea or new skeleton)

/nodepath/<user>/<project>/    ← node_modules live here; the project dir holds a symlink
/build/                        ← Temporary clone area, cleaned after install
/data/                         ← Container data directory
```

> `/opt/share` is inside the container. It only appears on the host if you map a volume — the volume lines in `docker-compose.yml` are commented out (`Cannot apply in synology`).

## Project Tree

```
docker-sshserver-nodebunpy/
├── Dockerfile              ← x64 build (amd64)
├── Dockerfile.aarch64      ← ARM64 build (arm64)
├── docker-compose.yml      ← Container orchestration (deploy)
├── docker-compose-test.yml ← Container orchestration (test instance)
├── .env.example            ← Version variables template — copy this to .env
├── .env                    ← Your own copy (gitignored, not in the repo)
├── build.sh                ← Build x64 image from .env
├── build-arm.sh            ← Build ARM64 image from .env
├── build-test.sh           ← Build x64 test image
├── build-arm-test.sh       ← Build ARM64 test image
├── run.sh                  ← docker compose up -d
├── stop.sh                 ← docker compose down
├── monitor.sh              ← status | logs | health | restart
├── sources.list            ← apt sources (x64)
├── sources.list.arm        ← apt sources (arm64)
├── scripts/
│   ├── install_module.js   ← Helper script source (compiled to /usr/local/bin/helper)
│   ├── genconf.js          ← Encrypts $USER_PASSWORD into conf.toml (one-shot, removed after first run)
│   └── lsiown              ← Permission fixer
├── root/                   ← Container root files (s6-overlay services)
├── devsetup-comp-prompt.md ← devsetup spec: how --comp new/existing modes were designed
└── README.md
```

## Create the `.env` file

Every build script reads versions from `.env`, so nothing is hard-coded. Create it by copying the template:

```bash
cp .env.example .env
```

Then edit the four variables:

| Variable | Meaning | Example |
|----------|---------|---------|
| `IMG` | Image registry / repository name | `vsrnd.synology.me:3000/docker_images/noble-nodebunpy-sshserver` |
| `TAG` | Node.js version | `24.22.1` |
| `ARG1` | Bun.js version | `1.4.3` |
| `ARG2` | Kimi Code CLI version | `2.3.0` |

The image tag is built as `${IMG}:${TAG}-${ARG1}`, so `build.sh` needs no editing — change `.env` and rebuild.

> `.env` is gitignored. Keep `.env.example` as the shared reference and update it when versions change.

## Quick Start

### 1. Build & Run

```bash
# Copy env
cp .env.example .env          # Edit versions if needed

# Build image
./build.sh                    # Uses .env versions automatically

# Start container
docker compose up -d ssh_nodebunpy_deploy

# Connect
ssh test@localhost -p 9700    # password: test1234
```

### 2. Build without docker-compose

```bash
# Simple build using .env versions
./build.sh

# Or manually
docker buildx build \
  --build-arg NODE_VERSION=$(grep TAG .env | cut -d= -f2) \
  --build-arg BUN_VERSION=$(grep ARG1 .env | cut -d= -f2) \
  --build-arg KIMICODE_VERSION=$(grep ARG2 .env | cut -d= -f2) \
  -t vsrnd.synology.me:3000/docker_images/noble-nodebunpy-sshserver:$(grep TAG .env | cut -d= -f2)-$(grep ARG1 .env | cut -d= -f2) \
  -f Dockerfile.aarch64 \
  --load .
```

### 3. Useful Commands

| Task | Command |
|------|---------|
| Build (x64) | `./build.sh` |
| Build (ARM64) | `./build-arm.sh` |
| Build test image | `./build-test.sh` |
| Start | `docker compose up -d ssh_nodebunpy_deploy` |
| Stop | `docker compose down` |
| Container status | `./monitor.sh status` |
| Container logs | `./monitor.sh logs` |
| Container health | `./monitor.sh health` |
| Restart container | `./monitor.sh restart` |
| SSH in | `ssh test@localhost -p 9700` |
| Helper help | `helper --help` |
| Encrypted password | `cat ~/conf.toml` (auto-generated on first boot) |

## Helper (`install_module.js`)

Compiled into `/usr/local/bin/helper` inside the container. Four operation modes:

### `kill` — Free a port

```bash
helper --proc=kill --port=3000
```

### `install` — Re-install dependencies

Use when `package.json` has changed (new dependencies added):

```bash
helper --proc=install --dir=/opt/share/prj/myapp
```

> **Note:** `devsetup` already auto-runs `install` at the end. Only use `install` manually when you've edited `package.json` and need to refresh `node_modules`.

### `recheck` — Fix broken symlinks + auto-install

For existing projects where symlinks may be broken or `node_modules` is missing:

```bash
helper --proc=recheck --project=myapp
```

Checks and repairs:
- All atomic symlinks (`atomic/atom/`, `atomic/molecule/`, etc.)
- Component symlinks (`prj/myapp/components/`)
- Relinks `node_modules` symlink if `/nodepath/<user>/<project>/node_modules` exists but symlink is broken
- Rebuilds and relinks `node_modules` if `/nodepath/<user>/<project>/node_modules` is missing

> **Note:** Use this after `docker exec` or when symlinks become stale.

### `devsetup` — Interactive development tree setup (Q&A)

Sets up the full development tree with framework, atomic modules, and optional components:

```bash
# Basic setup (interactive Q&A)
helper --proc=devsetup --project=myapp --credentials=user:pass

# With component mode — new skeleton
helper --proc=devsetup --project=myapp --comp=newcomp --credentials=user:pass

# With component mode — existing repo
helper --proc=devsetup --project=myapp --comp=oqc --engine=webnodehonojs --credentials=user:pass
```

**Flow:**
1. **Credentials** — `user:pass` or `--credentials` flag (validated before proceeding)
2. **Project name** — from `--project` flag
3. **Framework** — lists all tags, user selects version or HEAD (default: HEAD)
4. **Engine type** — defaults to `webnodehonojs` (no prompt, override with `--engine`)
5. **Component** (optional) — `--comp=<name>` flag

**Component modes (`--comp`):**

| Mode | Behavior |
|------|----------|
| **New skeleton** | Downloads latest from `skelethon/temp-component` repo via `git archive`, replaces `package.json` placeholders (`name`, `version="unreleased"`, all `atomic.*={}`) |
| **Existing repo** | Lists all tags, user selects version or HEAD, clones full repo and checks out tag, reads `package.json.atomic` (atom, molecule, organism, template, page), auto-clones each module from its respective Gitea repo, merges all dependencies |

**Atomic types and Gitea repos:**

| Type | Gitea Repo Path |
|------|----------------|
| `atom` | `2rd_system_atom/<name>.git` |
| `molecule` | `molecule/<name>.git` |
| `organism` | `organism/<name>.git` |
| `template` | `template/<name>.git` |
| `page` | `page/<name>.git` |

**What it creates:**

```
/opt/share/
├── prj/myapp/                   ← Project skeleton (full working project)
│   ├── app.js                   ← Entry point
│   ├── engine/                  ← compmgr, workflow, sqlmanager, <selected-engine>
│   ├── atomic/                  ← atom, molecule, organism, template, page
│   │   ├── atom/                ← symlinks → /opt/share/atomic/atom/<name>/
│   │   ├── molecule/            ← symlinks → /opt/share/atomic/molecule/<name>/
│   │   └── ...                  ← (only for declared modules)
│   ├── utils/                   ← Shared utilities
│   ├── components/              ← Component symlinks
│   │   └── oqc → /opt/share/components/oqc/
│   ├── package.json             ← Merged dependencies
│   ├── node_modules → /nodepath/<user>/<project>/node_modules
│   └── coresetting.toml         ← Project config
├── framework/                   ← Shared framework (contents copied directly, no subfolder)
├── atomic/{atom,molecule,...}/  ← Shared atomic modules
└── components/oqc/              ← Component repo (cloned or skeleton)
```

**Auto-installs dependencies after setup:**

```bash
# No manual install needed — devsetup runs helper --proc=install automatically
```

## Development Workflow

### Basic project setup
```
1. helper --proc=devsetup --project=myapp --credentials=user:pass
   ↓ (auto-installs dependencies)
2. Developer works in /opt/share/prj/myapp/
   ↓
3. helper --proc=install --dir=/opt/share/prj/myapp
   (re-run when package.json changes)
```

### With component setup
```
1. helper --proc=devsetup --project=myapp --comp=oqc --credentials=user:pass
   ↓ (auto-installs dependencies)
2. Developer works in /opt/share/prj/myapp/ and /opt/share/components/oqc/
   ↓
3. helper --proc=install --dir=/opt/share/prj/myapp
   (re-run when package.json changes)
```

## Container Structure

```
Container (Ubuntu 24.04 + s6-overlay):
├── Node.js v24.22.1        ← security release, fixes CVE-2026-111497
├── Bun.js v1.4.3
├── Kimi Code CLI v2.3.0
├── Python3 + pip + venv
├── OpenSSH Server (port 2222)
├── helper                  ← Compiled install_module.js
├── /opt/share              ← Working directory (mapped from host)
├── /config                 ← SSH config
├── /app                    ← Application directory
└── /nodepath               ← Shared node_modules
```

## Engine Types

| Engine | `portlistener` | Use Case |
|--------|------|----------|
| webbunjs | 3000 | Web app with Bun |
| webnodehonojs | 3001 | Web app with Node.js + Hono |
| appservicejs | 3002 | Backend API service |
| deskelectronjs | 3002 | Desktop Electron app (falls back to the same default) |

## Mandatory Framework Modules

Always included with every project:
- **compmgr** — Component manager
- **workflow** — Workflow engine
- **sqlmanager** — Database manager (mariadb, bcrypt, etc.)

## Security

### CVE-2026-111497 — Node.js Brotli decoder out-of-bounds write (HIGH)

A flaw in the Node.js Brotli decoder allows an out-of-bounds write, which permits
remote code execution. A malicious or specially crafted Brotli-compressed response
(decompressed automatically by `zlib.brotliDecompress` / HTTP clients using
`Content-Encoding: br`) can corrupt process memory.

**Affected versions:** Node.js 26.x, 24.x, and 22.x — including the `24.21.0` previously
used by this image.

**Fixed in:** Node.js **v24.22.1** (also v26.12.1 and v22.23.4), released 21 October 2026.
`.env.example` now pins `TAG=24.22.1`; the running image must be rebuilt to pick up the patched runtime.

Rebuild the image to pick up the patched runtime:

```bash
cp .env.example .env    # TAG must be 24.22.1
./build.sh
docker compose up -d ssh_nodebunpy_deploy
```

Source: [Node.js October 2026 Security Releases](https://nodejs.org/en/blog/vulnerability/october-2026-security-releases)

### Telemetry

Kimi Code CLI sends usage data remotely by default. The compose file disables it:

```yaml
environment:
  - KIMI_DISABLE_TELEMETRY=1
```

## Notes

- **Docker daemon**: Configure insecure registry in `/etc/docker/daemon.json`
- **Volumes**: `/opt/share` maps host source code into container
- **Cross-platform**: `Dockerfile` for x64, `Dockerfile.aarch64` for ARM64
- **First access**: VS Code sets up VS Code Server automatically via Remote SSH

## Reference

- [baseimage noble](https://github.com/linuxserver/docker-baseimage-ubuntu/releases)
- [s6-overlay](https://github.com/just-containers/s6-overlay)
- [Node.js](https://nodejs.org/)
- [Bun.js](https://bun.sh/)
- [Kimi Code CLI](https://code.kimi.com/)
