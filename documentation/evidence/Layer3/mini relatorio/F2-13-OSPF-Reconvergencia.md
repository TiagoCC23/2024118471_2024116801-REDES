# F2-13: Reconvergência do OSPF com queda de uma ligação L3 (#38)


## Objetivo

Desligar a ligação L3 entre o CD1 e o EdgeRouter (10.50.15.0/30) e medir quanto tempo o OSPF demora a usar o caminho alternativo, pelo CD2.

## Método

- Falha feita com `shutdown` na Gi0/0 do CD1 e recuperação com `no shutdown`. A configuração não foi alterada.
- `debug ip routing` no CD1 e no EdgeRouter para datar as mudanças de rotas, desligado no fim.
- Ping a 1.1.1.1 a cada 0,2 s, a partir do PC3 (VLAN 30, gateway no CD1) e do PC2 (VLAN 20, gateway no CD2).
- Captura nas duas ligações ao EdgeRouter: `ospf-CD1-Edge.pcap` e `ospf-CD2-Edge.pcap`.

## Rotas antes, durante e depois

**Tabela 1: rotas OSPF**

| Equipamento | Rota | Antes e depois | Durante a falha |
|---|---|---|---|
| CD1 | 0.0.0.0/0 | via 10.50.15.1 (Gi0/0) | via 10.50.15.10 (Port-channel12) |
| CD1 | 10.50.255.1/32 (EdgeRouter) | via 10.50.15.1, métrica 2 | via 10.50.15.10, métrica 3 |
| EdgeRouter | VLANs 10, 20, 30 e 99 | dois caminhos: 10.50.15.2 e 10.50.15.6 | só 10.50.15.6 |
| EdgeRouter | 10.50.255.2/32 (CD1) | via 10.50.15.2, métrica 11 | via 10.50.15.6, métrica 12 |

O `traceroute` do PC3 passou de 10.50.0.194 e 10.50.15.1 para 10.50.0.195 e 10.50.15.5.

## Tempos

**Tabela 2: falha**

| Acontecimento | Tempo |
|---|---|
| CD1 dá o vizinho EdgeRouter como perdido (`Interface down or detached`) | 0,05 s depois da queda |
| CD1 instala a nova rota por defeito, via CD2 | 5,6 s depois da queda |
| EdgeRouter retira os caminhos via CD1 | 0,1 s depois de receber o LSA pelo CD2 |
| EdgeRouter dá o CD1 como perdido na Et0/0 (`Dead timer expired`) | 36 s depois de receber o LSA |

**Tabela 3: recuperação**

| Acontecimento | Tempo |
|---|---|
| Adjacência CD1-EdgeRouter volta a `FULL` | 4,7 s depois de a interface ficar ativa |
| CD1 volta a usar a rota direta | 5,5 s depois de a interface ficar ativa |

**Tabela 4: ping a 1.1.1.1**

| Origem | Falha | Recuperação |
|---|---|---|
| PC3 (VLAN 30) | 19 perdidos, 4,1 s sem resposta | 0 perdidos |
| PC2 (VLAN 20) | 5 perdidos, 1,2 s sem resposta | 0 perdidos |

## Análise

1. **CD1.** Deteta a queda logo, porque a interface é dele. Os cerca de 5 s seguintes são a espera antes do cálculo SPF (`Initial SPF schedule delay 5000 msecs`).
2. **EdgeRouter.** A Et0/0 continua ativa, porque no GNS3 a queda no CD1 não chega ao outro lado do cabo. Reconverge pelo LSA que o CD1 envia através do CD2, e não pelo fim do dead timer (40 s). O seu SPF espera só 50 ms.
3. **PC3.** Deixou de usar o CD1 antes de este ter a nova rota OSPF: o tracking baixou a prioridade do CD1 e o CD2 passou a Master da VLAN 30. Os 4,1 s medem por isso o VRRP e o OSPF em conjunto.
4. **PC2.** O gateway é o CD2 e o caminho de ida não mudou. A explicação provável para a perda é o regresso: o EdgeRouter repartia o tráfego pelos dois caminhos e ainda enviava parte para o CD1.

## Capturas

Com o filtro `ospf` no Wireshark:

- `ospf-CD2-Edge.pcap`: LS Update do CD2 (10.50.15.6) às 21:47:26, com a queda, e o LS Ack do EdgeRouter.
- `ospf-CD1-Edge.pcap`: LS Update repetidos do EdgeRouter para o CD1, sem resposta, até ao fim do dead timer. Às 21:49:03 vê-se a troca de Database Description, LS Update e LS Ack da nova adjacência.

**Figura 1: queda.** O CD2 (10.50.15.6) envia ao EdgeRouter o LSA do CD1 (`Advertising Router: 10.50.255.2`).

![LS Update com a queda da ligação](38-01-Wireshark-queda.png)

**Figura 2: recuperação.** O CD1 e o EdgeRouter trocam DB Description, LS Update e LS Acknowledge.

![Nova adjacência entre o CD1 e o EdgeRouter](38-02-Wireshark-recuperacao.png)

Os `.pcap` estão no `.gitignore` do repositório.
