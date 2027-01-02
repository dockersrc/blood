# 👋 Welcome to Blood 🚀

A multi-architecture development image for the alpha Blood programming language.
The image installs the latest published Blood release when it is built.

## Included tooling

The image includes `bash`, `shfmt`, `shellcheck`, `actionlint`,
`markdownlint-cli2`, `jq`, `yq`, and the SQLite command-line tools. It also
includes the Blood compiler, Clang,
and musl development headers for Linux `amd64` and `arm64` builds. GUI tests
can use `Xvfb`, `xdotool`, ImageMagick, headless `sway`, `grim`, and software
Mesa rendering.

## Install my system scripts

```shell
sudo bash -c "$(curl -q -LSsf "https://github.com/systemmgr/installer/raw/main/install.sh")"
sudo systemmgr --config && sudo systemmgr install scripts
```

## Automatic install/update

```shell
dockermgr update os blood
```

## Install and run container

```shell
mkdir -p "/var/lib/srv/root/docker/casjaysdev/blood/latest"
git clone "https://github.com/dockersrc/blood" "$HOME/.local/share/CasjaysDev/dockermgr/blood"
cp -Rfva "$HOME/.local/share/CasjaysDev/dockermgr/blood/rootfs/." "/var/lib/srv/root/docker/casjaysdev/blood/latest/"
docker run -d \
  --restart always \
  --privileged \
  --name casjaysdev-blood-latest \
  --hostname blood \
  -e "TZ=${TIMEZONE:-America/New_York}" \
  -v "/var/lib/srv/root/docker/casjaysdev/blood/latest/data:/data:z" \
  -v "/var/lib/srv/root/docker/casjaysdev/blood/latest/config:/config:z" \
  casjaysdev/blood:latest
```

## via docker-compose

```yaml
services:
  blood:
    image: casjaysdev/blood:latest
    container_name: casjaysdev-blood-latest
    environment:
      - TZ=America/New_York
      - HOSTNAME=blood
    volumes:
      - "/var/lib/srv/root/docker/casjaysdev/blood/latest/data:/data:z"
      - "/var/lib/srv/root/docker/casjaysdev/blood/latest/config:/config:z"
    restart: always
```

## Get source files

```shell
dockermgr download src os blood
```

## Build container

```shell
git clone "https://github.com/dockersrc/blood" "$HOME/Projects/github/dockersrc/blood"
cd "$HOME/Projects/github/dockersrc/blood" && buildx all
```

## Authors

🤖 casjay: [GitHub](https://github.com/casjay) 🤖
⛵ casjaysdev: [GitHub](https://github.com/dockersrc)
[Docker](https://hub.docker.com/u/casjaysdev) ⛵
