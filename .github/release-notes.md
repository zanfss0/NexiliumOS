**NexiliumOS @VERSION@**, uma distribuição baseada no Debian Sid, com cinco desktops e dois kernels à escolha.

## Baixar

O GitHub limita cada arquivo a 2 GB, por isso a ISO vem em duas partes. Baixe `NexiliumOS-@VERSION@.iso.parte1` e `NexiliumOS-@VERSION@.iso.parte2` na mesma pasta e junte:

**Linux**
```bash
cat NexiliumOS-@VERSION@.iso.parte1 NexiliumOS-@VERSION@.iso.parte2 > NexiliumOS-@VERSION@.iso
sha256sum NexiliumOS-@VERSION@.iso
```

**Windows (Prompt de Comando)**
```bat
copy /b NexiliumOS-@VERSION@.iso.parte1+NexiliumOS-@VERSION@.iso.parte2 NexiliumOS-@VERSION@.iso
certutil -hashfile NexiliumOS-@VERSION@.iso SHA256
```

O resultado deve ser:
`@SHA256@`

## O que tem

- **Desktops:** KDE Plasma, MATE, Xfce4, Cinnamon, Budgie (labwc) ou instalação mínima, só em modo texto.
- **Kernels:** estável, o mais recente do Debian Sid, ou LTS (6.12).
- Firmwares non-free de Wi-Fi, vídeo, áudio e Bluetooth.
- Instalação offline (KDE ou mínima) ou online (todos os desktops e kernels).

Requisitos do instalador: 1 GB de RAM e 15 GB de disco. O Secure Boot precisa estar desativado. Usuário da sessão live: `liveuser`, senha `live`.

## Testes e limitações

Esta ISO foi gerada automaticamente pelo GitHub Actions, com os pacotes do Debian Sid do dia. Os testes foram feitos em uma ISO anterior, gerada com os mesmos scripts.

**Testado em máquina virtual:** a ISO abre em BIOS e em UEFI, e os seis tipos de sistema foram instalados e ligados.

**Ainda não testado:**
- Computador real.
- As etapas de particionamento, usuário, idioma e teclado do instalador.
- Instalação em UEFI e com disco criptografado.

Faça backup dos seus dados e, de preferência, experimente antes em uma máquina virtual. Problemas podem ser relatados nas [Issues](https://github.com/zanfss0/NexiliumOS/issues).

Licença: GPL-3.0.
