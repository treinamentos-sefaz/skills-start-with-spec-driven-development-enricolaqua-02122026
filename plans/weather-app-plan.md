# Plano Técnico: Weather App

## Baseline

Este plano implementa a versão 1.0 da spec. Mudanças futuras devem atualizar
este documento por análise de impacto antes de alterar tasks ou código.

## Arquitetura

```mermaid
flowchart LR
    App --> SearchBar
    App --> useWeather
    useWeather --> WeatherService
    WeatherService --> GeocodingAPI[Open-Meteo Geocoding]
    WeatherService --> ForecastAPI[Open-Meteo Forecast]
    App --> WeatherCard
    WeatherCard --> TemperatureLib
    WeatherCard --> WmoLib
```

## Modelo de dados

- `Location`: identidade, nome, coordenadas, país e região opcional.
- `WeatherData.location`: localização selecionada.
- `WeatherData.current`: temperatura, sensação, código WMO, vento e umidade.
- `AsyncState<T>`: estados `idle`, `loading`, `success` e `error`.

O modelo da baseline não contém dados diários.

## Integrações

| Operação | Endpoint | Parâmetros relevantes |
|---|---|---|
| Buscar cidades | `geocoding-api.open-meteo.com/v1/search` | `name`, `count=5`, `language=pt`, `format=json` |
| Consultar clima | `api.open-meteo.com/v1/forecast` | `latitude`, `longitude`, `current`, `timezone=auto` |

## Decisões

| Decisão | Escolha | Motivo |
|---|---|---|
| Estado assíncrono | Hook local com union type | O fluxo é pequeno e não exige store global |
| Acesso externo | Serviço isolado | Mantém fetch e parâmetros fora da UI |
| Condições | Funções puras WMO | Facilita teste e fallback |
| E2E | Rotas interceptadas | Elimina dependência da rede real |

## Estratégia de testes

| Critérios | Nível | Evidência |
|---|---|---|
| CA1.1–CA1.4 | Serviço, hook, componente e E2E | `src/services/weather.test.ts`, `src/hooks/useWeather.test.ts`, `src/components/SearchBar.test.tsx`, `e2e/search.spec.ts` |
| CA2.1–CA2.6 | Serviço, hook, componente e E2E | `src/services/weather.test.ts`, `src/hooks/useWeather.test.ts`, `src/components/WeatherCard.test.tsx`, `e2e/search.spec.ts` |
| CA3.1–CA3.4 | Unitário | `src/lib/temperature.test.ts` |
| CA4.1–CA4.3 | Unitário e componente | `src/lib/wmo.test.ts`, `src/components/WeatherCard.test.tsx` |

## Replanejamento: restauração do E2E Chromium

### Intenção

Restaurar a execução dos quatro testes existentes de `e2e/search.spec.ts` no
Chromium, sem mudar o comportamento da aplicação nem implementar previsão de
7 dias. A spec permanece inalterada; os critérios existentes de busca e clima
atual continuam sendo a referência.

### Feedback recebido

Foi relatado que `pnpm test:e2e --project=chromium e2e/search.spec.ts` falhou
4/4 em `browserType.launch`, antes de a aplicação rodar no navegador: o
Chromium headless shell terminou com `exitCode=127` por falta de
`libnspr4.so`. Esse resultado não demonstra falha funcional da aplicação;
tampouco confirma que os testes passarão após corrigir o ambiente. A baseline
E2E está bloqueada, não verificada como verde.

### Impacto e decisão

- O impacto identificado é no provisionamento das dependências nativas do
  Chromium; não há evidência para alterar código, testes, fixtures ou spec.
- Usar o instalador oficial do Playwright para Chromium e suas dependências de
  sistema, em vez de instalar apenas o navegador ou escolher manualmente uma
  biblioteca. Se isso não resolver, registrar o novo feedback e replanejar.
