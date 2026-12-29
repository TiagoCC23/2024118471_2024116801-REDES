# F2-01: SVIs em CD1 e CD2 e IP de gestão em A1–A3 (#19)

**Responsável:** Filipe Silva · **Recolha:** 29/12/2026, 00:18–00:21 (WET)

Os 21 testes de conectividade passaram. Os outputs foram copiados das consolas do GNS3.

## Requisitos

| Requisito | Estado | Prova |
|---|---|---|
| `ip routing` e SVIs em CD1 e CD2 | Cumprido | Tabela 1 |
| IP de gestão e default-gateway em A1–A3 | Cumprido | Tabela 2 |
| Ping de cada PC ao seu SVI | Cumprido | Tabela 4 |

## Configuração verificada

**Tabela 1 – SVIs por VLAN**

| VLAN | Nome | Máscara | CD1 | CD2 | Gateway virtual (VRRP) | Master |
|---|---|---|---|---|---|---|
| 10 | Guest | /26 | 10.50.0.130 | 10.50.0.131 | 10.50.0.129 | CD1 |
| 20 | Student | /25 | 10.50.0.2 | 10.50.0.3 | 10.50.0.1 | CD2 |
| 30 | Staff-Server | /27 | 10.50.0.194 | 10.50.0.195 | 10.50.0.193 | CD1 |
| 99 | Management | /28 | 10.50.0.226 | 10.50.0.227 | 10.50.0.225 | CD2 |

O `ip routing` está ativo em CD1 e CD2, mas só aparece em `show running-config all`, por ser o valor por omissão.

**Tabela 2 – IPs de gestão (VLAN 99)**

| Equipamento | IP | Máscara | Gateway |
|---|---|---|---|
| A1 | 10.50.0.228 | 255.255.255.240 | 10.50.0.225 |
| A2 | 10.50.0.229 | 255.255.255.240 | 10.50.0.225 |
| A3 | 10.50.0.230 | 255.255.255.240 | 10.50.0.225 |
| Management PC | 10.50.0.231 | 255.255.255.240 | 10.50.0.225 |

## Problemas encontrados

**Tabela 3 – Problemas e correções**

| Problema | Causa | Correção |
|---|---|---|
| PC3 e Management PC sem ligação aos SVIs | Et1/0 e Et1/1 do A3 estavam na VLAN 1 | Et1/0 na VLAN 30 e Et1/1 na VLAN 99 |
| Management PC sem IP ativo | Máscara inválida (255.255.255.231) | Máscara 255.255.255.240 |
| A1–A3 sem ligação ao PC1 | Com `ip routing` ativo, o `ip default-gateway` é ignorado | `no ip routing` em A1–A3 |

## Testes

**Tabela 4 – Pings (4 pacotes cada)**

| Origem | Destino | Recebidos | Resultado |
|---|---|---|---|
| PC1 | 10.50.0.130 | 4/4 | Passou |
| PC1 | 10.50.0.131 | 4/4 | Passou |
| PC4 | 10.50.0.130 | 4/4 | Passou |
| PC4 | 10.50.0.131 | 4/4 | Passou |
| PC2 | 10.50.0.2 | 4/4 | Passou |
| PC2 | 10.50.0.3 | 4/4 (2.ª tentativa) | Passou |
| PC5 | 10.50.0.2 | 4/4 | Passou |
| PC5 | 10.50.0.3 | 4/4 | Passou |
| PC3 | 10.50.0.194 | 4/4 | Passou |
| PC3 | 10.50.0.195 | 4/4 | Passou |
| Management | 10.50.0.226 | 4/4 | Passou |
| Management | 10.50.0.227 | 4/4 | Passou |
| Management | 10.50.0.228 | 4/4 | Passou |
| Management | 10.50.0.229 | 4/4 | Passou |
| Management | 10.50.0.230 | 4/4 | Passou |
| A1 | 10.50.0.225 | 4/4 | Passou |
| A1 | 10.50.0.140 | 4/4 | Passou |
| A2 | 10.50.0.225 | 4/4 | Passou |
| A2 | 10.50.0.140 | 4/4 | Passou |
| A3 | 10.50.0.225 | 4/4 | Passou |
| A3 | 10.50.0.140 | 4/4 | Passou |

Na 1.ª tentativa, o ping do PC2 para 10.50.0.3 terminou com 3/3 pacotes, um aviso de redirect e um duplicado. Na 2.ª teve 4/4. A causa não foi apurada.

**Por testar:** se o IP do Management PC se mantém depois de reiniciar o nó.

## Outputs das consolas

