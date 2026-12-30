# F2-11: ACL de restrição da VLAN Guest (#33)


## Objetivo

Deixar a VLAN 10 (Guest, 10.50.0.128/26) usar só DNS, HTTP e HTTPS para a Internet, e bloquear o acesso às redes internas.

## Configuração

Igual no CD1 e no CD2, porque qualquer um pode ser o gateway da VLAN 10:

```
ip access-list extended GUEST-IN
 remark Anuncios VRRP entre CD1 e CD2
 10 permit 112 10.50.0.130 0.0.0.1 host 224.0.0.18
 remark DHCP: pedidos dos clientes e respostas do Server ao relay
 20 permit udp any eq bootpc host 255.255.255.255 eq bootps
 30 permit udp 10.50.0.128 0.0.0.63 eq bootpc host 10.50.0.200 eq bootps
 40 permit udp host 10.50.0.200 eq bootps 10.50.0.128 0.0.0.63 eq bootps
 remark DNS interno, antes do bloqueio das redes internas
 50 permit udp 10.50.0.128 0.0.0.63 host 10.50.0.200 eq domain
 60 permit tcp 10.50.0.128 0.0.0.63 host 10.50.0.200 eq domain
 remark Student
 70 deny ip any 10.50.0.0 0.0.0.127
 remark Staff e Server
 80 deny ip any 10.50.0.192 0.0.0.31
 remark Management
 90 deny ip any 10.50.0.224 0.0.0.15
 remark Restantes enderecos internos (gateways, ligacoes, loopbacks)
 100 deny ip any 10.50.0.0 0.0.255.255
 remark Internet: DNS, HTTP e HTTPS
 110 permit udp 10.50.0.128 0.0.0.63 any eq domain
 120 permit tcp 10.50.0.128 0.0.0.63 any eq domain
 130 permit tcp 10.50.0.128 0.0.0.63 any eq www
 140 permit tcp 10.50.0.128 0.0.0.63 any eq 443
 remark Restante trafego
 150 deny ip any any log
!
interface Vlan10
 ip access-group GUEST-IN in
```

## Ordem das regras

A ACL usa a primeira regra que corresponde, por isso a ordem conta:

1. **VRRP e DHCP (10 a 40).** A ACL também filtra o que o CD1 e o CD2 recebem pela VLAN 10. Sem a regra 10, o Backup deixava de ver os anúncios do Master.
2. **DNS interno (50 e 60).** O Server (10.50.0.200) está na VLAN 30, que a regra 80 bloqueia. O DNS tem de ser permitido antes.
3. **Redes internas (70 a 100).** Há uma regra por sub-rede, para ter contadores separados, e uma para o resto de 10.50.0.0/16. Têm de vir antes da Internet, senão o HTTP para uma rede interna era aceite pela regra 130.
4. **Internet (110 a 140)** e, no fim, o bloqueio de tudo o resto com registo (150).

## Testes a partir do PC1 (10.50.0.140)

**Tabela 1: antes e depois da ACL**

| Teste | Destino | Antes | Depois |
|---|---|---|---|
| `ping` | PC2, PC3, Management, Server, gateway (.129), EdgeRouter | Responde | 100% de perda |
| `ping` | 1.1.1.1 | Responde | 100% de perda |
| `dig` | `server.org.local` no Server | Resolve | Resolve |
| `dig` UDP e TCP | `example.com` no Server | Sem resposta em 2 s (1) | Resolve |
| `dig` | `example.com` em 1.1.1.1 | Resolve | Resolve |
| `curl` | `http://example.com` e `https://example.com` | HTTP 200 | HTTP 200 |
| `nc` | Server, porta 53 | Aberta | Aberta |
| `nc` | Server, porta 22 | Aberta | Bloqueada |
| `nc` | 1.1.1.1, portas 80 e 443 | Abertas | Abertas |
| `nc` | 1.1.1.1 porta 853 e 140.82.121.4 porta 22 | Abertas | Bloqueadas |
| `nmap` | Server, portas 22, 53, 80, 443 | 22 e 53 `open`, 80 e 443 `closed` | 53 `open`, restantes `filtered` |
| `nmap` | PC2, PC3 e Management, portas 22, 80, 443 | `closed` | `filtered` |

