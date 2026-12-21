# INCA — Empire of the Sun | District Terrain V3

Patch para Unity 6 / URP baseado no arquivo 00_Scripts.zip fornecido.
Não substitui a pasta completa. Os GUIDs dos quatro scripts substituídos foram preservados.

## 1. Instalação
1. Saia do Play Mode. Salve a cena e faça commit/backup do projeto.
2. Extraia o ZIP fora do projeto. Mescle **o conteúdo da pasta 00_Scripts** extraída com a pasta 00_Scripts que já existe no projeto. Não crie 00_Scripts/00_Scripts. Substitua somente os quatro scripts existentes e seus .meta idênticos. Mantenha todas as demais pastas e scripts.
3. A pasta Resources e seu shader são novos e devem ser mantidos. A pasta Editor deve continuar Editor.
4. Aguarde a compilação. Confira a Console antes de continuar. Não há necessidade de refazer os distritos, biomas, câmeras, materiais do rio ou TerrainData.
5. Abra INCA > Terrain > Sculptor (janela INCA Sculptor V3).

## 2. Backups e configuração obrigatória
Os oito assets já criados em Assets/01_Cusco/Terrain_States/Natural e Prepared continuam sendo as fontes.
**Não clique em Initialize Terrain States se os assets existentes já estiverem lá, nem em Reset ALL Prepared Heights.**
A janela deve mostrar Cusco tiles = 4. Se não aparecerem os botões de visualização, confirme nomes Cusco_X... e caminhos existentes.
Clique em Configure Playtest Terrain States. Deve aparecer o objeto INCA Terrain States, com um componente Inca_TerrainStateController e quatro registros Tiles, cada um com Terrain, Natural e Prepared preenchidos. Se já existir um controller, o botão o atualiza.
Salve a cena (Ctrl+S). O Editor pode ser alternado entre Natural (all) e Prepared (all), sem copiar um estado sobre o outro.

## 3. Borda
Selecione o objeto que já tem Inca_DistrictPlaytest na cena. Novos valores:
- Ground Width Meters = 0.75 (largura física; se a borda ficar fina na visão aérea, aumente para 1.5–3).
- Ground Sample Distance = 0.5 (a amostragem também é limitada pela resolução do terreno).
- Ground Offset Meters = 0.05 (5 cm acima do chão). Se houver interferência de LOD, primeiro teste 0.08 ou 0.10, mantendo a borda discreta.
- Allow Restore Natural In Playtest = ligado para este teste.
A antiga referência Highlight Material é preservada escondida, mas não é usada. O shader novo é carregado automaticamente de Resources.
A borda é uma faixa de mesh com teste de profundidade, não uma linha voltada para a câmera. Os vértices são amostrados no relevo. A malha se atualiza com mudanças no heightmap e troca de TerrainData. Na visão extremamente distante, LOD do Terrain pode produzir pequenas falhas de visibilidade; ajuste a largura e Pixel Error do Terrain apenas se necessário.

## 4. Esculpir de forma isolada (Editor, não Play Mode)
- Escolha Show Prepared Terrain.
- Selecione um distrito na Hierarchy e clique em Use Selected District (ou arraste o distrito para Target District).
- Draw Polygon: clique na superfície dentro do distrito; escolha Finish Drawing ao terminar. Ou Use District Boundary para esculpir todo o distrito.
- Sample Terrain Elevation: clique no terreno para definir a altura Y absoluta em metros do Unity.
- Flatten nivela cortando e preenchendo; Cut só corta; Fill só eleva.
- Edge Transition = 2 m inicialmente. O efeito é restrito à interseção do polígono e do distrito, com proteção da borda e suavização interna.
- Apply Sculpt. O log informa quantas amostras foram modificadas. Save Prepared Terrain salva os assets. Salve a cena.
- Show Natural Terrain volta ao relevo original inteiro.
- Reset Selected District Heights restaura o relevo Prepared dentro desse distrito; pontos compartilhados com outro distrito são preservados. Não use Reset ALL a menos que realmente deseje perder todas as escavações de Prepared.

## 5. Teste recomendado
1. Deixe dois distritos vizinhos com Prepared desmarcado nos seus componentes Inca_District.
2. No Editor esculpa uma região pequena claramente visível dentro de cada distrito. Não é necessário descartar as escavações antigas.
3. Show Natural Terrain, salve e entre no Play Mode.
4. Selecione A. A borda deve acompanhar o terreno, inclusive em encostas; a cor e o retrato de bioma continuam.
5. Prepare district: somente A recebe as alturas Prepared da sua área. B continua Natural. O componente DistrictPreparation alterna as raízes Natural Environment / Prepared Environment, se estiverem preenchidas.
6. Selecione B e clique Prepare district. A e B ficam preparados.
7. Selecione A e clique Restore natural (test). A retorna ao terreno Natural e B permanece preparado.
8. Saia do Play Mode. O estado em memória não é um save de partida. Os oito assets preservam a edição do desenvolvedor. Entre novamente no Play Mode para repetir o teste.
O Editor pode estar exibindo Prepared (all) antes de Play: o controller monta o estado inicial a partir dos flags Prepared de cada distrito, não da visualização global.

## Escopo e limites
- V3 usa o Prepared global existente como fonte de alturas e recorta por distrito quando o jogador prepara. Antigas escavações V2 fora dos polígonos não entram no Play Mode. As amostras do heightmap são discretas (aproximadamente 0,73 m se um tile mede 3000 m e possui 4097 amostras); pequenas transições na célula limítrofe são normais.
- A cópia de cada TerrainData em Play é criada apenas quando uma alteração de altura é necessária; os assets fonte não são escritos. Distritos grandes podem causar uma pausa no primeiro Prepare, pois Unity recalcula o terreno.
- Este patch não implementa salvamento de partida, terraplenagem livre pelo jogador, remoção procedural dos detalhes/árvores incorporados ao TerrainData, construção de terraços ou a economia.
- Estado da natureza ligado a GameObjects depende de vincular Natural Environment e Prepared Environment em cada distrito. Não remove vegetação ainda não cadastrada.
- Validação estática e testes geométricos de referência realizados fora do Unity. A compilação e o comportamento visual devem ser confirmados no Unity 6 do projeto.