### CD1

```text
CD1#show ip interface brief | include Vlan
Vlan10                 10.50.0.130     YES NVRAM  up                    up
Vlan20                 10.50.0.2       YES NVRAM  up                    up
Vlan30                 10.50.0.194     YES NVRAM  up                    up
Vlan99                 10.50.0.226     YES NVRAM  up                    up
CD1#show vrrp brief
Interface          Grp Pri Time  Own Pre State   Master addr     Group addr
Vl10               10  110 3570       Y  Master  10.50.0.130     10.50.0.129
Vl20               20  100 3609       Y  Backup  10.50.0.3       10.50.0.1
Vl30               30  110 3570       Y  Master  10.50.0.194     10.50.0.193
Vl99               99  100 3609       Y  Backup  10.50.0.227     10.50.0.225
```

### CD2

```text
CD2#show ip interface brief | include Vlan
Vlan10                 10.50.0.131     YES NVRAM  up                    up
Vlan20                 10.50.0.3       YES NVRAM  up                    up
Vlan30                 10.50.0.195     YES NVRAM  up                    up
Vlan99                 10.50.0.227     YES NVRAM  up                    up
CD2#show vrrp brief
Interface          Grp Pri Time  Own Pre State   Master addr     Group addr
Vl10               10  100 3609       Y  Backup  10.50.0.130     10.50.0.129
Vl20               20  110 3570       Y  Master  10.50.0.3       10.50.0.1
Vl30               30  100 3609       Y  Backup  10.50.0.194     10.50.0.193
Vl99               99  110 3570       Y  Master  10.50.0.227     10.50.0.225
```

### A1

```text
A1#show ip interface brief | include Vlan99
Vlan99                 10.50.0.228     YES manual up                    up
A1#show running-config interface Vlan99
Building configuration...

Current configuration : 106 bytes
!
interface Vlan99
 description Gestao A1
 ip address 10.50.0.228 255.255.255.240
 no ip route-cache
end
A1#show running-config | include default-gateway|ip routing
no ip routing
ip default-gateway 10.50.0.225
A1#ping 10.50.0.140 repeat 4
Type escape sequence to abort.
Sending 4, 100-byte ICMP Echos to 10.50.0.140, timeout is 2 seconds:
!!!!
Success rate is 100 percent (4/4), round-trip min/avg/max = 30/49/92 ms
```

### A2

```text
A2#show ip interface brief | include Vlan99
Vlan99                 10.50.0.229     YES manual up                    up
A2#show running-config interface Vlan99
Building configuration...

Current configuration : 106 bytes
!
interface Vlan99
 description Gestao A2
 ip address 10.50.0.229 255.255.255.240
 no ip route-cache
end
A2#show running-config | include default-gateway|ip routing
no ip routing
ip default-gateway 10.50.0.225
A2#ping 10.50.0.140 repeat 4
Type escape sequence to abort.
Sending 4, 100-byte ICMP Echos to 10.50.0.140, timeout is 2 seconds:
!!!!
Success rate is 100 percent (4/4), round-trip min/avg/max = 18/27/44 ms
```

### A3

```text
A3#show ip interface brief | include Vlan99
Vlan99                 10.50.0.230     YES manual up                    up
A3#show running-config interface Vlan99
Building configuration...

Current configuration : 106 bytes
!
interface Vlan99
 description Gestao A3
 ip address 10.50.0.230 255.255.255.240
 no ip route-cache
end
A3#show running-config | include default-gateway|ip routing
no ip routing
ip default-gateway 10.50.0.225
A3#show vlan brief

VLAN Name                             Status    Ports
---- -------------------------------- --------- -------------------------------
1    default                          active    Et1/2, Et1/3, Et2/0, Et2/1, Et2/2, Et2/3, Et3/0, Et3/1, Et3/2, Et3/3
10   Guest                            active
20   Student                          active
30   Staff-Server                     active    Et1/0
99   Management                       active    Et1/1
1002 fddi-default                     act/unsup
1003 token-ring-default               act/unsup
1004 fddinet-default                  act/unsup
1005 trnet-default                    act/unsup
A3#ping 10.50.0.140 repeat 4
Type escape sequence to abort.
Sending 4, 100-byte ICMP Echos to 10.50.0.140, timeout is 2 seconds:
!!!!
Success rate is 100 percent (4/4), round-trip min/avg/max = 18/33/43 ms
```

### Management PC

```text
root@Management:/# ip route
default via 10.50.0.225 dev eth0
10.50.0.224/28 dev eth0 proto kernel scope link src 10.50.0.231
```