(1) Foi a primeira consulta a esse nome e o tempo limite do teste era de 2 s. No teste seguinte passou a 6 s.

`closed` quer dizer que o pacote chegou ao destino e foi recusado. `filtered` quer dizer que não houve resposta, porque a ACL o descartou.

## Contadores

CD1, depois de uma passagem dos testes do PC1 e de um pedido DHCP do PC4. A regra 100 inclui também as tentativas do PC2 ao .129, feitas ao mesmo tempo:

```
Extended IP access list GUEST-IN
    10 permit 112 10.50.0.130 0.0.0.1 host 224.0.0.18
    20 permit udp any eq bootpc host 255.255.255.255 eq bootps (4 matches)
    30 permit udp 10.50.0.128 0.0.0.63 eq bootpc host 10.50.0.200 eq bootps (1 match)
    40 permit udp host 10.50.0.200 eq bootps 10.50.0.128 0.0.0.63 eq bootps
    50 permit udp 10.50.0.128 0.0.0.63 host 10.50.0.200 eq domain (3 matches)
    60 permit tcp 10.50.0.128 0.0.0.63 host 10.50.0.200 eq domain (14 matches)
    70 deny ip any 10.50.0.0 0.0.0.127 (9 matches)
    80 deny ip any 10.50.0.192 0.0.0.31 (30 matches)
    90 deny ip any 10.50.0.224 0.0.0.15 (17 matches)
    100 deny ip any 10.50.0.0 0.0.255.255 (21 matches)
    110 permit udp 10.50.0.128 0.0.0.63 any eq domain (1 match)
    120 permit tcp 10.50.0.128 0.0.0.63 any eq domain
    130 permit tcp 10.50.0.128 0.0.0.63 any eq www (18 matches)
    140 permit tcp 10.50.0.128 0.0.0.63 any eq 443 (29 matches)
    150 deny ip any any log (13 matches)
```

## VRRP, DHCP e comutação

- Com a ACL aplicada, a VLAN 10 mantém um só Master: CD1 Master e CD2 Backup. No CD2, a regra 10 conta os anúncios recebidos.
- Um pedido DHCP completo a partir do PC4 recebeu 10.50.0.152, com gateway 10.50.0.129 e DNS 10.50.0.200. O pedido foi feito por um script e o IP fixo do PC4 não mudou.
- Com a Gi0/0 do CD1 desligada, o CD2 passou a Master. Os testes da Tabela 1 e o pedido DHCP, repetidos nesse estado, deram os mesmos bloqueios e as mesmas permissões, agora contados no CD2.
- Durante a comutação, o PC1 abriu uma ligação à porta 80 de 1.1.1.1 por segundo: falharam 4 em 42. Na recuperação não falhou nenhuma.

## Efeitos a conhecer

- A Guest deixa de fazer ping ao seu gateway e à Internet, porque o ICMP não está na lista do que é permitido. As imagens `05-PC1-ping-VIP-vlan10.png` e `06-PC4-ping-VIP-vlan10.png` são anteriores a esta ACL.
- A ACL não guarda estado: as respostas da Guest a ligações iniciadas noutras VLANs também são bloqueadas. O ping do PC2 ao PC1 deixou de funcionar.
- O ping do PC2 aos endereços do CD1 na VLAN 10 (.129 e .130) também falha, porque chega ao CD1 pela VLAN 10, vindo do CD2.
- A regra 150 conta também as respostas DHCP em difusão que um switch recebe do outro. Não afeta os clientes, que as recebem diretamente.
- O tráfego entre dois PCs da VLAN 10 não passa pelo gateway, por isso esta ACL não o filtra.