- A imagem `.devcontainer/devcontainer.json` executa
  `.devcontainer/post-create.sh`, que já tenta o comando oficial, mas em caso
  de falha recorre à instalação apenas do navegador e ainda pode anunciar
  setup concluído. `.devcontainer/post-start.sh` verifica apenas dependências
  do projeto. O README raiz não documenta setup; os workflows
  `.github/workflows/sdd-guard.yml` e `7-step.yml` já usam o comando oficial.
- Após confirmar a correção, o ajuste mínimo proposto é no post-create:
  não tratar o fallback browser-only como provisionamento E2E bem-sucedido e
  indicar o comando completo de recuperação quando faltarem privilégios. Não
  duplicar esse ajuste nos workflows que já usam o instalador oficial.

### Estratégia de execução e validação

1. No ambiente afetado, executar
   `pnpm exec playwright install --with-deps chromium`. Se forem necessários
   privilégios, disponibilizar um askpass apropriado e autenticar com
   `sudo -A -v`, então repetir o comando como usuário do projeto. Se a
   autenticação não estiver disponível, registrar o bloqueio; não substituir
   a instalação completa por uma instalação apenas do navegador.
2. Executar novamente
   `pnpm test:e2e --project=chromium e2e/search.spec.ts` e registrar o resultado
   dos quatro testes. Sucesso exige 4/4 aprovados, não apenas o lançamento do
   navegador.
3. Só após essa confirmação, aplicar o ajuste mínimo de provisionamento e
   validar o script e os quatro testes conforme a nova iteração abaixo.
   A reconstrução do devcontainer não está disponível neste ambiente e não
   deve ser apresentada como executada. Registrar a evidência e revisar a
   rastreabilidade aos critérios existentes.
4. Qualquer instalação ou validação vermelha gera novo feedback ao planning
   agent: atualizar este plano e as tasks antes de alterar código, testes ou
   configuração. Não antecipar correções funcionais sem esse replanejamento.

## Nova iteração: índices APT possivelmente obsoletos

### Intenção e feedback

Desbloquear T9 sem mudar a distribuição, a aplicação ou a spec. O novo feedback
relata que `pnpm exec playwright install --with-deps chromium` terminou com
exit code 100: `apt-get update` apresentou `Hit` para todos os índices, mas os
downloads de pacotes de bullseye-security, incluindo `libasound2` e `libnss3`,
retornaram HTTP 404. As datas locais relatadas de InRelease (security em
12 de setembro e bullseye em agosto de 2025) são compatíveis com índices
obsoletos servidos por cache de proxy. Essa é uma hipótese sustentada pelos
sintomas, não uma causa confirmada: ainda falta comparar os índices remotos.
Nenhum comando de investigação ou implementação foi executado nesta iteração
de planejamento.

### Impacto e decisão para a próxima execução

1. Investigar a atualização dos índices com
   `sudo -A apt-get -o Acquire::http::No-Cache=true -o Acquire::https::No-Cache=true update`.
   Registrar datas, origem e resultado dos índices e verificar se os downloads
   deixam de retornar 404; `Hit` ou sucesso isolado do update não comprova a
   resolução.
2. Se persistir, comparar o InRelease remoto obtido por HTTPS com o índice
   local (datas, conteúdo e versões referenciadas). Distinguir cache obsoleto
   de outra inconsistência antes de concluir a causa. Avaliar opções
   temporárias por invocação para transporte HTTPS e/ou atualização em um
   diretório isolado de índices APT, sem persistir alterações de configuração.
   Preservar bullseye e a validação de assinaturas: não trocar distribuição,
   usar fontes não autenticadas ou desativar verificações de segurança.
3. Após evidenciar índices e downloads coerentes, repetir o instalador oficial
   completo de T9 e executar T10. Uma nova falha deve produzir feedback e
   retornar ao planning agent antes de outro delta.
