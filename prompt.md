# PROMPT DE DESENVOLVIMENTO: APLICATIVO "CUIDARBEM" (ACOMPANHAMENTO DE SAÚDE PARA IDOSOS E CUIDADORES)

Você atuará como um Engenheiro de Software Full-Stack Senior especialista em Flutter e Firebase Serverless. Sua tarefa é desenvolver o código completo, modular, testável e estruturado do aplicativo móvel CuidarBem, voltado para o acompanhamento da rotina de saúde de idosos por seus cuidadores e familiares.

---

## 1. ARQUITETURA GERAL E STACK TECNOLÓGICA
- Front-end Mobile: Flutter (Android/iOS) com gerenciamento de estado via Provider ou flutter_bloc.
- Back-end Serverless (BaaS): Firebase (Firebase Authentication, Cloud Firestore, Firebase Cloud Messaging - FCM).
- Serviços Backend em Nuvem: Google Cloud Functions (Node.js/TypeScript) + Google Cloud Tasks para agendamento e execução de tarefas resilientes em segundo plano.
- Notificações Locais & Alarmes no SO: flutter_local_notifications e timezone.
- Acessibilidade e Sintetizador de Voz (TTS): flutter_tts e audioplayers.
- Conectividade e Scanner: qr_flutter e mobile_scanner para pareamento por QR Code.

---

## 2. ESTRUTURA DE PASTAS E ARQUIVOS DO PROJETO

Crie a aplicação seguindo rigorosamente a estrutura modular abaixo:

meu_projeto_cuidarbem/
├── android/
│   └── app/google-services.json
├── ios/
│   └── Runner/GoogleService-Info.plist
├── functions/                              # Cloud Functions & Cloud Tasks (Node.js)
│   ├── package.json
│   └── index.js                            # Gatilhos do Cloud Tasks, FCM e Firestore Triggers
├── lib/
│   ├── main.dart                           # Inicialização do Firebase, TTS, Local Notifications e Roteamento
│   ├── models/
│   │   ├── usuario_model.dart              # Idoso e Cuidador (com codigo_convite e tokens_fcm)
│   │   ├── medicamento_model.dart          # Nome, dosagem, estoque_atual, estoque_minimo, instrucoes
│   │   ├── registro_ingestao.dart          # Status: pendente | tomado | adiado | ignorado | atrasado
│   │   ├── vinculo_model.dart              # id_idoso, id_cuidador, status ('ativo' | 'pendente')
│   │   └── consulta_model.dart             # Descrição, data_hora, local, aviso_jejum
│   ├── services/
│   │   ├── auth_service.dart               # FirebaseAuth (Login, Cadastro e Seleção de Perfil)
│   │   ├── firestore_service.dart          # CRUD Firestore, Queries Indexadas e Sincronização Realtime
│   │   ├── notification_service.dart     # flutter_local_notifications (Alarmes em 2º plano / Tela cheia)
│   │   ├── fcm_service.dart              # Gestão de Tokens FCM e Notificações Push para Cuidadores
│   │   ├── tts_service.dart              # Sintetizador de Voz em Português (Text-to-Speech)
│   │   └── cloud_task_service.dart       # Chamada da Cloud Function para agendamento de checagem de atraso
│   └── views/
│       ├── idoso/
│       │   ├── home_idoso_screen.dart      # Interface simplificada com botões grandes fixos (alta acessibilidade)
│       │   ├── alarme_modal.dart         # Tela de alarme em destaque ("JÁ TOMEI" / "LEMBRAR EM 15 MINUTOS")
│       │   ├── qrcode_idoso_screen.dart   # Exibição do QR Code e Código de 6 dígitos para pareamento
│       │   └── sos_screen.dart           # Botão de emergência SOS de 1 toque (Chamada rápida / Alerta sonoro)
│       └── cuidador/
│           ├── dashboard_cuidador.dart   # Painel com adesão em tempo real, status dos idosos e alerta de estoque
│           ├── cadastro_remedio.dart     # CRUD de medicamentos com dosagem e estoque mínimo
│           ├── scanner_vinculo_screen.dart # Escaneamento de QR Code / Digitação de Código de Pareamento
│           └── agenda_consultas.dart     # Cadastro e exibição de consultas/exames com alertas de jejum
└── firestore.rules                         # Regras de Segurança do Cloud Firestore

---

## 3. MODELO DE DADOS NoSQL (CLOUD FIRESTORE)

Substitua a estrutura relacional tradicional por coleções NoSQL com IDs únicos (UUID/Firestore Auto-ID) otimizadas para leitura e escuta em tempo real:

