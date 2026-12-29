# F2-02: VRRP por VLAN com prioridades alternadas (#20)

## Objetivo

Cada VLAN tem um IP virtual (VIP) que serve de gateway aos PCs. O CD1 e o CD2 partilham esse VIP através do VRRP: o Master encaminha o tráfego e o Backup assume se o Master falhar, sem alterações nos PCs. Os Masters alternam entre VLANs para que os dois switches trabalhem em simultâneo.

## Requisitos

| Requisito da issue | Estado | Evidência |
|---|---|---|
| VIP como gateway de cada VLAN | Cumprido | Tabelas 1 e 3 |
| CD1 Master (110) nas VLANs 10/30, CD2 nas 20/99, Backup 100 | Cumprido | Tabela 1 |
| Alinhamento com os roots STP (F1-08) | Cumprido | Tabela 2 |
| `preempt` ativo e `show vrrp brief` | Cumprido | Tabelas 1 e 4 |

## VRRP

**Tabela 1: estado do VRRP em funcionamento normal**

| VLAN | VIP | CD1 | CD2 |
|---|---|---|---|
| 10 | 10.50.0.129 | Master (110) | Backup (100) |
| 20 | 10.50.0.1 | Backup (100) | Master (110) |
| 30 | 10.50.0.193 | Master (110) | Backup (100) |
| 99 | 10.50.0.225 | Backup (100) | Master (110) |

O `preempt` está ativo em todos os grupos (`Y` na coluna `Pre`). Não aparece na configuração porque é o valor por omissão do VRRP.

![VRRP no CD1](01-CD1-show-vrrp-brief.png)
![VRRP no CD2](02-CD2-show-vrrp-brief.png)

## Alinhamento com o STP

**Tabela 2: root bridge e Master por VLAN**

| VLAN | Root STP | Master VRRP |
|---|---|---|
| 10 | CD1 | CD1 |
| 20 | CD2 | CD2 |
| 30 | CD1 | CD1 |
| 99 | CD2 | CD2 |

Com o root e o Master no mesmo switch, o tráfego chega à gateway sem passar primeiro pelo outro switch de distribuição.

Na VLAN 1, os dois switches aparecem como root porque os trunks só permitem as VLANs 10, 20, 30 e 99.

![Root STP no CD1 e no CD2](03-CD1-CD2-show-spanning-tree-root.png)

## Conectividade às gateways

**Tabela 3: pings aos VIPs** (4 pacotes por teste)

| Origem | VLAN | VIP | Recebidos | Imagem |
|---|---|---|---|---|
| PC1 | 10 | 10.50.0.129 | 4/4 | [ver](05-PC1-ping-VIP-vlan10.png) |
| PC4 | 10 | 10.50.0.129 | 4/4 | [ver](06-PC4-ping-VIP-vlan10.png) |
| PC2 | 20 | 10.50.0.1 | 4/4 | [ver](07-PC2-ping-VIP-vlan20.png) |
| PC5 | 20 | 10.50.0.1 | 4/4 | [ver](08-PC5-ping-VIP-vlan20.png) |
| PC3 | 30 | 10.50.0.193 | 4/4 | [ver](09-PC3-ping-VIP-vlan30.png) |
| Management | 99 | 10.50.0.225 | 4/4 | [ver](10-Management-ping-VIP-vlan99.png) |

## Falha e recuperação

A falha foi simulada com `shutdown` na interface VLAN 10 do CD1 e a recuperação com `no shutdown`.

**Tabela 4: Master da VLAN 10 durante o teste**

| Momento | Master | Prioridade | Master addr |
|---|---|---|---|
| Antes da falha | CD1 | 110 | 10.50.0.130 |
| Interface em baixo | CD2 | 100 | 10.50.0.131 |
| Interface reposta | CD1 | 110 | 10.50.0.130 |

O VIP foi sempre 10.50.0.129. O regresso do CD1 a Master, sem intervenção, comprova o `preempt`.

Durante a falha:

```
CD2>show vrrp brief
Interface          Grp Pri Time  Own Pre State   Master addr     Group addr
Vl10               10  100 3609       Y  Master  10.50.0.131     10.50.0.129
Vl20               20  110 3570       Y  Master  10.50.0.3       10.50.0.1
Vl30               30  100 3609       Y  Backup  10.50.0.194     10.50.0.193
Vl99               99  110 3570       Y  Master  10.50.0.227     10.50.0.225
```

Depois da recuperação:

```
CD1#show vrrp brief
Interface          Grp Pri Time  Own Pre State   Master addr     Group addr
Vl10               10  110 3570       Y  Master  10.50.0.130     10.50.0.129
Vl20               20  100 3609       Y  Backup  10.50.0.3       10.50.0.1
Vl30               30  110 3570       Y  Master  10.50.0.194     10.50.0.193
Vl99               99  100 3609       Y  Backup  10.50.0.227     10.50.0.225
```

**Ping contínuo do PC1 para o PC2 (10.50.0.10) durante o teste:** [PREENCHER: pacotes enviados, recebidos e perdidos]

## Limitação

O CD2 só assume se a interface VLAN do CD1 cair. Se falhar apenas a ligação do CD1 ao router, o CD1 continua Master. Este caso é tratado na #23 (tracking do VRRP).
