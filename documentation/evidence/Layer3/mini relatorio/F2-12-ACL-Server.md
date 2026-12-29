# F2-12: ACL de proteção do Server (#35)


## Objetivo

Deixar a VLAN 20 (Student, 10.50.0.0/25) usar os serviços Web (HTTP e HTTPS), DNS (53) e ICMP do Server (10.50.0.200), com o SSH (22) bloqueado.

## Configuração

Igual no CD1 e no CD2, porque qualquer um pode ser o gateway da VLAN 20:

```
ip access-list extended STUDENT-IN
 remark Server: Web (HTTP e HTTPS)
 10 permit tcp 10.50.0.0 0.0.0.127 host 10.50.0.200 eq www
 20 permit tcp 10.50.0.0 0.0.0.127 host 10.50.0.200 eq 443
 remark Server: DNS
 30 permit udp 10.50.0.0 0.0.0.127 host 10.50.0.200 eq domain
 40 permit tcp 10.50.0.0 0.0.0.127 host 10.50.0.200 eq domain
 remark Server: ICMP
 50 permit icmp 10.50.0.0 0.0.0.127 host 10.50.0.200
 remark Server: renovacao e libertacao DHCP
 60 permit udp 10.50.0.0 0.0.0.127 eq bootpc host 10.50.0.200 eq bootps
 remark Server: SSH bloqueado
 70 deny tcp any host 10.50.0.200 eq 22 log
 remark Server: restantes portas bloqueadas
 80 deny ip any host 10.50.0.200
 remark Restante trafego: VRRP, DHCP relay, outras redes e Internet
 90 permit ip any any
!
interface Vlan20
 ip access-group STUDENT-IN in
```

## Decisões

1. **Local.** A ACL está à entrada da Vlan20, por isso o tráfego é descartado antes de chegar à VLAN 30 e só afeta a VLAN 20.
2. **Serviços permitidos (10 a 50).** Web, DNS por UDP e TCP, e ICMP.
3. **DHCP (60).** O Server também é o servidor DHCP. Sem esta regra, a regra 80 bloqueava as renovações, que o cliente envia diretamente ao Server.
4. **SSH (70).** Tem uma regra própria, com registo, para ter contador separado.
5. **Restantes portas do Server (80).** O enunciado só pede o bloqueio do SSH. Como lista os serviços permitidos, tudo o resto para o Server foi também bloqueado.
6. **Restante tráfego (90).** Mantém o VRRP, os pedidos DHCP em difusão, a Internet e as outras redes, que o objetivo não pede para restringir.

## Testes a partir do PC2 (10.50.0.10)

O Server ainda não tem servidor web instalado. Para testar as portas 80 e 443 foi usado um servidor temporário em Python, com certificado autoassinado, retirado no fim. Estes dois testes devem ser repetidos com o servidor web definitivo.

**Tabela 1: antes e depois da ACL**

| Teste | Destino | Antes | Depois |
|---|---|---|---|
| `ping` | Server | Responde | Responde |
| `dig` UDP | `www.org.local` e `example.com` no Server | Resolve | Resolve |
| `dig` TCP | `server.org.local` no Server | Resolve | Resolve |
| `curl` | `http://10.50.0.200` e `https://10.50.0.200` | HTTP 200 | HTTP 200 |
| `ssh` | Server | Chega à autenticação (`Permission denied`) | `No route to host` |
| `nc` | Server, porta 22 | Aberta | Bloqueada |
| `nc` | Server, portas 53, 80 e 443 | Abertas | Abertas |
| `nmap` | Server, porta 22 | `open` | `filtered` |
| `nmap` | Server, portas 53, 80 e 443 | `open` | `open` |
| `nmap` | Server, porta 8080 (sem serviço) | `closed` | `filtered` |
| `ping` | Gateway (.1), PC3, Management, EdgeRouter e 1.1.1.1 | Responde | Responde |
| `curl` | `http://1.1.1.1` e `https://1.1.1.1` | HTTP 301 | HTTP 301 |
| `nc` | 1.1.1.1 porta 853 e 140.82.121.4 porta 22 | Abertas | Abertas |

`filtered` quer dizer que a ACL descartou o pacote. O `No route to host` vem da resposta ICMP "administrativamente proibido" que o switch envia: o `nmap` mostra `admin-prohibited from 10.50.0.3`.

No PC5 (10.50.0.11), a porta 22 do Server passou de aberta a bloqueada e a 80 continuou aberta. O Management PC continua a chegar à porta 22 do Server.

## Contadores

CD2 (Master da VLAN 20), depois de uma passagem dos testes do PC2 e do PC5:

```
Extended IP access list STUDENT-IN
    10 permit tcp 10.50.0.0 0.0.0.127 host 10.50.0.200 eq www (15 matches)
    20 permit tcp 10.50.0.0 0.0.0.127 host 10.50.0.200 eq 443 (15 matches)
    30 permit udp 10.50.0.0 0.0.0.127 host 10.50.0.200 eq domain (2 matches)
    40 permit tcp 10.50.0.0 0.0.0.127 host 10.50.0.200 eq domain (12 matches)
    50 permit icmp 10.50.0.0 0.0.0.127 host 10.50.0.200 (3 matches)
    60 permit udp 10.50.0.0 0.0.0.127 eq bootpc host 10.50.0.200 eq bootps (1 match)
    70 deny tcp any host 10.50.0.200 eq 22 log (10 matches)
    80 deny ip any host 10.50.0.200 (6 matches)
    90 permit ip any any (73 matches)
```

Registo da regra 70:

```
*Dec 29 16:52:56.473: %SEC-6-IPACCESSLOGP: list STUDENT-IN denied tcp 10.50.0.11(43162) -> 10.50.0.200(22), 1 packet 
*Dec 29 16:52:57.603: %SEC-6-IPACCESSLOGP: list STUDENT-IN denied tcp 10.50.0.10(54492) -> 10.50.0.200(22), 1 packet 
```

## VRRP, DHCP e comutação

- Com a ACL aplicada, a VLAN 20 mantém um só Master: CD2 Master e CD1 Backup.
- Um pedido DHCP completo a partir do PC5 recebeu 10.50.0.22, com gateway 10.50.0.1 e DNS 10.50.0.200. O pedido foi feito por um script e o IP fixo do PC5 não mudou.
- Com a Gi0/0 do CD2 desligada, o CD1 passou a Master. Os testes do PC2 e do PC5, repetidos nesse estado, deram as mesmas permissões e os mesmos bloqueios, agora contados no CD1 (11 na regra 70).
- Durante a comutação, o PC2 abriu uma ligação por segundo à porta 80 do Server: não falhou nenhuma em 25. Na recuperação não falhou nenhuma em 45.
- No fim, a Gi0/0 foi religada e o CD2 voltou a Master.

## Efeitos a conhecer

- A ACL não guarda estado: uma ligação TCP iniciada pelo Server para um PC da VLAN 20 não se completa, porque a regra 80 bloqueia a resposta. O ping do Server para o PC2 funciona.
- Um serviço novo no Server fica bloqueado para a VLAN 20 até ter uma regra própria antes da 70.
- O SSH ao Server continua possível a partir da VLAN 30, porque esse tráfego não passa pelo gateway, e da VLAN 99.