- /usuarios/{idUsuario}
  - id_usuario: String (UUID/Auth UID)
  - nome: String
  - email: String
  - tipo_perfil: String ('Idoso' | 'Cuidador')
  - telefone: String
  - codigo_convite: String (Código único de 6 caracteres alfanuméricos para idosos)
  - tokens_fcm: Array<String> (Tokens de notificação push dos dispositivos)
  - contato_emergencia: Map { nome: String, telefone: String }

- /vinculos/{idVinculo}
  - id_vinculo: String
  - id_idoso: String (FK para /usuarios)
  - id_cuidador: String (FK para /usuarios)
  - status: String ('ativo' | 'pendente')
  - data_inicio: Timestamp

- /idosos/{idIdoso}/medicamentos/{idMedicamento}
  - id_medicamento: String
  - nome_remedio: String
  - dosagem: String (ex: "50mg", "1 comprimido")
  - estoque_atual: Number (Quantidade física disponível)
  - estoque_minimo: Number (Limite crítico para alerta de compra)
  - instrucoes_uso: String (ex: "Tomar com um copo d'água após a refeição")
  - horarios_programados: Array<String> (ex: ["08:00", "14:00", "20:00"])

- /idosos/{idIdoso}/registros_doses/{idRegistro}
  - id_registro: String
  - id_medicamento: String
  - nome_remedio: String
  - dosagem: String
  - horario_previsto: Timestamp
  - status: String ('pendente' | 'tomado' | 'adiado' | 'ignorado' | 'atrasado')
  - data_hora_confirmacao: Timestamp (Nullable)

- /idosos/{idIdoso}/consultas_exames/{idConsulta}
  - id_consulta: String
  - descricao: String (ex: "Consulta Cardiologista")
  - data_hora: Timestamp
  - local: String
  - especialidade: String
  - requer_jejum: Boolean
  - instrucoes_jejum: String (ex: "Jejum absoluto de 8 horas")

---

## 4. LÓGICA DE NEGÓCIO DETALHADA E AJUSTES CRÍTICOS

### A. Lógica do Alerta de Medicamento Atrasado (Resiliência Offline / Celular em Repouso)
1. Agendamento de Tarefa no Backend: Ao cadastrar/agendar uma dose de medicamento para um idoso (horario_previsto), a aplicação dispara uma Cloud Function que cria uma tarefa no Google Cloud Tasks programada para executar exatamente em `horario_previsto + margem_tolerancia` (ex: 30 minutos após o horário previsto).
2. Execução do Cloud Task: Quando a tarefa agendada executa na nuvem:
   - Ela lê a coleção `/idosos/{idIdoso}/registros_doses/{idRegistro}`.
   - Verifica se o status está igual a "tomado".
3. Disparo do Alerta Crítico:
   - Se o status NÃO for "tomado" (estiver "pendente" ou "adiado"):
     - A Cloud Function atualiza o status do registro no Firestore para "atrasado".
     - A função busca no banco todos os cuidadores vinculados àquele idoso na coleção `/vinculos` com `status: 'ativo'`.
     - A função envia via Firebase Cloud Messaging (FCM) um push payload de alta prioridade para os `tokens_fcm` de todos os cuidadores vinculados:  
       Título: "ALERTA CRÍTICO DE MEDICAMENTO"  
       Corpo: "Atenção: [Nome do Idoso] ainda não confirmou o medicamento [Nome do Remédio] previsto para as [Horário]."

### B. Pareamento Idoso-Cuidador e Controle Automático de Estoque
1. Pareamento Simplificado:
   - No app do Idoso, gera-se um Código de Convite de 6 caracteres (ex: CD78X2) e um QR Code correspondente.
   - Na tela do Cuidador, haverá a opção de digitar o código ou escanear o QR Code via câmera.
   - Ao vincular, cria-se o documento em `/vinculos` com `status: 'ativo'`.
2. Decremente Automático de Estoque e Notificação de Compra:
   - Sempre que o idoso clica em "JÁ TOMEI", a aplicação atualiza o registro de dose para "tomado" e executa uma transação atômica no documento do medicamento decrementeando `estoque_atual` em 1.
   - Se `estoque_atual <= estoque_minimo`, o sistema gera automaticamente um alerta no painel de controle do cuidador: "Estoque baixo: Comprar mais [Nome do Remédio] (Restam [N] unidades)".

