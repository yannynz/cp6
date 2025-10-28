# PRD — **Receipts AI** (CP6)

## 1) Visão & Objetivos

**Objetivo:** App mobile (Flutter/Android) que:

1. Autentica usuário por **e-mail/senha** (Firebase Auth).
2. **Fotografa** um cupom.
3. Extrai **total, data/hora, estabelecimento, categoria** usando **Gemini 2.5 Flash** (Firebase AI Logic) com **saída estruturada (JSON)**.
4. Persiste no **Firestore** + imagem no **Storage**.
5. Exibe lista de cupons, **insights** gerados pela IA e **gráfico** por categoria.
6. Fornece **chatbot** para perguntas sobre gastos.

**“JWT equivalente”:** usamos o **ID Token** do Firebase (JWT assinado), obtido via `FirebaseAuth.instance.currentUser?.getIdToken()`, adequado para autorização em regras do Firestore/Storage e potencial backend futuro.

**Critérios de sucesso (MVP nota 6+):**

* Login funcional (criar/entrar/sair, reset senha).
* Captura de imagem + extração via IA + persistência.
* Lista de cupons.
* 1 insight textual + 1 gráfico por categoria.
* README com passos, prompts e trechos assistidos por Copilot.

**Extras (para nota 7–8):**

* Chatbot financeiro simples.
* Alertas locais de gasto mensal (limite).

---

## 2) Escopo

### IN

* Flutter app web (focado no apartir dai temos base para todos).
* Firebase: Auth (email/senha), Firestore, Storage, AI Logic (Gemini 2.5 Flash / Flash-Lite).
* Docker Compose: **Firebase Emulators** (Auth/Firestore/Storage) + **Mock IA** (Node) opcional <vamos bater na api do gemini flash mesmo>.
* Regras de segurança Firestore/Storage.
* Estrutura limpa de código (camadas, estados, testes básicos).
* Observabilidade mínima (logs completos em tudo afim de achar os principais erros; Crashlytics opcional).

### OUT

* WEB
* Backend proprietário (não necessário).
* OCR de itens linha a linha.
* Pagamentos/assinaturas.

---

## 3) Arquitetura

### 3.1 Diagrama (alto nível)

```
Flutter (UI + Domain + Data)
  ├── Firebase Auth (email/senha)  → ID Token (JWT)
  ├── Firestore (receipts, stats)
  ├── Storage (imagens)
  └── Firebase AI Logic (Gemini 2.5 Flash) → extração + insights + chat
Docker (dev)
  ├── Firebase Emulators (Auth/Firestore/Storage)
  └── Mock IA (Node) [opcional para offline]
```

### 3.2 Tecnologias

* **Flutter 3.x**
* **firebase_core, firebase_auth, cloud_firestore, firebase_storage, firebase_ai**
* **image_picker, intl, fl_chart**
* Gerência de estado: **Riverpod** (ou Provider; aqui sugerimos Riverpod).
* Lint: **flutter_lints**.
* Testes: **flutter_test** (unit/widget) + mocks simples.

---

## 4) Modelagem de Dados

### 4.1 Coleção `users/{uid}`

```
{
  "email": "user@example.com",
  "createdAt": Timestamp
}
```

### 4.2 Coleção `receipts/{docId}`

```
{
  "userId": "uid",
  "store": "Supermercado X",
  "total": 123.45,                // double
  "category": "alimentacao",      // enum
  "ts": "2025-11-06T12:34:00-03:00", // ISO 8601
  "rawDate": "06/11/2025 12:34",
  "imageUrl": "gs://.../uid/docId.jpg",
  "createdAt": Timestamp
}
```

**Categorias permitidas:** `alimentacao, transporte, lazer, saude, contas, outros`.

### 4.3 (opcional) `stats/{uid_month}`

```
{
  "userId": "uid",
  "yearMonth": "2025-11",
  "byCategory": { "alimentacao": 580.0, "transporte": 120.0, ... },
  "updatedAt": Timestamp
}
```

