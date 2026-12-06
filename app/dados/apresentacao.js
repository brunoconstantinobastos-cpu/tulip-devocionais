/* Conteúdo da tela inicial do Tulip Devocionais.
   Para publicar uma alteração aqui, aumente também VERSAO em sw.js. */
window.APRESENTACAO = {

  /* Dedicatória do Pr. Eliezer: ainda não escrita.
     Cole o texto entre as crases abaixo. Cada linha em branco separa um parágrafo.
     Enquanto estiver vazio, a tela inicial mostra "Em breve" no lugar. */
  dedicatoria: `
`,

  /* Séries de devocionais mostradas na tela inicial.
     Hoje há uma só (Filipenses), com todas as devocionais de dados/devocionais.js.
     "descricao" está em branco: preencha com uma apresentação curta, se quiserem. */
  series: [
    {
      id: "filipenses",
      titulo: "Filipenses",
      livro: "Carta de Paulo aos Filipenses",
      descricao: ""
    }
  ],

  /* TULIP: resumo em palavras próprias do artigo "O que é TULIP? A sigla dos cinco pontos
     do calvinismo explicada", do Instituto Reformado de São Paulo. As referências bíblicas
     são as citadas no próprio artigo. */
  tulip: {
    intro: "TULIP é a sigla, em inglês, que resume os cinco pontos do calvinismo: cinco doutrinas sobre como Deus salva o pecador, confessadas pelas igrejas reformadas no Sínodo de Dort (1618–1619). Cada letra corresponde a uma doutrina.",
    pontos: [
      {
        letra: "T", ingles: "Total Depravity", nome: "Depravação total",
        texto: "O pecado atingiu todas as áreas do ser humano: mente, vontade, afetos e consciência. Isso não quer dizer que cada pessoa pratique todo o mal possível, mas que ninguém, por suas próprias forças, é capaz de buscar a Deus e agradá-lo para ser salvo. Por isso a salvação precisa ser inteiramente obra de Deus.",
        refs: []
      },
      {
        letra: "U", ingles: "Unconditional Election", nome: "Eleição incondicional",
        texto: "Antes da fundação do mundo, Deus escolheu em Cristo um povo para a salvação. A causa dessa escolha não está em méritos nem em uma fé prevista, mas somente na vontade soberana e graciosa de Deus.",
        refs: ["Efésios 1.4-5"]
      },
      {
        letra: "L", ingles: "Limited Atonement", nome: "Expiação limitada (ou definida)",
        texto: "A morte de Cristo tem valor infinito, suficiente para o mundo inteiro. Seu propósito, porém, foi salvar de fato aqueles que o Pai lhe deu, e não apenas tornar a salvação possível. O limite está na intenção, não no poder.",
        refs: ["João 10.11", "João 6.44"]
      },
      {
        letra: "I", ingles: "Irresistible Grace", nome: "Graça irresistível (ou vocação eficaz)",
        texto: "O evangelho é anunciado a todos, e esse chamado externo pode ser rejeitado. Quando o Espírito Santo chama eficazmente o eleito, ele renova o seu coração, e a pessoa vem a Cristo de livre vontade. Deus não força a vontade: ele a transforma.",
        refs: ["Lucas 19"]
      },
      {
        letra: "P", ingles: "Perseverance of the Saints", nome: "Perseverança dos santos",
        texto: "Quem foi verdadeiramente regenerado não cai definitivamente da graça: persevera na fé até o fim. Não por ser mais forte, mas porque Deus, que começou a boa obra, é fiel para completá-la. A perseverança se mostra nos frutos ao longo da vida, e não é licença para viver de qualquer modo.",
        refs: ["Filipenses 1.6", "1 João 2.19"]
      }
    ],
    nota: "A sigla não vem de Calvino: surgiu no início do século XX, em inglês, para ajudar estudantes a memorizar doutrinas muito mais antigas. Também não resume toda a teologia reformada, apenas a doutrina da salvação. Os cinco pontos formam um conjunto: cada um sustenta os demais.",
    fonte: {
      titulo: "O que é TULIP? (Instituto Reformado de São Paulo)",
      url: "https://institutoreformado.com.br/tulip/"
    }
  }
};