4. Manter T11 condicionada aos quatro E2E aprovados. Docker não está disponível;
   em T12, substituir a reconstrução por `bash -n` no script e execução
   controlada com `pnpm` fake em diretório isolado de sessão dentro do projeto,
   removido ao final. Cobrir instalação bem-sucedida e falha: verificar status
   de saída, mensagem de sucesso somente no primeiro caso, erro e orientação de
   recuperação no segundo, sem instalar pacotes de verdade nesses cenários.
   Executar também os quatro E2E reais com APIs interceptadas e exigir 4/4
   aprovados. Registrar explicitamente: **reconstrução de devcontainer não
   executada (Docker indisponível)**. A validação controlada não comprova
   provisionamento de um container novo.

Este replanejamento atualiza o feedforward a partir do feedback de instalação;
não autoriza mudanças funcionais nem altera os critérios existentes. A
evidência de ambiente e do script complementa, mas não substitui, a evidência
E2E de busca e clima atual.

## Nova iteração: pacotes security no arquivo oficial

### Intenção e feedback

Desbloquear T13 preservando as fontes originais e as versões dos metadados
autenticados, sem alterar a spec ou a aplicação. O refresh No-Cache retornou
`Hit` e não resolveu os 404. Os InRelease security remoto por HTTPS e local
têm `Date` de 12 de setembro de 2026; o caminho de
`libnss3_3.61-1+deb11u7` retorna 404 em `deb.debian.org/debian-security` e
200 em `https://archive.debian.org/debian-security`. Isso não confirma cache
obsoleto como causa.

A fonte temporária do arquivo oficial com `updates/main` forneceu apenas
índices vazios; o `apt-cache` passou a indicar candidatos mais antigos de
main, que não foram instalados. Repetir o instalador com as fontes originais
restaurou os índices Packages security, mas retornou os mesmos 18 downloads
404.

### Decisão e validação

1. Manter as fontes originais e obter, com
   `apt-get --print-uris --download-only install`, as URIs das dependências
   security faltantes: `libasound2`, `libglib2.0-dev`, `libavahi-client3`,
   `libcups2`, `libgbm1`, `libgl1-mesa-dri`, `libglx-mesa0`, `libnss3`,
   `libxfont2` e `xvfb`.
2. Baixar para o cache APT somente as URIs de
   `deb.debian.org/debian-security`, substituindo apenas essa origem por
   `https://archive.debian.org/debian-security`; preservar caminho, nome,
   versão e conteúdo. Comparar SHA256 de cada arquivo com os metadados
   autenticados consultados por `apt-cache show` e deixar o APT revalidá-los.
   Ausência de hash, divergência ou falha interrompe a execução e gera
   feedback para replanejamento; não tratar HTTP 200 como comprovação.
3. Após essa verificação, repetir o instalador oficial
   `pnpm exec playwright install --with-deps chromium` e executar os quatro
   E2E de T10. Não alterar fontes persistentemente, desativar assinaturas nem
   instalar candidatos antigos de main. T11 e T12 mantêm suas condições.

Esta decisão substitui a investigação proposta na iteração anterior; os
resultados aqui são feedback relatado, não execução desta etapa de planejamento.

### Evidência final da execução

- Os 18 pacotes security foram obtidos do arquivo oficial, com tamanho e
  SHA256 verificados contra os metadados originais. Nenhuma fonte APT foi
  alterada persistentemente e as assinaturas permaneceram habilitadas.
- O hook `APT::Update::Post-Invoke` da imagem apaga os pacotes em cache:
  repetir imediatamente o instalador apagou os downloads verificados e
  reproduziu os 404. Os pacotes foram novamente verificados e instalados
  pelo APT antes de outro update; em seguida,
  `pnpm exec playwright install --with-deps chromium` terminou com sucesso.
- Os quatro E2E passaram antes (5,5 s) e depois (3,6 s) do ajuste de
  `.devcontainer/post-create.sh`, sem alterar aplicação, testes ou spec.
  A evidência cobre o fluxo de busca e clima atual, erro de busca (CA1.4),
  carregamento do clima (CA2.5) e erro de clima (CA2.6).