*(No MVP, agregue em memória ao consultar; `stats` é opcional.)*

---

## 5) Regras de Segurança

### 5.1 Firestore rules (MVP)

```
// firestore.rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function isOwner() {
      return request.auth != null && request.auth.uid == resource.data.userId;
    }
    match /users/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
    match /receipts/{doc} {
      allow create: if request.auth != null && request.resource.data.userId == request.auth.uid;
      allow read, update, delete: if isOwner();
    }
  }
}
```

### 5.2 Storage rules

```
// storage.rules
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /receipts/{uid}/{fileName} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

---

## 6) Fluxos de Usuário & Aceitação

### 6.1 Autenticação (email/senha)

* **Criar conta**: email válido, senha ≥ 6 chars.
* **Login**: sucesso leva à Home.
* **Esqueci a senha**: envia e-mail de reset.
* **Logout**: retorna à tela de login.

**Aceite:**

* Usuário loga, recebe ID Token (JWT) e vê apenas seus dados.
* Operações no Firestore/Storage só funcionam autenticado conforme regras.

### 6.2 Captura & Extração

* Usuário abre “Scanner”, tira foto do cupom.
* App comprime imagem (JPEG ~85%, máx. 1600px lado maior).
* Upload para Storage → obtém `imageUrl`.
* Chamada **Gemini 2.5 Flash** com **responseSchema** (JSON).
* Parse seguro; salva documento em `receipts`.

**Aceite:**

* Erros de extração exibem mensagem amigável + opção de editar manualmente antes de salvar.
* Doc salvo aparece na lista.

### 6.3 Listagem

* Home lista `receipts` do usuário (ordem desc. por `createdAt`).
* Paginação (limit 20 + “carregar mais”).

### 6.4 Insights

* Consulta últimos 60 dias, agrega por mês/categoria.
* Envia resumo **sintético** ao Gemini para gerar 3 bullets + 1 recomendação.
* Mostra **gráfico** por categoria (mês atual).

### 6.5 Chatbot (extra)

* Tela Chat: input → envia pergunta + anexa **resumo de gastos** (JSON).
* Exibe resposta; mantém histórico curto (para custo/latência).

### 6.6 Alertas (extra)

* Ao salvar novo cupom, se total do mês > limite, mostra alerta (SnackBar/Dialog).

---

## 7) Qualidade, Performance & Robustez

* **Compressão de imagem** antes de upload (menos latência/custo).
* **Timeouts** nas chamadas de IA (ex.: 20s) + **retry** leve (1x).
* **Fallback manual**: se IA falhar, abrir formulário pré-preenchido com “chutes” (ex.: só total).
* **Validadores**: total ≥ 0; data válida; categoria em enum.
* **Paginação** nas listas.
* **Uso de `responseSchema`** na IA p/ **JSON bem-formado**.
* **Controle de contexto** no chat (limitar histórico).
* **Logs** (debug) e toasts amigáveis.

---

## 8) Estrutura do Projeto (Flutter)

```
lib/
 ├─ app.dart                 // MaterialApp + rotas
 ├─ main.dart                // init Firebase, Providers
 ├─ core/
 │   ├─ errors.dart          // Exceptions, Failure
 │   ├─ result.dart          // Result<T> util
 │   └─ env.dart             // chaves/flags (mock IA, endpoints)
 ├─ data/
 │   ├─ models/
 │   │   ├─ receipt.dart
 │   │   └─ user_profile.dart
 │   ├─ services/
 │   │   ├─ auth_service.dart
 │   │   ├─ firestore_service.dart
 │   │   ├─ storage_service.dart
 │   │   └─ ai_service.dart   // Gemini (AI Logic) + mock fallback
 │   └─ repositories/
 │       └─ receipt_repo.dart
 ├─ domain/
 │   └─ usecases/
 │       ├─ extract_and_save_receipt.dart
 │       └─ build_insights.dart
 ├─ presentation/
 │   ├─ login/
 │   ├─ home/
 │   ├─ scanner/
 │   ├─ insights/
 │   └─ chat/
 └─ providers/               // Riverpod providers
