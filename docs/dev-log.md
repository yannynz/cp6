# Receipts AI — Dev Log

## 2025-10-23 — Sessão 1

- Revisado `prd.md` para consolidar visão, escopo, arquitetura e integrações solicitadas.
- Enumeradas pendências fora de código: provisionamento do projeto Firebase (Auth, Firestore, Storage, AI Logic), habilitação de faturamento, configuração de credenciais (`google-services.json` / `firebase_options.dart`), definição das variáveis de ambiente e preparação de artefatos de teste (imagens de recibos).
- Ambiente local atualizado com Flutter 3.35.7 (canal stable) através de `source ~/.zshrc && flutter --version`; dependências básicas confirmadas.
- Projeto Flutter inicial criado com `flutter create receipts_ai`, mantendo diretórios auxiliares (`docs/`, `prd.md`) no repositório raiz para documentação paralela.
- Estrutura base alinhada ao PRD: `lib/app.dart` com Riverpod (`ReceiptsApp`), tema centralizado em `lib/core/theme/app_theme.dart` e placeholder `HomePage` em `lib/presentation/home/home_page.dart`; testes ajustados para o novo entrypoint.
- Aplicado `google-services.json` oficial (ID `cp6f-3ca35`) dentro de `android/app/`, sincronizando `applicationId`/`namespace` com `com.yannynz`.
- Ajustado Gradle Kotlin DSL: plugin `com.google.gms.google-services` registrado no nível de projeto e aplicado no módulo Android com BOM `com.google.firebase:firebase-bom:34.4.0` + dependência `firebase-analytics-ktx` para habilitar processamento do JSON.
- Dependências Flutter adicionadas conforme PRD: `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_analytics`, `firebase_ai`, `image_picker`, `intl`, `fl_chart`, mantendo `flutter_riverpod` para gerenciamento de estado.
- Executado `flutterfire configure --project=cp6f-3ca35 --android-package-name=com.yannynz --platforms=android,web --out=lib/firebase_options.dart` a partir do diretório `receipts_ai/`, gerando `lib/firebase_options.dart` e registrando automaticamente apps Android/Web no projeto Firebase.
- `main.dart` atualizado para inicializar o Firebase com `Firebase.initializeApp` usando `DefaultFirebaseOptions.currentPlatform`, garantindo suporte imediato aos ambientes Android/Web configurados.
- Estruturada camada core: `lib/core/errors.dart` (`AppException`), `lib/core/result.dart` (wrapper `Success/Failure`) e `lib/core/env.dart` para flags de execução.
- Modelos essenciais criados (`lib/data/models/*`): autenticação, recibos, extração e insights com tratamento de `Timestamp`; repositórios abstratos para Auth, Receipts e Storage em `lib/data/repositories/` para guiar implementação.
- Serviços concretos implementados:
  - `FirebaseAuthRepository`, `FirebaseReceiptRepository`, `FirebaseStorageRepository` integrando Auth, Firestore e Storage com `Result`/`AppException`.
  - `AiService` centraliza chamadas Gemini (Firebase AI) com schema estruturado, suporte a mock (`Env.useMockAi`) e endpoints de insights/chat.
- Providers Riverpod adicionados em `lib/providers/firebase_providers.dart` para expor instâncias do Firebase, repositórios e `AiService`.
- Configuração de emuladores encapsulada em `lib/core/firebase_setup.dart`, chamada após `Firebase.initializeApp` em `main.dart`.
- Fluxo de autenticação entregue: `AuthGate` troca entre `SignInPage` e `HomePage` conforme `authStateProvider`; formulários de login/cadastro/reset em `lib/presentation/auth/` com validações, feedback de erro via `AuthController` (`AutoDisposeAsyncNotifier`) e option de logout na `HomePage`.
- Implementado módulo de scanner (`lib/presentation/scanner/`): captura câmera/galeria, preview, fallback manual e persistência com compressão (`utils/image_utils.dart`), IA (`AiService`) e Firestore/Storage via use cases (`extract_receipt.dart`, `save_receipt.dart`).
- Home recebeu listagem em tempo real (`receiptListProvider`), cartão de insights gerados via Gemini (`BuildInsightsUseCase` + `insightsSummaryProvider`), gráfico de barras com `fl_chart` para gastos do mês atual e integração com `RefreshIndicator`; teste widget atualizado para refletir novo fluxo de autenticação.
- Acrescentado chatbot financeiro (`ChatPage`, `chatControllerProvider`) utilizando resumo de gastos dos últimos 60 dias; botão dedicado na AppBar do Home.
- Cartão de alerta de limite mensal (`AppConstants.monthlySpendingLimit`) com `LinearProgressIndicator` e mensagem preventiva; listagem/insights continuam atualizados via Riverpod.
- Tela de detalhes de recibo (`ReceiptDetailPage`) com edição (metadados + troca de imagem) via `UpdateReceiptUseCase` e exclusão integrada a Firestore/Storage (`DeleteReceiptUseCase`); lista principal aciona detalhamento com feedback.
- Teste adicional `build_insights_usecase_test.dart` cobre use case de insights; README substituído com instruções completas.
- Suite de testes ampliada: casos para atualização/exclusão de recibos (`receipt_usecases_test.dart`) e fluxo do `ScannerController` com overrides de providers simulados.
