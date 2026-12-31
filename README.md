## 👋 Welcome to blood 🚀  

blood README  

## Included tooling

The image includes `bash`, `shfmt`, `shellcheck`, `actionlint`, `markdownlint-cli2`,
`jq`, and `yq`. It also includes the Blood compiler, its Clang toolchain and
the musl headers for `amd64` and `arm64`, so static builds cross-compile.
For GUI tests it carries a virtual display: `Xvfb`, `xdotool`, ImageMagick,
headless `sway`, `grim` and software Mesa rendering.
  
  
## Install my system scripts  

```shell
 sudo bash -c "$(curl -q -LSsf "https://github.com/systemmgr/installer/raw/main/install.sh")"
 sudo systemmgr --config && sudo systemmgr install scripts  
```
  
## Automatic install/update  
  
```shell
dockermgr update blood
```
  
## Install and run container
  
```shell
dockerHome="/srv/$USER/docker/casjaysdev/blood/latest/volumes"
mkdir -p "$dockerHome"
git clone "https://github.com/dockermgr/blood" "$HOME/.local/share/CasjaysDev/dockermgr/blood"
cp -Rfva "$HOME/.local/share/CasjaysDev/dockermgr/blood/volumes/." "$dockerHome/"
docker run -d \
--restart always \
--privileged \
--name casjaysdev-blood-latest \
--hostname blood \
-e TZ=${TIMEZONE:-America/New_York} \
-v "$dockerHome/data:/data:z" \
-v "$dockerHome/config:/config:z" \
casjaysdev/blood:latest
```
  
## via docker-compose  
  
```yaml
services:
  ProjectName:
    image: casjaysdev/blood
    container_name: casjaysdev-blood
    environment:
      - TZ=America/New_York
      - HOSTNAME=blood
    volumes:
      - "/srv/$USER/docker/casjaysdev/blood/latest/volumes/data:/data:z"
      - "/srv/$USER/docker/casjaysdev/blood/latest/volumes/config:/config:z"
    restart: always
```
  
## Get source files  
  
```shell
dockermgr download src casjaysdev/blood
```
  
OR
  
```shell
git clone "https://github.com/casjaysdev/blood" "$HOME/Projects/github/casjaysdev/blood"
```
  
## Build container  
  
```shell
cd "$HOME/Projects/github/casjaysdev/blood"
buildx 
```
  
## Authors  
  
🤖 casjay: [Github](https://github.com/casjay) 🤖  
⛵ casjaysdev: [Github](https://github.com/casjaysdev) [Docker](https://hub.docker.com/u/casjaysdev) ⛵  