```

---

## 9) Detalhes de Implementação (código essencial)

### 9.1 Dependências

```bash
flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage firebase_ai
flutter pub add image_picker intl fl_chart flutter_riverpod
```

### 9.2 Inicialização (main.dart)

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const App());
}
```

### 9.3 Auth (email/senha)

```dart
final auth = FirebaseAuth.instance;

Future<UserCredential> signUp(String email, String pass) =>
  auth.createUserWithEmailAndPassword(email: email, password: pass);

Future<UserCredential> signIn(String email, String pass) =>
  auth.signInWithEmailAndPassword(email: email, password: pass);

Future<void> resetPassword(String email) =>
  auth.sendPasswordResetEmail(email: email);

Future<String?> idToken() => auth.currentUser?.getIdToken(); // JWT
```

### 9.4 Upload da imagem (compress + Storage)

```dart
final XFile? photo = await ImagePicker().pickImage(source: ImageSource.camera);
if (photo == null) throw Exception("Canceled");

final bytes = await photo.readAsBytes();
// (opcional) compressão com pacote de compressão de imagens, ou native codec

final uid = FirebaseAuth.instance.currentUser!.uid;
final fileName = "${DateTime.now().millisecondsSinceEpoch}.jpg";
final ref = FirebaseStorage.instance.ref("receipts/$uid/$fileName");
await ref.putData(bytes, SettableMetadata(contentType: "image/jpeg"));
final imageUrl = await ref.getDownloadURL();
```

### 9.5 Chamada à IA — **extração estruturada**

```dart
import 'package:firebase_ai/firebase_ai.dart';
import 'dart:convert';

final ai = FirebaseAI.instance.googleAI();
final model = ai.generativeModel(modelName: "gemini-2.5-flash"); // ou flash-lite

final receiptSchema = Schema.object(
  properties: {
    "store": Schema.string(),
    "total": Schema.number(),
    "category": Schema.enumString(values: [
      "alimentacao","transporte","lazer","saude","contas","outros"
    ]),
    "rawDate": Schema.string(),
    "ts": Schema.string(), // ISO 8601 -03:00
  },
  required: ["store","total","category","ts"],
);

final prompt = content()
  ..text("""
Extraia JSON conforme schema. Regras:
- moeda BRL
- converta data/hora para ISO 8601 (America/Sao_Paulo, -03:00)
- se faltar categoria, estime
Retorne SOMENTE JSON.
""")
  ..image(await photo.readAsBytes()); // ou .imageUri(imageUrl)

final result = await model.generateContent(
  prompt,
  generationConfig: GenerationConfig(
    responseMimeType: "application/json",
    responseSchema: receiptSchema,
    temperature: 0.2,
  ),
);
final data = jsonDecode(result.text!);
```

### 9.6 Persistência no Firestore

```dart
await FirebaseFirestore.instance.collection("receipts").add({
  "userId": uid,
  "store": data["store"],
  "total": (data["total"] as num).toDouble(),
  "category": data["category"],
  "ts": data["ts"],
  "rawDate": data["rawDate"] ?? "",
  "imageUrl": imageUrl,
  "createdAt": FieldValue.serverTimestamp(),
});
```

### 9.7 Insights (IA redigindo)

```dart
final monthAgg = await _loadMonthAggregation(uid); // soma por categoria + comparação mês anterior
final chat = model.startChat(history: [
  Content.text("Você é um analista financeiro pessoal. Responda curto e claro.")
]);

final res = await chat.sendMessage(Content.text("""
Dados (JSON):
${jsonEncode(monthAgg)}
Tarefa:
- 3 bullets de insights (comparações mês a mês)
- 1 recomendação prática
"""));

final insightsText = res.text ?? "Sem insights.";
```

### 9.8 Gráfico (fl_chart)

```dart
BarChart(BarChartData(
  barGroups: [
    BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: gastos['alimentacao'] ?? 0)]),
    BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: gastos['transporte'] ?? 0)]),
    // ...
  ],
));
```