### C. UX/UI Geriátrica e Acessibilidade (Regras de Ouro)
1. Zero Gestos Complexos: Proibido utilizar gestos do tipo swipe, pinch-to-zoom, drag-and-drop ou menus hambúrguer escondidos na visão do Idoso. A navegação deve ser baseada em botões visíveis e fixos.
2. Dimensão Mínima de Toque: Todos os botões interativos da interface do idoso devem possuir área de toque mínima de 56x56 dp e tipografia em alto contraste com tamanho de fonte ampliado (mínimo 20pt).
3. Tela de Alarme Sem Ambiguidade:
   - Botão principal: "JÁ TOMEI" (Verde proeminente, preenchido, ocupa largura total).
   - Botão secundário: "LEMBRAR EM 15 MINUTOS" (Amarelo/Laranja, contornado).
4. Leitura em Voz Alta Automatizada (TTS): Ao disparar um alarme de medicação, o app deve acionar o sintetizador de voz `flutter_tts` para falar o comando audível em português de forma clara:  
   "Dona [Nome], são [Horário]. Hora de tomar [Nome do Remédio] de [Dosagem] [Instruções de uso]".
5. Botão SOS / Emergência de 1 Toque: Na tela inicial do idoso, manter um botão vermelho flutuante/destacado de emergência. Ao tocar:
   - Dispara uma ligação telefônica direta para o número de emergência do cuidador principal cadastrado.
   - Emite um sinal sonoro de alerta local imediato.

---

## 5. REGRAS DE SEGURANÇA DO FIRESTORE (firestore.rules)

Escreva o arquivo `firestore.rules` garantindo:
- Idosos só podem ler e escrever em seus próprios dados (`request.auth.uid == idIdoso`).
- Cuidadores só possuem permissão de leitura/escrita nos dados do idoso se houver um documento ativo na coleção `/vinculos` associando `request.auth.uid` (cuidador) ao `idIdoso`.

---

## 6. MATRIZ DE CENÁRIOS DE TESTES (COBERTURA COMPLETA DE QA)

Implemente o código garantindo a aprovação nos seguintes cenários de teste (CT-01 a CT-13):

- CT-01 (Perfil): Direcionar o idoso para a UI simplificada e o cuidador para o Dashboard de Gestão após autenticação.
- CT-02 (Vínculo): Conectar cuidador e idoso usando o código de 6 dígitos ou QR Code.
- CT-03 (Multi-cuidador N:M): Quando um idoso possui múltiplos cuidadores, a confirmação de uso de um remédio atualiza o status em tempo real no dispositivo de todos os cuidadores.
- CT-04 (Alarme em 2º Plano): O alarme sonoro e visual deve disparar pontualmente no horário cadastrado com o dispositivo bloqueado ou em background (flutter_local_notifications).
- CT-05 (Confirmação Pontual): Clicar em "Já Tomei" silencia o alarme, marca status como "Tomado" no Firestore e decremente o estoque.
- CT-06 (Snooze): Clicar em "Lembrar em 15 minutos" adia o alarme por 15 min sem acionar o alerta de atraso no backend.
- CT-07 (Alerta de Atraso): Se transcorridos 30 min do horário sem confirmação, o Cloud Task detecta a ausência de confirmação e envia push FCM aos cuidadores.
- CT-08 (Funcionamento Offline): Se o idoso estiver sem internet, o alarme local dispara normalmente. A confirmação "Já Tomei" é gravada no cache local e sincronizada assim que a conexão retornar.
- CT-09 (Agenda de Consultas): Notificação prévia de consultas cadastradas com 24h e 2h de antecedência.
- CT-10 (Exame com Jejum): Destaque visual e notificação na noite anterior e na manhã do exame instruindo sobre o jejum.
- CT-11 (Fonte Grande do SO): Garantir que textos não fiquem cortados (overflow) caso o tamanho de fonte do SO esteja configurado no máximo.
- CT-12 (Acessibilidade / TalkBack / VoiceOver): Todos os componentes interativos devem conter rótulos semânticos explícitos (ex: `Semantics(label: "Botão Confirmar: Já tomei Losartana 50 miligramas")`).
- CT-13 (Botão SOS): Acionamento do botão de emergência efetua a chamada e dispara alerta.

---

## INSTRUÇÕES DE SAÍDA

Gere o código completo do projeto seguindo a estrutura de pastas fornecida. Forneça o arquivo `main.dart`, as telas da pasta `views/idoso` e `views/cuidador`, os serviços (`firestore_service.dart`, `notification_service.dart`, `tts_service.dart`), as Cloud Functions em `functions/index.js` e o arquivo de regras de segurança `firestore.rules`.
```