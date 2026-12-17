# Um dia de cada vez ❤️

Aplicativo nativo para iOS 26 ou superior, escrito em Swift 6 e SwiftUI. Os dados são armazenados localmente com SwiftData.

## Estrutura

- `App/`: inicialização e container SwiftData.
- `Views/`: início, cadastro, detalhes, histórico e ajustes.
- `Models/`: preferências e registros de medicamentos.
- `Services/`: cálculo e gestão de doses, tratamentos, frases e alarmes AlarmKit.
- `Intents/`: App Intents usados para abrir ações da dose a partir do alerta.
- `Persistence/`, `Intents/`, `Resources/`: disponíveis para as etapas seguintes.
- `Tests/`: testes de unidade do cálculo e das regras de confirmação.
- `project.yml`: especificação do projeto XcodeGen.
- `codemagic.yaml`: compilação inicial para o simulador iOS.

O Bundle ID escolhido para o aplicativo é `com.umdiadecavez.app`. O `.xcodeproj` é gerado durante a compilação no Mac em nuvem usando XcodeGen e `project.yml`.

## Compilação na nuvem

1. Envie a branch para o GitHub e conecte o repositório ao Codemagic.
2. Inicie o workflow `ios-simulator-build`.
3. O workflow instala XcodeGen, gera `UmDiaDeCadaVez.xcodeproj`, compila sem assinatura para o simulador e executa os testes automatizados.
4. Baixe o `.app` nos artefatos do build.

Não é possível compilar ou executar o iOS Simulator localmente no Windows. A compilação em Mac ainda não foi executada.

## Estado de implementação

- Implementados: tela inicial, saudação com nome local, frases diárias sem conexão, cadastro/edição/arquivamento local de tratamentos, cronogramas persistidos de doses, confirmação manual com horário real, progresso, conclusão baseada em todas as doses confirmadas e histórico preservado.
- Testes automatizados cobrem contagem de doses, limite final exclusivo, virada de data/mês/ano, horário de verão, confirmação, progresso, edição do cronograma, arquivamento e a regra de adiamento único.
- A integração AlarmKit agenda alarmes individuais para doses futuras, sincroniza ao abrir/retomar o app e cancela alarmes após confirmação, arquivamento ou edição.
- O alerta usa o botão de ação para abrir o app na dose selecionada. Dentro do app há ações explícitas para confirmar ou pedir um único lembrete adicional após 15 minutos. O botão do sistema que silencia o alarme nunca confirma uma dose.
- O lembrete adicional usa a frase: “Por favor, não esqueça de tomar seu medicamento. Cuide de você! ❤️”. O acesso a AlarmKit pode ser solicitado em Ajustes > Ativar alarmes; falhas de sincronização são informadas nessa tela.
- Limitação do AlarmKit: cada alerta expõe o botão de silenciar do sistema e apenas um botão de ação secundária. A confirmação/adiamento, portanto, ocorre após abrir o app; não há dois botões independentes para essas ações diretamente no alerta.
- A descrição `NSAlarmKitUsageDescription` está configurada. Alarmes dependem da autorização do usuário, do suporte do sistema e dos limites de recursos do iOS. O tratamento de estado real do alarme precisa ser validado em iPhone.
- Não há backend, analytics, publicidade ou transmissão de dados.
- O app é uma ferramenta de organização e não substitui orientações médicas.
- Distribuição em TestFlight ou App Store requer Apple Developer Program, configuração de App Store Connect e assinatura/perfil de provisionamento. Não há certificados nem credenciais no repositório.
