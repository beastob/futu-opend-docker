# Futu OpenD Docker (10.12.7208)

Multi-architecture Docker wrapper (`linux/amd64` + `linux/arm64`) for **Futu OpenD CLI `10.12.7208`**.

Because Futu only publishes Linux `x86_64` binaries:
- **`linux/amd64`** runs `FutuOpenD` natively.
- **`linux/arm64`** bundles `qemu-x86_64` and a minimal `x86_64` glibc/`libstdc++` sysroot so the container runs on any ARM64 Linux host without host `binfmt_misc` setup.

## Quick Start

```bash
cp .env.example .env
# Edit .env and set OPEND_LOGIN_ACCOUNT and OPEND_LOGIN_PWD_MD5 (or OPEND_LOGIN_PWD)

docker run -d --name futu-opend \
  --restart unless-stopped \
  --env-file .env \
  -p 11111:11111 \
  -v futu_opend_data:/root/.com.futunn.FutuOpenD \
  dockerhub.beastob.com/futu-opend:10.12.7208
```

### First-Time Device / SMS Verification

If your account requires SMS/2FA verification on first login:
- **Option A (Interactive Console):** Run once interactively with `-e OPEND_CONSOLE=1`:
  ```bash
  docker run --rm -it \
    --env-file .env \
    -e OPEND_CONSOLE=1 \
    -p 11111:11111 \
    -v futu_opend_data:/root/.com.futunn.FutuOpenD \
    dockerhub.beastob.com/futu-opend:10.12.7208
  ```
- **Option B (Telnet):** Set `OPEND_TELNET_IP` and `OPEND_TELNET_PORT` in `.env` and expose `-p 22222:22222`.

Persisting `/root/.com.futunn.FutuOpenD` keeps trusted device tokens and logs across container restarts.

## Building Multi-Arch Image

```bash
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t dockerhub.beastob.com/futu-opend:10.12.7208 \
  -t dockerhub.beastob.com/futu-opend:latest \
  --push .
```

## Configuration

See [`.env.example`](.env.example) for all supported environment variables, or mount your own XML file and set `OPEND_CFG_FILE=/path/to/FutuOpenD.xml`.
