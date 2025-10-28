# Receipts AI

Aplicativo Flutter que captura cupons fiscais, extrai informações-chave com Gemini 2.5 Flash, armazena no Firebase e gera insights gráficos e conversacionais sobre gastos.

## Visão Geral

- **Autenticação**: e-mail/senha via Firebase Auth (criar conta, login, reset).
- **Scanner**: captura por câmera ou galeria, compressão (JPEG 85%), upload no Storage e extração estruturada (JSON) com Gemini usando `responseSchema`.
- **Persistência**: recibos salvos no Firestore com metadados (loja, total, categoria, timestamps, imagem).
- **Home**:
  - Insights textuais gerados pela IA para os últimos 60 dias.
  - Gráfico por categoria (mês atual) com `fl_chart`.
  - Alertas de limite mensal configurável (`AppConstants.monthlySpendingLimit`).
  - Listagem ordenada de recibos recentes com detalhamento, edição (metadados/imagem) e exclusão.
- **Chatbot financeiro**: histórico curto com perguntas sobre gastos recentes (60 dias).
- **Camadas**: Riverpod para estado, use cases para orquestração e serviços separados para Auth/Firestore/Storage/AI.

## Pré-requisitos

- Flutter 3.35.7+ (`flutter --version`).
- Projeto Firebase com Auth, Firestore, Storage e Firebase AI Logic (Gemini 2.5 Flash).
- `google-services.json` em `android/app/` (já incluído para `cp6f-3ca35`).
- `firebase_options.dart` gerado via `flutterfire configure` (Android/Web).
- Opcional: Docker + Firebase Emulators/Mock AI (estrutura em `prd.md`).

## Configuração de Ambiente

O app usa flags de compilação (`dart-define`) para habilitar emuladores ou mock de IA:

```bash
# Ambiente real (produção)
flutter run \
  --dart-define=USE_EMULATORS=false \
  --dart-define=USE_MOCK_AI=false

# Ambiente local com emuladores e mock AI
flutter run \
  --dart-define=USE_EMULATORS=true \
  --dart-define=USE_MOCK_AI=true \
  --dart-define=MOCK_AI_URL=http://localhost:8088
```

Quando `USE_EMULATORS=true`, o app conecta automaticamente em `localhost:8080/9099/9199`. Ajuste `AppConstants.monthlySpendingLimit` em `lib/core/constants.dart` conforme sua política.

## Executando o app

1. Garanta que o projeto Firebase esteja ativo (ou suba os emuladores `docker compose up -d` na pasta descrita no PRD).
2. Instale dependências:
   ```bash
   flutter pub get
   ```
3. Execute em dispositivo/emulador:
   ```bash
   flutter run --dart-define=USE_EMULATORS=false --dart-define=USE_MOCK_AI=false
   ```
   Ajuste flags conforme ambiente desejado.

## Testes

Rodar testes de unidade/widget:

```bash
flutter test
```

Cobertura atual:
- `build_insights_usecase_test.dart`: valida geração de payload e retorno da IA.
- `receipt_usecases_test.dart`: cobre atualização/exclusão com repositórios fake.
- `scanner_controller_test.dart`: garante happy path e falha sem imagem.
- `widget_test.dart`: valida renderização da tela de login com providers mockados.

## Estrutura de Pastas Principal

```
lib/
 ├─ app.dart
 ├─ core/
 │   ├─ constants.dart
 │   ├─ errors.dart
 │   ├─ firebase_setup.dart
 │   └─ result.dart
 ├─ data/
 │   ├─ models/
 │   ├─ repositories/
 │   └─ services/
 ├─ domain/
 │   └─ usecases/
 ├─ providers/
 └─ presentation/
     ├─ auth/
     ├─ chat/
     ├─ home/
     ├─ scanner/
     └─ ...
```

Referências detalhadas de implementação, prompts e decisões constam em `docs/dev-log.md` e `prd.md`.

## Próximos Passos

- Adicionar edição/remoção de recibos e detalhamento individual.
- Expandir cobertura de testes (scanner, chat, repos). 
- Automatizar CI (ex.: `flutter analyze` + `flutter test`).
- Documentar screenshots e exemplos de prompts em `docs/` para entrega final.

## Créditos

Projeto baseado no PRD Receipts AI (CP6) com integrações oficiais do Firebase e Gemini. Consulte sempre a documentação oficial para atualizações:
- [FlutterFire](https://firebase.flutter.dev/)
- [Firebase AI Logic](https://firebase.google.com/docs/vertex-ai)
- [Gemini responseSchema](https://ai.google.dev/)
