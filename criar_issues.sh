#!/usr/bin/env bash
# Requer: gh auth login  (executar na raiz do repositório)
set -e

# >>> PREENCHER com os utilizadores do GitHub <<<
USER_FILIPE="@me"
USER_TIAGO="TiagoCC23"

REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)

# Labels
gh label create "L2" --force >/dev/null
gh label create "L3" --force >/dev/null
gh label create "bloqueante" --force >/dev/null
gh label create "documentação" --force >/dev/null
gh label create "fase-1" --force >/dev/null
gh label create "fase-2" --force >/dev/null
gh label create "segurança" --force >/dev/null
gh label create "servidor" --force >/dev/null
gh label create "teste" --force >/dev/null

# Milestones
gh api "repos/$REPO/milestones" -f title="Fase 1 — L2 e Planeamento" >/dev/null || true
gh api "repos/$REPO/milestones" -f title="Fase 2 — L3, Serviços e Segurança" >/dev/null || true

# Issues
gh issue create --title "[F1-01] Limpar e reiniciar o projeto GNS3" --body-file "issues/F1-01-limpar-e-reiniciar-o-projeto-gns3.md" --label "fase-1,bloqueante" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_TIAGO"
gh issue create --title "[F1-02] Montar ligações e validar arranque (inclui teste da imagem L3)" --body-file "issues/F1-02-montar-ligacoes-e-validar-arranque-inclui-teste-da.md" --label "fase-1,bloqueante" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_TIAGO"
gh issue create --title "[F1-03] Calcular e documentar VLSM" --body-file "issues/F1-03-calcular-e-documentar-vlsm.md" --label "fase-1,documentação" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_FILIPE"
gh issue create --title "[F1-04] Criar VLANs 10, 20, 30, 99" --body-file "issues/F1-04-criar-vlans-10-20-30-99.md" --label "fase-1,L2" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_FILIPE"
gh issue create --title "[F1-05] Configurar portas de acesso" --body-file "issues/F1-05-configurar-portas-de-acesso.md" --label "fase-1,L2" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_FILIPE"
gh issue create --title "[F1-06] EtherChannels LACP (acesso ↔ distribuição)" --body-file "issues/F1-06-etherchannels-lacp-acesso-distribuicao.md" --label "fase-1,L2" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_TIAGO"
gh issue create --title "[F1-07] Trunks 802.1Q nos Port-Channels" --body-file "issues/F1-07-trunks-802-1q-nos-port-channels.md" --label "fase-1,L2" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_TIAGO"
gh issue create --title "[F1-08] Rapid-PVST+ e Root Bridges" --body-file "issues/F1-08-rapid-pvst-e-root-bridges.md" --label "fase-1,L2,segurança" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_FILIPE"
gh issue create --title "[F1-09] PortFast e BPDU Guard nas portas de acesso (A1–A3)" --body-file "issues/F1-09-portfast-e-bpdu-guard-nas-portas-de-acesso-a1-a3.md" --label "fase-1,L2,segurança" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_FILIPE"
gh issue create --title "[F1-10] Debian Server — bonding active-backup" --body-file "issues/F1-10-debian-server-bonding-active-backup.md" --label "fase-1,servidor" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_TIAGO"
gh issue create --title "[F1-11] Teste de conectividade L2 por VLAN" --body-file "issues/F1-11-teste-de-conectividade-l2-por-vlan.md" --label "fase-1,teste" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_TIAGO"
gh issue create --title "[F1-12] Guardar configs, README e evidências da Fase 1" --body-file "issues/F1-12-guardar-configs-readme-e-evidencias-da-fase-1.md" --label "fase-1,documentação" --milestone "Fase 1 — L2 e Planeamento" --assignee "$USER_FILIPE" --assignee "$USER_TIAGO"
gh issue create --title "[F2-01] SVIs e `ip routing` em CD1 e CD2" --body-file "issues/F2-01-svis-e-ip-routing-em-cd1-e-cd2.md" --label "fase-2,L3" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE"
gh issue create --title "[F2-02] VRRP por VLAN com prioridades alternadas" --body-file "issues/F2-02-vrrp-por-vlan-com-prioridades-alternadas.md" --label "fase-2,L3" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE"
gh issue create --title "[F2-03] Links L3 routed e Loopbacks" --body-file "issues/F2-03-links-l3-routed-e-loopbacks.md" --label "fase-2,L3" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_TIAGO"
gh issue create --title "[F2-04] OSPFv2 Área 0" --body-file "issues/F2-04-ospfv2-area-0.md" --label "fase-2,L3" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_TIAGO"
gh issue create --title "[F2-05] VRRP Interface Tracking" --body-file "issues/F2-05-vrrp-interface-tracking.md" --label "fase-2,L3" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE"
gh issue create --title "[F2-06] NAT/PAT no EdgeRouter" --body-file "issues/F2-06-nat-pat-no-edgerouter.md" --label "fase-2,L3" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_TIAGO"
gh issue create --title "[F2-07] Static NAT para o Web do Server" --body-file "issues/F2-07-static-nat-para-o-web-do-server.md" --label "fase-2,L3" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_TIAGO"
gh issue create --title "[F2-08] isc-dhcp-server (pools VLAN 10/20/30) + helper-address" --body-file "issues/F2-08-isc-dhcp-server-pools-vlan-10-20-30-helper-address.md" --label "fase-2,servidor" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_TIAGO"
gh issue create --title "[F2-09] BIND9 — zona direta, inversa, forwarders" --body-file "issues/F2-09-bind9-zona-direta-inversa-forwarders.md" --label "fase-2,servidor" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_TIAGO"
gh issue create --title "[F2-10] ACL — isolamento de gestão" --body-file "issues/F2-10-acl-isolamento-de-gestao.md" --label "fase-2,segurança" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE"
gh issue create --title "[F2-11] ACL — restrição da VLAN Guest" --body-file "issues/F2-11-acl-restricao-da-vlan-guest.md" --label "fase-2,segurança" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE"
gh issue create --title "[F2-12] ACL — proteção do Server" --body-file "issues/F2-12-acl-protecao-do-server.md" --label "fase-2,segurança" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE"
gh issue create --title "[F2-13] Simulação de falhas" --body-file "issues/F2-13-simulacao-de-falhas.md" --label "fase-2,teste" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE" --assignee "$USER_TIAGO"
gh issue create --title "[F2-14] Yersinia #1 — DHCP Starvation / Rogue DHCP + DHCP Snooping" --body-file "issues/F2-14-yersinia-1-dhcp-starvation-rogue-dhcp-dhcp-snoopin.md" --label "fase-2,segurança" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_TIAGO"
gh issue create --title "[F2-15] Yersinia #2 — VRRP hijacking + autenticação, DAI, IP Source Guard" --body-file "issues/F2-15-yersinia-2-vrrp-hijacking-autenticacao-dai-ip-sour.md" --label "fase-2,segurança" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE"
gh issue create --title "[F2-16] Yersinia #3 — STP root hijack + DTP" --body-file "issues/F2-16-yersinia-3-stp-root-hijack-dtp.md" --label "fase-2,segurança" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE"
gh issue create --title "[F2-17] Capturas Wireshark organizadas" --body-file "issues/F2-17-capturas-wireshark-organizadas.md" --label "fase-2,documentação" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE" --assignee "$USER_TIAGO"
gh issue create --title "[F2-18] Relatório técnico" --body-file "issues/F2-18-relatorio-tecnico.md" --label "fase-2,documentação" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE" --assignee "$USER_TIAGO"
gh issue create --title "[F2-19] Exportar projeto GNS3 e submeter no Canvas" --body-file "issues/F2-19-exportar-projeto-gns3-e-submeter-no-canvas.md" --label "fase-2,documentação" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_TIAGO"
gh issue create --title "[F2-20] Preparação da defesa" --body-file "issues/F2-20-preparacao-da-defesa.md" --label "fase-2,documentação" --milestone "Fase 2 — L3, Serviços e Segurança" --assignee "$USER_FILIPE" --assignee "$USER_TIAGO"
