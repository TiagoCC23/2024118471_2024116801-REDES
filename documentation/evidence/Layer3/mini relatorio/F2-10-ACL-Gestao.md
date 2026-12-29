# F2-10: ACL de isolamento de gestão (#31)


## Objetivo

Permitir o acesso remoto (vty) aos switches e ao router só a partir da VLAN 99 e do Management PC, e bloquear as outras VLANs.

## Requisitos

| Requisito da issue | Estado | Evidência |
|---|---|---|
| vty só da VLAN 99 e do Management PC (`access-class`) | Cumprido nos 6 equipamentos | Configuração |
| Teste de sucesso | Cumprido | Tabela 2 |
| Teste de bloqueio | Cumprido | Tabela 3 |
| `show access-lists` | Cumprido | Contadores |

## Situação anterior

**Tabela 1: porta SSH antes da ACL, testada do PC1, PC2, PC3 e Management PC**

| Equipamento | Resultado, igual nos quatro PCs |
|---|---|
| A1, A2, A3, EdgeRouter | O SSH respondia e pedia autenticação, mas não havia utilizador criado |
| CD1, CD2 | Ligação recusada, porque não havia chave RSA e o SSH estava desligado |

Por isso, além da ACL, foi preciso criar um utilizador local em todos e a chave RSA no CD1 e no CD2.

## Configuração

Igual nos seis equipamentos:

```
ip domain name org.local
username gestor privilege 15 algorithm-type scrypt secret <password>
ip ssh version 2
ip access-list standard GESTAO-VTY
 remark Management PC
 10 permit host 10.50.0.231
 remark VLAN 99 (Management)
 20 permit 10.50.0.224 0.0.0.15
 remark Restantes origens
 30 deny any log
line vty 0 4
 access-class GESTAO-VTY in
 login local
 transport input ssh
```

Só no CD1 e no CD2, uma vez (não aparece na configuração guardada):

```
crypto key generate rsa modulus 2048
```

- O Management PC já pertence à VLAN 99. Tem uma linha própria para ter um contador separado.
- O `access-class` filtra as ligações às vty em todos os endereços do equipamento, incluindo os gateways das outras VLANs.
- O Telnet fica desligado para todos, incluindo a VLAN 99, porque envia a password em claro. O `transport input ssh` já estava configurado.

## Acesso permitido

**Tabela 2: SSH com o utilizador `gestor`**

| Origem | CD1 | CD2 | A1 | A2 | A3 | EdgeRouter |
|---|---|---|---|---|---|---|
| Management PC (10.50.0.231) | Entrou | Entrou | Entrou | Entrou | Entrou | Entrou |
| A1 (10.50.0.228, VLAN 99) | ACL permitiu, sem sessão | ACL permitiu, sem sessão | - | Entrou | Entrou | Entrou |

Do A1 para o CD1 e o CD2, a ACL aceitou a ligação (contador da linha 20), mas a sessão falhou a seguir: as duas versões de IOS não têm um algoritmo MAC em comum (`%SSH-3-NO_MATCH`).

Comando no Management PC para o CD1 e o CD2, que só oferecem algoritmos antigos:

```
ssh -oHostKeyAlgorithms=+ssh-rsa -oKexAlgorithms=+diffie-hellman-group14-sha1 gestor@10.50.0.226
```

Para os outros basta `ssh gestor@10.50.0.228`. Sessão no EdgeRouter:

```
EdgeRouter#show users
    Line       User       Host(s)              Idle       Location
   0 con 0                idle                 00:00:37
*  2 vty 0     gestor     idle                 00:00:00 10.50.0.231
```

## Acesso bloqueado

**Tabela 3: SSH para os seis equipamentos**

| Origem | VLAN | Resultado |
|---|---|---|
| PC1, PC4 | 10 | `Connection refused` nos seis |
| PC2, PC5 | 20 | `Connection refused` nos seis |
| PC3 | 30 | `Connection refused` nos seis |

Também foi recusado o SSH do PC1, PC2 e PC3 para o gateway da própria VLAN, e o SSH da VM do GNS3 para o endereço exterior do EdgeRouter. O PC1 continua a fazer ping ao CD1, ao A1 e ao EdgeRouter (0% de perda), por isso o bloqueio é só no acesso de gestão.

A porta 23 (Telnet) recusa ligações do PC1 e do Management PC nos seis.

## Contadores

EdgeRouter, depois dos testes:

```
EdgeRouter#show access-lists GESTAO-VTY
Standard IP access list GESTAO-VTY
    10 permit 10.50.0.231 (2 matches)
    20 permit 10.50.0.224, wildcard bits 0.0.0.15 (4 matches)
    30 deny   any log (8 matches)
```

**Tabela 4: linha `deny` antes e depois de uma única tentativa do PC1 a cada equipamento**

| Momento | CD1 | CD2 | A1 | A2 | A3 | EdgeRouter |
|---|---|---|---|---|---|---|
| Antes | 11 | 6 | 9 | 8 | 8 | 7 |
| Depois | 12 | 7 | 10 | 9 | 9 | 8 |

Registo no A1, com um bloqueio do PC2 e uma entrada do Management PC:

```
%SEC-6-IPACCESSLOGS: list GESTAO-VTY denied 10.50.0.10 1 packet
%SEC_LOGIN-5-LOGIN_SUCCESS: Login Success [user: gestor] [Source: 10.50.0.231] [localport: 22]
```

## Conclusão

Antes, qualquer VLAN chegava ao pedido de autenticação do A1, A2, A3 e EdgeRouter. Agora só a VLAN 99 chega, nos seis equipamentos, e as tentativas das outras VLANs são recusadas e contadas.
