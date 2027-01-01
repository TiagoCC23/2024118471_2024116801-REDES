# F2-16: Usurpação da Root Bridge (STP) e trunk forçado (DTP) (#43)


## Objetivo

Demonstrar, a partir do atacante (PC3, VLAN 30), dois ataques de camada 2 e as respetivas contramedidas nos switches de acesso A1–A3 (objetivo 7 do enunciado, Ataque 1):

1. **STP Root Hijack** — injeção de BPDUs com prioridade 0 para usurpar o papel de Root Bridge.
2. **DTP abuse** — negociação forçada de um trunk não autorizado num porto de acesso (VLAN hopping).

## Ambiente de teste

Para não mexer no laboratório de produção (guardado e parado), o teste foi feito numa cópia, o projeto GNS3 `teste-dhcp-tiago`. A topologia é igual: PC3 liga ao porto de acesso **A3 Gi1/0** (VLAN 30). A Root Bridge legítima da VLAN 30 é o **CD1** (prioridade 4126, MAC `0ca6.2fb0.0000`). Correram apenas os nós necessários (CD1, A3 e, para aplicar as contramedidas, A1 e A2).

As tramas foram injetadas a partir do PC3 com scripts de socket em bruto (`AF_PACKET`), que produzem exatamente as mesmas tramas que os modos **STP** e **DTP** do Yersinia (BPDU de configuração a reivindicar Root com prioridade 0; trama DTP *desirable*). A versão CLI do Yersinia não injeta dentro do contentor do GNS3 sem o seu serviço/GUI; o Filipe pode reproduzir com `yersinia -G`.

MAC forjado do atacante: `02:66:de:ad:be:ef`.

## Método

- Baseline com `show spanning-tree vlan 30` e `show spanning-tree root`.
- Para o "antes", o porto A3 Gi1/0 foi posto no estado inseguro realista (BPDU Guard retirado; `switchport mode dynamic auto` para o DTP).
- Captura em cada ensaio na ligação A3 Gi1/0 ↔ PC3 (captura de link do GNS3).
- Contramedidas aplicadas e gravadas em A1, A2 e A3; ataques repetidos.

## Ataque 1 — STP Root Hijack (antes)

Com o BPDU Guard retirado do porto, o PC3 enviou BPDUs de configuração a anunciar-se como Root com prioridade 0.

**Tabela 1: Root Bridge da VLAN 30**

| Momento | Root ID | Porto-raiz do A3 |
|---|---|---|
| Antes | 4126 / `0ca6.2fb0.0000` (CD1) | Po1 (para CD1) |
| Durante o ataque | **0 / `0266.dead.beef` (atacante)** | **Gi1/0 (para PC3)** |
| Depois de parar o ataque | 4126 / `0ca6.2fb0.0000` (CD1) | Po1 |

Durante o ataque, o A3 passou a ver o atacante como Root e o Gi1/0 como porto-raiz; a ligação legítima ao CD1 (Po1) ficou *Designated*, ou seja o atacante colocou-se no caminho do tráfego (MITM). As VLANs 10, 20 e 99 **não** foram afetadas (continuaram com Root no CD1), porque o atacante só tem presença na VLAN 30 — boa ilustração do modelo por-VLAN do PVST+. O `show spanning-tree vlan 30 detail` registou 214 BPDUs recebidos no Gi1/0.

Captura: `43-01-A3-PC3-STP-root-ANTES.pcap` (28 BPDUs do atacante). No Wireshark, filtro `stp`: as tramas de `02:66:de:ad:be:ef` para `01:80:c2:00:00:00` têm `Root Identifier priority 0` e `bridge-id 0000.0266.dead.beef`.

## Ataque 2 — DTP enabling trunking (antes)

Com o porto em `dynamic auto`, o PC3 enviou tramas DTP *desirable*.

**Tabela 2: estado do porto A3 Gi1/0**

| Momento | Modo operacional | Trunk |
|---|---|---|
| Antes | static access (VLAN 30) | não |
| Durante o ataque | **trunk (802.1Q)** | **sim — VLANs 1,10,20,30,99** |

O porto de acesso converteu-se em trunk e passou a transportar **todas** as VLANs, dando ao atacante acesso a VLANs para lá da sua (VLAN hopping).

Captura: `43-02-A3-PC3-DTP-trunk-ANTES.pcap` (30 tramas DTP). Filtro `dtp`: `Status 0x03` (desirable).

## Contramedidas

Aplicadas e gravadas nas portas de acesso de **A1, A2 e A3**:

```
interface range GigabitEthernet1/0 - 1
 switchport mode access
 switchport nonegotiate
 spanning-tree portfast
 spanning-tree bpduguard enable
 spanning-tree guard root
```

(O `switchport mode access` e o `switchport nonegotiate` fecham o DTP; o `bpduguard` e o `guard root` fecham o ataque STP. Nas portas de produção — imagem IOU — os nomes são `Ethernet1/0` etc.; os comandos são iguais.)

## Ataque repetido (depois)

**Tabela 3: resultado com as contramedidas**

| Ataque | Resultado | Evidência |
|---|---|---|
| DTP | Porto mantém-se **access**, *Negotiation of Trunking: Off*; não há trunk | `43-03-A3-PC3-DTP-DEPOIS.pcap`; `show interfaces trunk` vazio |
| STP | Porto passa a **err-disabled (bpduguard)** ao receber o 1.º BPDU; Root continua no CD1 (4126) | `43-04-A3-PC3-STP-DEPOIS.pcap`; log abaixo |

Log do A3 no ataque STP (depois):

```
%SPANTREE-2-ROOTGUARD_CONFIG_CHANGE: Root guard enabled on port GigabitEthernet1/0.
%SPANTREE-2-BLOCK_BPDUGUARD: Received BPDU on port Gi1/0 with BPDU Guard enabled. Disabling port.
%PM-4-ERR_DISABLE: bpduguard error detected on Gi1/0, putting Gi1/0 in err-disable state
```

O BPDU Guard atua primeiro (desliga o porto ao primeiro BPDU). O Root Guard fica como defesa adicional: se o BPDU Guard fosse retirado, um BPDU superior colocaria o porto em *root-inconsistent* em vez de mudar a Root. O porto foi depois recuperado com `shutdown`/`no shutdown`.

## Capturas e saídas

As quatro capturas (`43-01`–`43-04`, antes/depois de STP e DTP), o resumo descodificado e as saídas de `show` estão fora do repositório (os `.pcap` estão no `.gitignore`). Os prints do Wireshark entram aqui como `43-NN-…-ANTES/DEPOIS.png` — prefixo da issue e sufixos `-ANTES`/`-DEPOIS` (convenção da #46).
