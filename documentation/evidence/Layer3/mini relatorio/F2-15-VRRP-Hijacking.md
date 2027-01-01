# F2-15: Usurpação do Master VRRP (Priority Zero/255) (#41)


## Objetivo

Demonstrar, a partir do atacante (PC3, VLAN 30), o roubo do papel de Master VRRP para intercetar o tráfego da VLAN, e as contramedidas (objetivo 7 do enunciado, Ataque 2):

1. **VRRP hijacking** — injeção de anúncios VRRP falsos com prioridade alta (255) para assumir o papel de Master e ficar dono do gateway virtual.
2. Contramedidas: **autenticação VRRP** no CD1/CD2, e **DAI + IP Source Guard** sobre o DHCP Snooping.

## Ambiente de teste

Feito na cópia GNS3 `teste-dhcp-tiago` (produção intacta). VRRP corre no CD1 e CD2 (IOSvL2), grupo 30 na VLAN 30: VIP **10.50.0.193** (VRID 30, MAC virtual `00:00:5e:00:01:1e`). Baseline: **CD1 é Master** (prioridade 110), CD2 Backup (100), sem autenticação. Atacante PC3 = 10.50.0.210.

As tramas foram injetadas do PC3 com um script de socket em bruto (`AF_PACKET`) que produz os mesmos anúncios VRRPv2 que o modo **VRRP** do Yersinia ("become master"). O Filipe pode reproduzir com `yersinia -G`.

## Ataque — VRRP hijacking (antes)

O PC3 enviou anúncios VRRPv2 (VRID 30, VIP 10.50.0.193) com **prioridade 255** e origem no MAC virtual.

**Tabela 1: grupo VRRP 30**

| Momento | Estado do CD1 | Master addr |
|---|---|---|
| Antes | Master (prio 110) | 10.50.0.194 (CD1) |
| Durante o ataque | **Backup** | **10.50.0.210 (atacante)** |
| Depois de parar | Master (prio 110) | 10.50.0.194 (CD1) |

Log do CD1: `%VRRP-6-STATECHANGE: Vl30 Grp 30 state Master -> Backup`. Com prioridade 255 > 110, o atacante venceu a eleição e ficou dono do VIP 10.50.0.193 (o gateway da VLAN 30), colocando-se no caminho do tráfego de saída da VLAN (MITM/DoS). A origem no MAC virtual ainda envenena a tabela de MAC dos switches para a porta do PC3.

Captura: `41-01-VRRP-hijack-ANTES.pcap` (22 anúncios do atacante). Filtro `vrrp` no Wireshark: anúncios de `10.50.0.210` com *priority 255*, `authtype none`, VIP 10.50.0.193.

> Nota (Priority Zero): a prioridade 0 é o caso especial em que o Master anuncia que vai deixar de o ser, para forçar uma eleição imediata. Enviada por um atacante a fingir-se do Master, provoca um corte rápido (DoS). A prioridade 255 (demonstrada) faz o oposto: toma o lugar.

## Contramedida 1 — Autenticação VRRP

A imagem IOSvL2 só oferece autenticação **text** (não MD5). Aplicada ao grupo 30 no CD1 e no CD2:

```
interface Vlan30
 vrrp 30 authentication text RDS30key
```

**Depois (ataque repetido):** o CD1 **manteve-se Master** e rejeitou os anúncios do atacante:

```
%VRRP-4-BADAUTHTYPE: Bad authentication from 10.50.0.210, group 30, type 0, expected 1
```

Captura: `41-02-VRRP-hijack-DEPOIS.pcap` — 18 anúncios prio 255 do atacante foram ignorados, enquanto o CD1 continuou a anunciar-se (prio 110).

> Limitação: a autenticação text do VRRPv2 leva a chave em claro no anúncio. Trava esta injeção (sem chave), mas um atacante que capture um anúncio legítimo depois de ativada a autenticação fica a saber a chave. É defesa útil, não criptografia forte; o MD5 seria melhor mas não existe nesta imagem.

## Contramedida 2 — DAI + IP Source Guard

Configurados no A3 (DAI na VLAN 30 com uplinks/port-channels fidedignos; `ip verify source` no acesso Gi1/0) e com um binding estático para o PC3, já que os PCs não têm concessão DHCP registada no snooping:

```
ip arp inspection vlan 30
interface range GigabitEthernet0/0 - 3   (uplinks)
 ip arp inspection trust
interface GigabitEthernet1/0              (acesso)
 ip verify source
! binding estático (os PCs usam IP fixo):
ip dhcp snooping binding 0242.84ef.8c00 vlan 30 10.50.0.210 interface Gi1/0 expiry 100000
```

**Limitação do laboratório:** a imagem virtual (IOSvL2/IOU) aceita a configuração — `show ip arp inspection vlan 30` dá *Operation: Active* — mas **não filtra no plano de dados**: um ARP forjado do PC3 a reivindicar o gateway (`sender 10.50.0.193`) chega à porta não-fidedigna e os contadores do DAI mantêm-se a 0 (sem *IP Validation Failures*). O DAI e o IP Source Guard são funcionalidades de ASIC; em switches Catalyst reais estas tramas seriam descartadas. Por isso a eficácia ficou por comprovar em laboratório; a configuração fica pronta para o equipamento real.

Cuidado para produção: o DAI/IPSG precisa de bindings (DHCP Snooping ativo com concessões, ou bindings estáticos para os IP fixos), senão bloqueia os PCs legítimos.

## Capturas e saídas

As capturas (`41-01` antes, `41-02` depois), o resumo descodificado e as saídas de `show` estão fora do repositório (os `.pcap` estão no `.gitignore`). Os prints do Wireshark entram aqui como `41-NN-…-ANTES/DEPOIS.png` — prefixo da issue e sufixos `-ANTES`/`-DEPOIS` (convenção da #46).
