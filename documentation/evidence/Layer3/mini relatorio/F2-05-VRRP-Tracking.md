# F2-05: VRRP Interface Tracking (#23)

## Objetivo

Na #20, o Backup só assumia se a interface VLAN do Master caísse. Se o Master perdesse apenas a ligação ao EdgeRouter, continuava Master. Com o tracking, o switch que perde essa ligação baixa a sua prioridade e o outro assume.

## Requisitos

| Requisito da issue | Estado | Evidência |
|---|---|---|
| Tracking dos links L3 para o Edge | Cumprido | Configuração e tabela 1 |
| Cair o uplink do Master e o Backup assumir | Cumprido nos dois switches | Tabelas 2 e 3 |

## Imagem dos switches

A imagem IOU usada antes no CD1 e no CD2 não aceita o comando `track`. Por isso, os dois passaram para IOSvL2, com as mesmas ligações. As interfaces chamam-se agora `GigabitEthernet` em vez de `Ethernet`.

## Configuração

CD1 (Master das VLANs 10 e 30):

```
track 1 interface GigabitEthernet0/0 line-protocol
interface Vlan10
 vrrp 10 track 1 decrement 20
interface Vlan30
 vrrp 30 track 1 decrement 20
```

CD2 (Master das VLANs 20 e 99):

```
track 1 interface GigabitEthernet0/0 line-protocol
interface Vlan20
 vrrp 20 track 1 decrement 20
interface Vlan99
 vrrp 99 track 1 decrement 20
```

O valor 20 faz a prioridade do Master descer de 110 para 90, abaixo dos 100 do Backup. Com um valor até 9, o Master nunca ficaria abaixo do Backup e não haveria troca.

## Antes da falha

**Tabela 1: estado normal**

| VLAN | VIP | CD1 | CD2 |
|---|---|---|---|
| 10 | 10.50.0.129 | Master (110) | Backup (100) |
| 20 | 10.50.0.1 | Backup (100) | Master (110) |
| 30 | 10.50.0.193 | Master (110) | Backup (100) |
| 99 | 10.50.0.225 | Backup (100) | Master (110) |

O track 1 está `Up` nos dois switches.

![CD1 antes da falha](23-01-CD1-antes.png)
![CD2 antes da falha](23-02-CD2-antes.png)

## Falha e recuperação no CD1

A falha foi simulada com `shutdown` na GigabitEthernet0/0 do CD1 e a recuperação com `no shutdown`.

**Tabela 2: VLANs 10 e 30**

| Momento | Track no CD1 | CD1 | CD2 |
|---|---|---|---|
| Antes | Up | Master (110) | Backup (100) |
| Ligação em baixo | Down | Backup (90) | Master (100) |
| Ligação reposta | Up | Master (110) | Backup (100) |

O regresso do CD1 a Master, sem intervenção, deve-se ao `preempt`.

![CD1 durante a falha](23-03-CD1-falha-no-CD1.png)
![CD2 durante a falha do CD1](23-04-CD2-falha-no-CD1.png)
![CD1 depois da recuperação](23-05-CD1-recuperacao.png)

**Ping contínuo do PC1 para o router (10.50.255.1), numa repetição do teste feita pelo Claude (IA):** em 55 pacotes enviados, que incluem a falha e a recuperação, foram recebidos 51 e perderam-se 4, todos na altura da falha (`icmp_seq` 16 a 19).

## Falha e recuperação no CD2

O mesmo teste foi feito na GigabitEthernet0/0 do CD2.

**Tabela 3: VLANs 20 e 99**

| Momento | Track no CD2 | CD2 | CD1 |
|---|---|---|---|
| Antes | Up | Master (110) | Backup (100) |
| Ligação em baixo | Down | Backup (90) | Master (100) |
| Ligação reposta | Up | Master (110) | Backup (100) |

![CD1 durante a falha do CD2](23-06-CD1-falha-no-CD2.png)

CD2 durante a falha:

```
CD2#show track 1
Track 1
  Interface GigabitEthernet0/0 line-protocol
  Line protocol is Down ((hw admin-down))
    9 changes, last change 00:00:15
  Tracked by:
    VRRP Vlan20 20
    VRRP Vlan99 99
CD2#show vrrp brief
Interface          Grp Pri Time  Own Pre State   Master addr     Group addr
Vl10               10  100 3609       Y  Backup  10.50.0.130     10.50.0.129
Vl20               20  90  3570       Y  Backup  10.50.0.2       10.50.0.1
Vl30               30  100 3609       Y  Backup  10.50.0.194     10.50.0.193
Vl99               99  90  3570       Y  Backup  10.50.0.226     10.50.0.225
```

CD2 depois da recuperação:

```
CD2#show track 1
Track 1
  Interface GigabitEthernet0/0 line-protocol
  Line protocol is Up
    12 changes, last change 00:00:16
  Tracked by:
    VRRP Vlan20 20
    VRRP Vlan99 99
CD2#show vrrp brief
Interface          Grp Pri Time  Own Pre State   Master addr     Group addr
Vl10               10  100 3609       Y  Backup  10.50.0.130     10.50.0.129
Vl20               20  110 3570       Y  Master  10.50.0.3       10.50.0.1
Vl30               30  100 3609       Y  Backup  10.50.0.194     10.50.0.193
Vl99               99  110 3570       Y  Master  10.50.0.227     10.50.0.225
```

**Ping contínuo do PC2 para o router (10.50.255.1), na repetição final:** em 75 pacotes seguidos, que incluem a falha e a recuperação, perderam-se 3, todos na altura da falha (`icmp_seq` 388 a 390).

## Conclusão

Quando o CD1 perdeu a ligação ao router, o CD2 passou a ser a gateway das VLANs 10 e 30 sem alterações nos PCs. Quando a ligação voltou, o CD1 recuperou o lugar. No CD2 aconteceu o mesmo com as VLANs 20 e 99, que passaram para o CD1.
