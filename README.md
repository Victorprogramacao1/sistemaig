# Social Sim 1.9.4 · iOS 17+

Simulação local com dados fictícios. A câmera fornece uma prévia no aparelho. O aplicativo não publica em redes sociais.

## Editor
Use o menu no canto superior direito para abrir qualquer seção, inclusive se tiver ocultado botões. Toque em uma contagem para editar as métricas. Toque e segure uma capa para editá-la. No editor de publicações, use o controle superior de edição para reordenar ou deslize uma linha para excluir. Os totais são independentes do tamanho da grade.

O editor salva automaticamente. Restaurar o perfil inicial substitui todas as edições após confirmação. A atualização importa os campos e imagens da versão 1.1 no primeiro uso, desde que o contêiner do app seja mantido.

Em Botões e opções, defina a quantidade de mensagens não lidas. Zero oculta o contador na barra inferior. A atualização mantém as capas personalizadas e aplica os novos valores aos campos que coincidirem com os valores anteriores do pacote local.

## Compilação
O GitHub Actions testa a migração e a persistência, gera o projeto com XcodeGen e compila o IPA sem assinatura. Extraia o arquivo de SocialSim-iOS e assine com Sideloadly antes de instalar. O pacote público usa o perfil de demonstração.

## Stories
Com a sequência de referência no pacote privado, toque no avatar para abrir a lista de pessoas do segundo Story. Toque na miniatura central para reproduzir e no X do painel para voltar ao perfil. A opção Editar → Story → Meus Stories recupera a sequência anterior. Fotos, vídeos, contagens e edições ficam separados.

Em Meus Stories, toque no avatar para ver a sequência de Stories. Segure para pausar ou toque nas laterais para mudar. Deslize para cima ou toque em Atividade para ver os gráficos e a lista de pessoas. Use a engrenagem para editar, inclusive para importar vídeos. Toque no X do painel para voltar ao Story. O menu Story no perfil permite reordenar e arquivar. O aumento de uma pessoa após dez segundos é opcional e ocorre uma vez por ativação. Mensagens, menções e anúncios são simulados. Compartilhar abre a folha de compartilhamento do iOS.

As miniaturas usam a mesma fonte em toda a sequência. A partir de 100 mil pessoas, o número fica abreviado nas capas. A aba de público mostra o total completo. Quando só há pessoas e nenhuma métrica de atividade, toque em Insights para preencher os dados. Em Editar Story, use Diga algo… para incluir comentários do perfil, um por linha, e defina o tempo exibido. Ver tudo abre a lista completa.

Em Interações, ajuste Recompartilhamentos para mostrar a linha na aba de pessoas. O valor zero oculta essa linha. A aba de pessoas usa ponto nos milhares e os Insights usam vírgula.

## Sequência de visualizações
Com pelo menos três Stories ativos, o editor mostra os campos Primeiro Story e Último Story. Alterar as visualizações em uma dessas pontas atualiza os valores intermediários por interpolação linear, com arredondamento para o inteiro mais próximo. A ordem é a do carrossel. Stories arquivados ficam de fora. O recálculo desliga o acréscimo temporizado de uma pessoa para manter os números definidos.

A opção de igualar pessoas e visualizadores é desligada por padrão. Ative e recalcule se quiser as mesmas contagens nas miniaturas e no relatório. Depois de organizar as capas, use Recalcular sequência para distribuir na nova ordem. Desative Calcular intermediários para editar os extremos de forma independente.

## Live
A contagem de três segundos pode ser cancelada. A Live abre na câmera traseira por padrão. O menu do perfil permite mudar a câmera inicial, o nome e o selo. Toque no nome ou nos três pontos para editar durante a sessão. Toque no selo para ver o público local. Mantenha um comentário pressionado para fixá-lo ou removê-lo.

A coluna da direita oferece foto da galeria, microfone visual, câmera, troca de lente, reações, filtros, link e cartão de produto. Toque novamente no ícone da foto para voltar à câmera. A barra inferior oferece comentários, tela dividida com avatar, convites locais, perguntas e compartilhamento de texto pelo sistema. O aviso inicial e os convites são simulados. O app não capta áudio, não grava a câmera e não envia uma transmissão.

### Visualização padrão
A Live inicia com a câmera em tela cheia, o contador ao lado do selo e a barra de comentários com vídeo, perguntas, compartilhamento e coração. As entradas mostram perfis da lista local. Toque nos três pontos e ative Controles do apresentador para acessar as ferramentas laterais. O modo escolhido fica salvo.

O chat sobe automaticamente, com até 50 linhas no histórico da sessão. Arraste para ler mensagens antigas e toque na seta para retomar. Segure um comentário para fixá-lo acima do campo. No menu de três pontos, edite a mensagem inicial fixada e o intervalo entre comentários de 1 a 10 segundos. Apague o texto fixado para abrir sem ele. Os avatares da simulação usam as fotos locais do primeiro Story ativo. Os convites ficam no menu de três pontos.

### Público da Live
No editor da Live ou no menu de três pontos, defina o público inicial, o pico e o tempo em segundos. Com Oscilação natural ativada por padrão, a contagem cresce com pequenas quedas. Os avisos de entrada acompanham os aumentos. Se o público inicial passar do pico, a sessão começa no limite. O tempo mínimo é de um segundo.

Ao atingir o pico, a contagem fica estável. Se preferir que as entradas e saídas continuem perto do limite, ative Continuar oscilando após o pico. O painel guarda o maior público observado durante a sessão. Desative Oscilação natural para usar o crescimento linear.