### 9.9 Chatbot (extra)

```dart
final chat = model.startChat(history: []);
final summary = await _buildQuickSummary(uid); // JSON com totais por categoria/mês
final res = await chat.sendMessage(Content.text("""
Resumo: ${jsonEncode(summary)}
Pergunta: ${userQuestion}
"""));
final answer = res.text ?? "Não consegui responder.";
```

---

## 10) Docker Compose (Dev Local “um comando”)

> **Objetivo:** rodar **emuladores do Firebase** localmente (Auth/Firestore/Storage) e, se desejar, um **Mock de IA** (Node) para desenvolvimento **offline**.
> Em produção, o app usa **Firebase real + AI Logic real** (config por `.env`/flavors).

**Estrutura de arquivos (raiz do repo):**

```
/docker/
  docker-compose.yml
  firebase/
    Dockerfile               # usa openjdk + firebase-tools
    firebase.json
    firestore.rules
    storage.rules
    seed/seed.js             # opcional, cria usuários/dev data
  mock-ai/
    Dockerfile
    server.js
.env.dev
.env.prod
```

### 10.1 `docker/docker-compose.yml`

```yaml
version: "3.9"
services:
  firebase-emulators:
    build:
      context: ./firebase
    container_name: fb-emulators
    ports:
      - "4000:4000"   # UI
      - "8080:8080"   # Firestore
      - "9099:9099"   # Auth
      - "9199:9199"   # Storage
    volumes:
      - ./firebase/firestore.rules:/workspace/firestore.rules
      - ./firebase/storage.rules:/workspace/storage.rules
      - ./firebase/firebase.json:/workspace/firebase.json
      - firebase_data:/workspace/data
    command: >
      bash -lc "
        firebase emulators:start --import=./data --export-on-exit
      "
  mock-ai:
    build:
      context: ./mock-ai
    container_name: mock-ai
    environment:
      - PORT=8088
    ports:
      - "8088:8088"
volumes:
  firebase_data:
```

### 10.2 `docker/firebase/Dockerfile`

```dockerfile
FROM node:20-bullseye
RUN npm i -g firebase-tools@13
WORKDIR /workspace
COPY firebase.json firestore.rules storage.rules ./
```

### 10.3 `docker/firebase/firebase.json`

```json
{
  "emulators": {
    "ui": { "enabled": true, "port": 4000 },
    "auth": { "port": 9099 },
    "firestore": { "port": 8080 },
    "storage": { "port": 9199 }
  },
  "firestore": { "rules": "firestore.rules" },
  "storage": { "rules": "storage.rules" }
}
```

### 10.4 `docker/mock-ai/Dockerfile`

```dockerfile
FROM node:20-bullseye
WORKDIR /app
COPY server.js .
EXPOSE 8088
CMD ["node", "server.js"]
```

### 10.5 `docker/mock-ai/server.js`

```js
// Mock simples que retorna JSON compatível com schema de recibo
const http = require('http');
const PORT = process.env.PORT || 8088;
const server = http.createServer((req, res) => {
  if (req.method === 'POST' && req.url === '/extract') {
    // ignorando imagem; retorna dado fake determinístico
    const out = {
      store: "Loja Mock",
      total: 123.45,
      category: "alimentacao",
      rawDate: "06/11/2025 12:34",
      ts: "2025-11-06T12:34:00-03:00"
    };
    res.writeHead(200, {'Content-Type': 'application/json'});
    return res.end(JSON.stringify(out));
  }
  if (req.method === 'POST' && req.url === '/insights') {
    const out = {
      text: "- Alimentação subiu 15%.\n- Transporte caiu 8%.\n- Recom: defina teto de R$600."
    };
    res.writeHead(200, {'Content-Type': 'application/json'});
    return res.end(JSON.stringify(out));
  }
  res.writeHead(404); res.end();
});
server.listen(PORT, () => console.log('Mock AI on', PORT));
```

### 10.6 **Uso**

```bash
cd docker
docker compose up -d
# Emuladores e Mock IA em segundos.
# UI dos emuladores: http://localhost:4000
```

