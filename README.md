# NexiliumOS

Distribuição Linux baseada no Debian Sid, feita para ser fácil de usar, com várias
opções de ambiente desktop e acessível também a computadores mais fracos.

## Gerar a ISO

Em um host Debian ou Ubuntu, com cerca de 20 GB livres:

```bash
sudo apt-get install debootstrap debian-archive-keyring squashfs-tools \
    grub-pc-bin grub-efi-amd64-bin grub-common xorriso mtools
sudo bash scripts/build.sh
```

O resultado fica em `output/NexiliumOS.iso`, junto com o `.sha256`. Cada push na
`main` também gera a ISO no GitHub Actions; o link aparece no resumo da execução.

### Publicar um release

Atualize a versão em `config/os-release` e crie uma tag na `main`:

```bash
git tag v1.0
git push origin v1.0
```

O GitHub Actions gera a ISO, divide em partes de até 2 GB e publica o release com
o SHA256. O texto vem de `.github/release-notes.md`.

## Instalar

Abra **Install NexiliumOS** na área de trabalho e escolha:

- **Offline:** KDE Plasma ou instalação mínima, sem baixar nada.
- **Online:** permite escolher o desktop e o kernel (exige internet).

| Desktop | Indicado para |
|---|---|
| KDE Plasma | Padrão, moderno e completo |
| MATE | Computadores mais fracos |
| Xfce4 | Computadores mais fracos |
| Cinnamon | Quem vem do Windows ou do Linux Mint |
| Budgie (labwc) | Visual simples, em Wayland |
| Instalação mínima | Só o sistema base em modo texto, sem desktop nem login gráfico |

| Kernel | Origem |
|---|---|
| Estável (padrão) | O mais recente do Debian Sid |
| LTS | Série 6.12, do Debian 13, com correções de segurança |

A imagem já traz os firmwares non-free de Wi-Fi, vídeo, áudio e Bluetooth, usados
pelos dois kernels.

Requisitos do instalador: 1 GB de RAM e 15 GB de disco.

O Secure Boot precisa estar desativado: o GRUB da imagem não é assinado.

Usuário da sessão live: `liveuser`, senha `live`. Ele não vai para o sistema instalado.

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `config/packages.list` | Pacotes da imagem |
| `config/rootfs/` | Arquivos copiados para a raiz do sistema |
| `config/calamares/` | Configuração do instalador |
| `config/os-release` | Nome e versão do sistema |
| `config/grub-live.cfg` | Menu de boot da ISO |
| `scripts/build.sh` | Gera a ISO |
| `scripts/chroot-setup.sh` | Configura o sistema dentro do chroot |
| `scripts/check.sh` | Verifica scripts e configs sem gerar a ISO |

## Licença

Os scripts e configurações deste repositório são distribuídos sob a
[GPL-3.0](LICENSE). Os pacotes incluídos na ISO mantêm suas próprias licenças; os
firmwares non-free são proprietários e redistribuídos conforme os termos de cada um.
