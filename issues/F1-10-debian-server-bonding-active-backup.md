**Responsável:** Tiago
- [ ] CD1 e0/3 e CD2 e0/3 em trunk (permitir VLAN 30 pelo menos)
- [ ] Configurar `bond0` (`mode=1`, miimon) com ens4 + ens5 e `bond0.30`
- [ ] IP fixo do Server na VLAN 30
- [ ] Teste de failover: `ip link set ens4 down` e ver `/proc/net/bonding/bond0` + ping contínuo
- [ ] Configuração persistente após reboot