- O post-create agora termina com erro explícito e comando completo de
  recuperação quando a instalação falha, sem fallback browser-only.
  `bash -n` e execução controlada com `pnpm` fake comprovaram sucesso e
  falha, inclusive ausência de mensagem de conclusão e de fallback na falha.
- **Reconstrução de devcontainer não executada (Docker indisponível)**.
  A recuperação dos pacotes arquivados foi específica deste ambiente;
  o ajuste do script explicita problemas de provisionamento, não corrige
  automaticamente repositórios APT indisponíveis em novos containers.

## Regra de replanejamento

Validação vermelha produz feedback para o planning agent. O agente atualiza
primeiro este plano e coordena os deltas derivados antes de nova implementação.
## Replanejamento: validação SDD global
Feedback relatado: `pnpm validate:sdd` falhou com `plan: critério ausente: CA5.1`.
Durante a correção de ambiente, a spec evoluiu externamente de 1.0 para 1.1 com CA5.1–CA5.3 (previsão de 7 dias); essa mudança deve ser preservada.
Decisão confirmada: não ajustar previsão nem o plano funcional nesta tarefa; a integração SDD da previsão é trabalho separado, fora de escopo.
Os quatro E2E Chromium passaram 4/4 em 5,5 s e 3,6 s; `bash -n` e mocks de sucesso e falha do post-create passaram.
A execução real de `bash .devcontainer/post-create.sh` terminou em `[post-create] Setup complete.` após sucesso do instalador oficial; E2E concluído, SDD global pendente pela evolução concorrente.

## Replanejamento: restauração da spec e integração do delta técnico

Feedback: `pnpm validate:sdd plan` falhou com
`spec baseline: funcionalidade ausente: F1`, pois o delta técnico havia
substituído a spec completa. Decisão confirmada: restaurar a spec 1.1 do
histórico, preservando F1–F4 e F5, e transferir o delta integral para este
plano. Validar novamente a fase `plan`, sem alterar tasks, código ou testes.

## Delta F5: previsão diária de 7 dias

### Análise de impacto

| Superfície | Impacto mínimo |
|---|---|
| `WeatherData` | Acrescentar `daily` com arrays de data, máxima, mínima e código WMO |
| Open-Meteo Forecast | Solicitar `daily=temperature_2m_max,temperature_2m_min,weather_code`, `timezone=auto` e `forecast_days=7` |
| `WeatherCard` | Preservar a região de clima atual e acrescentar uma região acessível com sete entradas diárias |
| Testes | Usar fixtures com valores distintos e provar serviço, componente e jornada E2E |

Os arrays de `daily` são relacionados pelo mesmo índice: `time[i]`,
`temperature_2m_max[i]`, `temperature_2m_min[i]` e `weather_code[i]`
representam o mesmo dia.

### Decisões do delta

| Decisão | Escolha | Alternativa descartada | Motivo |
|---|---|---|---|
| Modelo Diário | Estender `WeatherData` com os arrays retornados pela API | Criar uma segunda árvore de estado | Mantém clima atual e previsão na mesma resposta |
| Período | `forecast_days=7` | Cortar um retorno maior na UI | O contrato é aplicado na fronteira externa |
| Campos | Solicitar apenas máxima, mínima e `weather_code` | Solicitar todos os campos diários | Evita dados sem requisito |
| Apresentação | Estender `WeatherCard` | Criar outro fluxo de seleção | Preserva a jornada existente |

### Estratégia de testes do delta

| Critério | Serviço | Componente | E2E |
|---|---|---|---|
| CA5.1 | Prova `forecast_days=7` e sete datas retornadas | Prova exatamente sete entradas | Prova sete entradas após busca e seleção |
| CA5.2 | Prova os arrays `temperature_2m_max` e `temperature_2m_min` | Prova máxima e mínima associadas a cada dia | Prova máxima e mínima na jornada |
| CA5.3 | Prova o array `weather_code` | Prova descrição e representação WMO por dia | Prova a condição na jornada |

A cobertura de F2 permanece nos testes existentes de serviço, componente e
E2E para detectar regressão do clima atual.