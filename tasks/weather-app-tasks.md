# Tasks: Weather App

## Baseline concluída

| ID | Entrega | Critério de feito | Rastreia | Estado |
|---|---|---|---|---|
| T1 | Tipos do domínio | `Location`, `WeatherData` e `AsyncState` compilam em strict mode | Plano: modelo de dados | Concluída |
| T2 | Funções de temperatura | Conversão e formatação possuem testes unitários | CA3.1–CA3.4 | Concluída |
| T3 | Mapeamento WMO | Descrição, emoji e fallback possuem testes unitários | CA4.1–CA4.3 | Concluída |
| T4 | Serviço Open-Meteo | Busca e clima atual tratam sucesso e erro HTTP | CA1.2, CA1.4, CA2.1–CA2.6 | Concluída |
| T5 | Estado assíncrono | Hook expõe busca, seleção, loading, sucesso e erro | CA1.3, CA2.5, CA2.6 | Concluída |
| T6 | Busca acessível | Campo, botão e resultados seguem o contrato observável | CA1.1–CA1.4 | Concluída |
| T7 | Card de clima atual | Card apresenta todos os dados da F2 | CA2.1–CA2.4 | Concluída |
| T8 | Fluxo integrado | Busca, seleção e clima atual passam no E2E determinístico | CA1.1–CA2.6 | Concluída |

## Regra para incrementos

Novas tasks são adicionadas sem reescrever as concluídas. Cada task nova precisa
de ID único, dependências, superfícies afetadas, critério de feito e CA rastreado.

## Incremento: restaurar E2E Chromium

| ID | Entrega | Dependências | Superfícies | Critério de feito | Rastreia | Estado |
|---|---|---|---|---|---|---|
| T9 | Provisionar Chromium e dependências oficiais no ambiente afetado | T13 | Ambiente do sistema e Playwright | `pnpm exec playwright install --with-deps chromium` termina com sucesso após a recuperação dos pacotes | CA1.1–CA1.4, CA2.1–CA2.6: busca e clima atual existentes | Concluída |
| T10 | Reexecutar os quatro testes existentes | T9 | `e2e/search.spec.ts`, Chromium | `pnpm test:e2e --project=chromium e2e/search.spec.ts` resulta em 4/4 aprovados | CA1.2, CA1.4, CA2.1–CA2.6: seleção, clima, loading e erros | Concluída: 4/4 em 5,5 s |
| T11 | Persistir o provisionamento sem sucesso enganoso | T10 | `.devcontainer/post-create.sh` | Exigir instalação completa, retornar erro e orientar recuperação com `--with-deps` quando falhar, sem fallback browser-only; preservar aplicação, testes e spec | CA1.1–CA1.4, CA2.1–CA2.6: infraestrutura da evidência E2E existente | Concluída |
| T12 | Validar o setup persistido e revisar rastreabilidade | T11 | `.devcontainer/post-create.sh`, diretório temporário de sessão, `e2e/search.spec.ts`, plano e tasks | `bash -n` e execução controlada com `pnpm` fake comprovam sucesso e falha: erro não anuncia conclusão nem tenta fallback e orienta recuperação completa. Remover temporários e executar quatro E2E reais. Registrar que reconstrução de devcontainer não foi executada (Docker indisponível) | CA1.2, CA1.4, CA2.1–CA2.6: seleção, clima, loading e erros | Concluída: verificações do script aprovadas; E2E 4/4 em 3,6 s; reconstrução não executada |
| T13 | Desbloquear downloads security antes de repetir T9 | Nenhuma | Metadados e cache APT, sem alteração persistente de fontes | Obter URIs via `apt-get --print-uris --download-only install`, recuperar somente pacotes security do arquivo oficial preservando versões e verificar tamanho e SHA256 contra metadados autenticados; deixar APT revalidar, sem desativar assinaturas ou instalar candidatos antigos de main | CA1.1–CA1.4, CA2.1–CA2.6: infraestrutura da evidência de busca e clima atual | Concluída: 18 pacotes verificados e instalados |

### Feedback e limites desta iteração

- T9 falhou com exit 100: o update relatou `Hit`, mas pacotes de
  bullseye-security (`libasound2`, `libnss3` e outros) retornaram 404.
  A hipótese inicial de cache obsoleto não foi confirmada: o refresh No-Cache
  também retornou `Hit`, e os InRelease security remoto HTTPS e local têm
  `Date` de 12 de setembro de 2026.
- O caminho de `libnss3_3.61-1+deb11u7` retorna 404 na origem security e 200
  no arquivo oficial. A fonte temporária `updates/main` forneceu índices
  vazios e candidatos mais antigos de main, não instalados; com fontes
  originais, Packages security voltou, mas o instalador repetiu 18 downloads
  404. T13 agora preserva os metadados originais e verifica os arquivos antes
  de T9; T10 continua exigindo 4/4 E2E aprovados.
- Docker não está disponível. T12 usa validação controlada do script e E2E
  reais, com a limitação de reconstrução registrada explicitamente.
- O hook APT de pós-update apagava o cache verificado antes da instalação.
  A recuperação foi repetida, seguida de instalação via APT antes do update;
  o instalador oficial então terminou com sucesso. Evidências finais e
  limites estão registrados no plano.
### Status após replanejamento SDD
- E2E concluído: 4/4 em 5,5 s e 3,6 s; `bash -n`, mocks de sucesso/falha e post-create real passaram após o instalador oficial.
- SDD global pendente: `pnpm validate:sdd` falhou com `plan: critério ausente: CA5.1`; integração da previsão de 7 dias da spec 1.1 externa segue fora de escopo.