---

## 11) Configuração do App (ambientes)

### 11.1 `.env.dev` (usa emuladores + mock)

```
USE_EMULATORS=true
FIRESTORE_EMULATOR_HOST=localhost:8080
FIREBASE_AUTH_EMULATOR_HOST=localhost:9099
FIREBASE_STORAGE_EMULATOR_HOST=localhost:9199
USE_MOCK_AI=true
MOCK_AI_URL=http://localhost:8088
```

### 11.2 `.env.prod` (Firebase real + AI real)

```
USE_EMULATORS=false
USE_MOCK_AI=false
# AI Logic usa configuração do SDK do Firebase + projeto real
```

*(No Flutter, injete via flavors/build configs ou arquivo `env.dart` com `const bool kUseEmulators = bool.fromEnvironment(...);`.)*

### 11.3 Ponte para Emuladores (Flutter)

```dart
if (kUseEmulators) {
  FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
  await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
  FirebaseStorage.instance.useStorageEmulator('localhost', 9199);
}
```

### 11.4 Ponte para Mock IA

```dart
if (kUseMockAI) {
  final out = await http.post(Uri.parse("$mockAiUrl/extract"), body: bytes);
  // se não mock, usar Firebase AI Logic (Gemini 2.5 Flash) como acima
}
```

---

## 12) UX / Telas

1. **Login**: email, senha, criar conta, esqueci senha.
2. **Home**: listagem (`store`, `total`, `category`, `ts`), FAB “+” para Scanner.
3. **Scanner**: câmera → preview → “Extrair” → formulário editável → “Salvar”.
4. **Insights**: 3 bullets + 1 recomendação; **gráfico** por categoria (mês atual).
5. **Chat** (extra): histórico curto, campo de texto.

**Acessibilidade:** toques grandes, labels, feedback de carregamento; mensagens de erro claras.

---

## 13) Testes

* **Unit**:

  * Parser de JSON da IA (campos obrigatórios, tipos).
  * Agregador por categoria/mês.
* **Widget**:

  * Fluxo de Login (mock Auth).
  * Lista de recibos (com emuladores).
* **Integração (dev)**:

  * Extrair via Mock IA e salvar em Firestore emulado.

---

## 14) Entrega & README

README deve conter:

* Como subir **Docker** (`docker compose up -d`), como rodar **Flutter**.
* Prints das telas e dos prompts (extração/insights/chat).
* Explicação breve do **Gemini 2.5 Flash**, AI Logic e por que **responseSchema**.
* Trechos assistidos pelo Copilot (com prints do VS Code).
* Limitações e próximos passos.

---

## 15) Guia de Código Limpo

* **Camadas** claras (presentation/domain/data).
* **Providers** (Riverpod) por feature.
* **Tratamento de erro** unificado (`Failure`, `Result<T>`).
* **Nomeação** consistente; evite abreviações.
* **Null-safety**: checagens explícitas.
* **Evite lógica** em Widgets → use UseCases/Repos.
* **Comentários** apenas onde agrega contexto, não óbvio.
* **Lint** sem warnings (CI opcional com `flutter analyze`).

---

## 16) Passo a passo final (cola para o time)

1. **Suba emuladores**: `cd docker && docker compose up -d`
2. **Crie projeto Flutter** + deps (lista acima).
3. **Cole `google-services.json`** (para o ambiente real; para emulador, não precisa mas é útil).
4. **Habilite emuladores no app** se `kUseEmulators == true`.
5. **Implemente Login** (email/senha + reset).
6. **Scanner**: câmera → upload → IA (mock ou Gemini) → JSON → validar → salvar.
7. **Home**: listar/paginar.
8. **Insights**: agregue → peça texto à IA → renderize **gráfico**.
9. **Chat** (extra): enviar pergunta + resumo de gastos.
10. **Regras Firestore/Storage**: aplique e teste com emuladores.
11. **README** + prints + exemplos de prompts + trechos assistidos pelo Copilot.

