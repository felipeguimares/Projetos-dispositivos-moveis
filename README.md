# UNIT Tarefas — Dispositivos Móveis

App Flutter da disciplina **Dispositivos Móveis** — UNIT (Universidade Tiradentes), Aracaju/SE.

Autenticação Firebase (e-mail/senha + Google) restrita ao domínio institucional e CRUD de tarefas no Cloud Firestore.

## Stack

| Pacote | Versão |
|---|---|
| firebase_core | ^2.32.0 |
| firebase_auth | ^4.20.0 |
| cloud_firestore | ^4.17.5 |
| google_sign_in | ^6.2.1 |
| flutter_svg | ^2.0.10 |

## Setup Firebase

1. Crie o projeto no [Firebase Console](https://console.firebase.google.com) e habilite **Authentication → Email/Password** e **Google**, além do **Cloud Firestore**.
2. Instale a CLI e configure:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

3. Android: o `flutterfire configure` baixa o `google-services.json` para `android/app/`. Registre também o **SHA-1** do app no console (obrigatório para Google Sign-In):

```bash
cd android && ./gradlew signingReport
```

4. iOS: o `GoogleService-Info.plist` vai para `ios/Runner/`. Copie o `REVERSED_CLIENT_ID` do plist para o `CFBundleURLSchemes` em `ios/Runner/Info.plist`.
   > Este repositório não versiona a pasta `ios/` completa. Gere com `flutter create --platforms=ios .` antes do passo acima.
5. Em `lib/main.dart`, após o `flutterfire configure` gerar `lib/firebase_options.dart`, troque para `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`.

## Arquitetura

```
lib/
├── core/
│   ├── constants/        # AppColors, AppTextStyles, AppRoutes (design system)
│   ├── models/           # TarefaModel (fromMap/toMap/fromDocument)
│   └── utils/            # DomainValidator
└── features/
    ├── auth/
    │   ├── data/         # AuthRepository (email/senha, Google, reset)
    │   └── presentation/ # LoginScreen, ForgotPasswordScreen
    ├── home/presentation/
    └── tarefas/
        ├── data/         # TarefaRepository (CRUD Firestore)
        └── presentation/ # TarefaListScreen, TarefaFormScreen
```

**Invariantes do projeto:** nenhuma tela define `TextStyle` ou `Color` inline (tudo via `AppTextStyles`/`AppColors`) e nenhuma rota é string mágica (tudo via `AppRoutes`).

## Regra de domínio (inviolável)

Após **qualquer** autenticação (e-mail/senha ou Google), o `AuthRepository` valida o e-mail:

```dart
if (!DomainValidator.isAllowedDomain(user.email)) {
  await signOut(); // Firebase + Google
  // SnackBar de erro + permanece na LoginScreen
}
```

Apenas contas `@souunit.com.br` acessam o app. No fluxo de cadastro a validação ocorre **antes** de criar a conta; no reset de senha, antes do envio do e-mail.

## Campos obrigatórios no Firestore

Todo documento da coleção `tarefas` contém (violação = reprovação na disciplina):

| Campo | Valor |
|---|---|
| `criado_por` | `FirebaseAuth.instance.currentUser!.email` (dinâmico) |
| `usuario_logado` | `FirebaseAuth.instance.currentUser!.email` (dinâmico, atualizado em cada update) |
| `created_at` | `FieldValue.serverTimestamp()` |
| `updated_at` | `FieldValue.serverTimestamp()` |

A listagem (`watchAll`) filtra por `criado_por == currentUser.email` com `orderBy('created_at')` — o Firestore pedirá a criação de um **índice composto** no primeiro uso (link no log de erro).

## Rodando

```bash
flutter pub get
flutter run
flutter test
```
