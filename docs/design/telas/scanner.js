// Digitalizador: desenha as folhas de exemplo e dá vida à revisão, aos filtros e aos cantos.
// Só para os protótipos; o app não usa este arquivo. Todo o conteúdo das folhas é fictício.
(() => {
  const url = new URLSearchParams(location.search);
  const raiz = document.documentElement;
  const reduzir = () => 'reduzido' in raiz.dataset;
  const sozinho = window.top === window; // dentro do índice, nada anda sozinho
  let conta = 0;

  // Cores da folha em cada filtro. Original: papel amarelado, sombra e tinta desbotada
  const ORIGINAL = { papel: '#E4DED0', tinta: '#3A3D46', fraca: '#8F8B82', carimbo: '#4A66B0', sombra: 'rgba(70, 55, 30, 0.38)' };
  const cinza = (hex) => {
    const [r, g, b] = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
    const y = Math.round(0.299 * r + 0.587 * g + 0.114 * b).toString(16).padStart(2, '0');
    return '#' + y + y + y;
  };
  const PALETAS = {
    original: ORIGINAL,
    vivas: { papel: '#FFFFFF', tinta: '#15171C', fraca: '#7E838A', carimbo: '#2346A6', sombra: null },
    clarear: { papel: '#FDFBF4', tinta: '#2A2B30', fraca: '#8D9096', carimbo: '#3A5699', sombra: null },
    cinza: { papel: cinza(ORIGINAL.papel), tinta: cinza(ORIGINAL.tinta), fraca: cinza(ORIGINAL.fraca), carimbo: cinza(ORIGINAL.carimbo), sombra: 'rgba(40, 40, 40, 0.38)' },
    pb: { papel: '#FFFFFF', tinta: '#000000', fraca: '#000000', carimbo: '#000000', sombra: null },
  };
  const NOMES = { original: 'Original', vivas: 'Cores vivas', clarear: 'Clarear', cinza: 'Tons de cinza', pb: 'Preto e branco' };

  const t = (x, y, txt, tam, cor, extra = '') => `<text x="${x}" y="${y}" font-size="${tam}" fill="${cor}" ${extra}>${txt}</text>`;
  const barra = (x, y, w, cor) => `<rect x="${x}" y="${y}" width="${w}" height="6" rx="3" fill="${cor}"/>`;
  const CONDENSADA = `font-family="'Barlow Condensed', 'Arial Narrow', sans-serif" font-weight="700"`;
  const CORPO = `font-family="Barlow, Arial, sans-serif"`;

  // As três folhas de exemplo, em 300 x 400
  const FOLHAS = {
    recibo: (p) => [
      t(150, 48, 'PADARIA SOL NASCENTE', 24, p.tinta, `${CONDENSADA} text-anchor="middle"`),
      t(150, 68, 'Recibo de exemplo', 14, p.tinta, `${CORPO} text-anchor="middle"`),
      t(150, 86, 'Pedido 0042 · 30/12/2026', 12, p.fraca, `${CORPO} text-anchor="middle"`),
      `<path d="M28 100H272" stroke="${p.fraca}" stroke-width="1.5" stroke-dasharray="4 4"/>`,
      ...[['Pão francês, 10', 'R$ 8,00'], ['Pão de queijo, 6', 'R$ 12,00'], ['Bolo de fubá', 'R$ 18,00'], ['Café coado', 'R$ 6,00']].flatMap(([a, b], i) => [
        t(30, 126 + i * 24, a, 14, p.tinta, CORPO), t(270, 126 + i * 24, b, 14, p.tinta, `${CORPO} text-anchor="end"`),
      ]),
      `<path d="M28 214H272" stroke="${p.tinta}" stroke-width="1.5"/>`,
      t(30, 240, 'Total', 17, p.tinta, `${CORPO} font-weight="600"`), t(270, 240, 'R$ 44,00', 17, p.tinta, `${CORPO} font-weight="600" text-anchor="end"`),
      `<g transform="rotate(-11 206 300)"><rect x="160" y="276" width="94" height="46" rx="7" fill="none" stroke="${p.carimbo}" stroke-width="3.5"/>${t(207, 309, 'PAGO', 28, p.carimbo, `${CONDENSADA} text-anchor="middle"`)}</g>`,
      `<path d="M34 330c10-22 18-24 20-8s8 14 16-6 10-4 14 6 12-2 20-10" fill="none" stroke="${p.tinta}" stroke-width="2.2" stroke-linecap="round"/>`,
      `<path d="M30 344H140" stroke="${p.fraca}" stroke-width="1"/>`,
      t(150, 378, 'Documento fictício', 12, p.fraca, `${CORPO} text-anchor="middle"`),
    ].join(''),
    cardapio: (p) => [
      t(30, 50, 'Cardápio da semana', 26, p.tinta, CONDENSADA),
      t(30, 72, 'Cantina Bom Prato · exemplo', 13, p.fraca, CORPO),
      ...[['Segunda', 'Arroz, feijão e frango'], ['Terça', 'Macarrão ao sugo'], ['Quarta', 'Escondidinho de abóbora'], ['Quinta', 'Peixe com purê'], ['Sexta', 'Feijoada leve']].flatMap(([a, b], i) => [
        t(30, 108 + i * 50, a, 15, p.tinta, `${CORPO} font-weight="600"`), t(30, 127 + i * 50, b, 14, p.tinta, CORPO),
        `<path d="M30 ${138 + i * 50}H270" stroke="${p.fraca}" stroke-width="0.8"/>`,
      ]),
      t(30, 372, 'Sobremesa: fruta da estação', 13, p.fraca, CORPO),
    ].join(''),
    comunicado: (p) => [
      t(30, 50, 'Comunicado de exemplo', 24, p.tinta, CONDENSADA),
      t(30, 70, 'Associação Fictícia de Moradores', 12, p.fraca, CORPO),
      ...[240, 232, 240, 180, 0, 240, 236, 240, 210, 240, 120, 0, 240, 228, 160].map((w, i) => (w ? barra(30, 92 + i * 15, w, p.fraca) : '')),
      `<path d="M30 340c12-16 22 6 34-6s14 6 24 0" fill="none" stroke="${p.tinta}" stroke-width="2" stroke-linecap="round"/>`,
      t(30, 368, 'A diretoria', 13, p.tinta, CORPO),
    ].join(''),
  };

  // Folha já recortada, de frente, com o filtro escolhido
  function folha(doc, filtro) {
    const p = PALETAS[filtro] || ORIGINAL, id = 'sombra' + ++conta;
    const sombra = p.sombra
      ? `<defs><linearGradient id="${id}" x1="0" y1="0" x2="1" y2="1"><stop offset="0.45" stop-color="${p.sombra}" stop-opacity="0"/><stop offset="1" stop-color="${p.sombra}"/></linearGradient></defs><rect width="300" height="400" fill="url(#${id})"/>`
      : '';
    return `<rect width="300" height="400" fill="${p.papel}"/>${FOLHAS[doc](p)}${sombra}<rect x="0.5" y="0.5" width="299" height="399" fill="none" stroke="#7C838B" vector-effect="non-scaling-stroke"/>`;
  }

  // A foto como veio: a folha torta sobre a mesa. Cantos reais da folha
  const REAIS = [[50, 60], [256, 72], [242, 350], [36, 338]];
  function foto(doc, filtro = 'original', id = '') {
    const [[x0, y0], [x1, y1], , [x3, y3]] = REAIS;
    const m = [(x1 - x0) / 300, (y1 - y0) / 300, (x3 - x0) / 400, (y3 - y0) / 400, x0, y0].map((n) => +n.toFixed(4)).join(' ');
    const mesa = PALETAS[filtro] === PALETAS.pb ? '#000000' : filtro === 'cinza' ? cinza('#5A4636') : '#5A4636';
    const veio = filtro === 'cinza' ? cinza('#4A392B') : '#4A392B';
    const grao = [40, 105, 170, 240, 310, 372].map((y) => `<path d="M0 ${y}c80-10 160 14 300-4" fill="none" stroke="${veio}" stroke-width="5"/>`).join('');
    const quad = REAIS.map((c) => c.join(' ')).join(' L');
    return `<g ${id ? `id="${id}"` : ''}><rect width="300" height="400" fill="${mesa}"/>${grao}<path d="M${REAIS.map(([x, y]) => `${x + 7} ${y + 9}`).join(' L')}Z" fill="rgba(0,0,0,0.35)"/><g transform="matrix(${m})">${folha(doc, filtro).replace(/<rect x="0.5"[^>]*\/>$/, '')}</g><path d="M${quad}Z" fill="none" stroke="rgba(0,0,0,0.15)"/></g>`;
  }

  function desenhar(alvo = document) {
    alvo.querySelectorAll('svg[data-doc]').forEach((s) => {
      s.setAttribute('viewBox', '0 0 300 400');
      s.innerHTML = s.dataset.modo === 'foto' ? foto(s.dataset.doc, s.dataset.filtro, s.dataset.id) : folha(s.dataset.doc, s.dataset.filtro);
    });
  }

  document.addEventListener('DOMContentLoaded', () => {
    const um = (s) => document.querySelector(s);
    const todos = (s) => [...document.querySelectorAll(s)];
    const anunciar = (texto) => { const a = um('#anuncio'); if (a) a.textContent = texto; };
    const ir = (href) => {
      const p = new URLSearchParams(location.search);
      ['de', 'veio', 'demo', 'rolar', 'aba'].forEach((k) => p.delete(k));
      location.href = href + (p.size ? '?' + p : '');
    };
    desenhar();
    const largura = parseFloat(getComputedStyle(raiz).getPropertyValue('--largura')) || 390;
    const escala = parseFloat(getComputedStyle(raiz).getPropertyValue('--f')) || 1;
    // Três filtros por linha só se "Original" couber; senão, dois
    if ((largura - 56) / 3 - 12 < 56 * escala) raiz.dataset.filtros = 2;

    // Em JPEG, o andamento termina na tela das imagens
    const andamento = um('.andamento[data-pronto]');
    if (andamento && url.get('formato') === 'jpeg') {
      andamento.dataset.pronto = 'scanner-pronto-jpeg.html';
    }

    // Sessão: com páginas na revisão, voltar, cancelar ou falhar na câmera volta à revisão,
    // e as fotos novas entram no fim. No protótipo, ?sessao=1 marca que há páginas
    const comPaginas = 'sessao' in document.body.dataset;
    if (comPaginas && url.get('sessao') !== '1') { url.set('sessao', '1'); history.replaceState(null, '', '?' + url); }
    if ('semSessao' in document.body.dataset && url.has('sessao')) { url.delete('sessao'); history.replaceState(null, '', url.size ? '?' + url : location.pathname); }
    const voltaCamera = document.body.dataset.voltaCamera;
    if (voltaCamera && url.get('volta') !== voltaCamera) { url.set('volta', voltaCamera); history.replaceState(null, '', '?' + url); }
    if ((comPaginas || 'semSessao' in document.body.dataset) && url.has('volta')) { url.delete('volta'); history.replaceState(null, '', url.size ? '?' + url : location.pathname); }
    const volta = !voltaCamera && url.get('volta');
    if (volta) {
      todos('a.voltar[href="scanner-menu.html"]').forEach((a) => a.setAttribute('href', volta));
      todos('[data-simular="scanner-menu.html"]').forEach((b) => { b.dataset.simular = volta; });
      todos('[data-sem-sessao]').forEach((e) => { e.hidden = true; });
      todos('[data-com-vazio]').forEach((e) => { e.hidden = false; });
    }
    const sessao = url.get('sessao') === '1';
    if (sessao) {
      todos('a.voltar[href="scanner-menu.html"]').forEach((a) => a.setAttribute('href', 'scanner-revisar.html'));
      todos('[data-simular="scanner-menu.html"]').forEach((b) => { b.dataset.simular = 'scanner-revisar.html'; });
      todos('[data-simular="scanner-revisar.html"]').forEach((b) => { if (b.dataset.mais) { b.dataset.simular = b.dataset.mais; b.textContent = b.dataset.textoMais; } });
      todos('[data-com-sessao]').forEach((e) => { e.hidden = false; });
      todos('[data-sem-sessao]').forEach((e) => { e.hidden = true; });
    }
    // De onde vêm as fotos: galeria ou arquivos, numa folha por cima da tela
    document.addEventListener('click', (e) => {
      const gatilho = e.target.closest('[data-origem]');
      if (!gatilho) return;
      e.preventDefault(); e.stopPropagation();
      abrirOrigem(gatilho);
    }, true);
    function abrirOrigem(gatilho) {
      const destino = 'scanner-importando.html';
      const folha = document.createElement('div');
      folha.className = 'cobertura';
      folha.innerHTML = `<div class="painel" role="dialog" aria-modal="true" aria-labelledby="origem-titulo"><p class="nome" id="origem-titulo">De onde vêm as fotos?</p><p>Cada foto vira uma página. Pode ser JPEG, PNG ou HEIC.</p><a class="botao" href="${destino}">Da galeria</a><a class="botao contorno" href="${destino}">Dos arquivos</a><button class="texto-acao" type="button" data-fechar style="margin:6px auto 0;display:flex">Cancelar</button></div>`;
      um('.tela').append(folha);
      folha.querySelectorAll('a').forEach((a) => a.addEventListener('click', (ev) => { ev.preventDefault(); ir(a.getAttribute('href')); }));
      folha.querySelector('[data-fechar]').addEventListener('click', () => { folha.remove(); gatilho.focus(); });
      folha.querySelector('.botao').focus();
    }

    if ('mostrarOrigem' in document.body.dataset) abrirOrigem(um('[data-origem]'));

    // Telas de passagem: andam sozinhas só quando abertas fora do índice
    const avancar = (sessao && document.body.dataset.avancarSessao) || document.body.dataset.avancar;
    if (avancar && sozinho) setTimeout(() => ir(avancar), Number(document.body.dataset.espera) || 1600);

    // A câmera da Apple não é nossa: o protótipo só simula o que ela devolve
    todos('[data-simular]').forEach((b) => b.addEventListener('click', () => ir(b.dataset.simular)));

    revisao(um, todos, anunciar, ir);
    pagina(um, todos, anunciar);
    cantos(um, todos, anunciar);
    exportar(um, todos);
  });

  // Revisão: tocar abre a página; segurar 400 ms e arrastar muda a ordem
  function revisao(um, todos, anunciar, ir) {
    const grade = um('.paginas[data-revisar]');
    if (!grade) return;
    const pilha = [];
    const renumerar = () => {
      [...grade.children].forEach((li, i) => {
        const filtro = NOMES[li.dataset.filtro], giro = Number(li.dataset.giro || 0);
        li.querySelector('.legenda').textContent = `${i + 1} · ${filtro}`;
        li.querySelector('button').setAttribute('aria-label', `Página ${i + 1} de ${grade.children.length}, ${filtro}${giro ? `, girada ${giro} graus` : ''}${li.dataset.nota ? `. ${li.dataset.nota}` : ''}. Toque para editar`);
      });
      const n = grade.children.length;
      um('#status').textContent = `${n} ${n === 1 ? 'página' : 'páginas'}`;
      const d = um('#desfazer');
      if (d) d.disabled = !pilha.length && !d.dataset.ir; // data-ir: a tela já chega com uma exclusão
    };
    let item = null, timer = null, x0 = 0, y0 = 0, gy = 0, gx = 0, moveu = false;
    grade.addEventListener('pointerdown', (e) => {
      const li = e.target.closest('.pagina');
      if (!li) return;
      x0 = e.clientX; y0 = e.clientY;
      timer = setTimeout(() => {
        timer = null; item = li; moveu = false;
        pilha.push([...grade.children]);
        const r = li.getBoundingClientRect(); gx = x0 - r.left; gy = y0 - r.top;
        li.classList.add('arrastando');
      }, 400);
    });
    document.addEventListener('pointermove', (e) => {
      if (timer && Math.hypot(e.clientX - x0, e.clientY - y0) > 8) { clearTimeout(timer); timer = null; }
      if (!item) return;
      e.preventDefault(); moveu = true;
      const mover = () => {
        item.style.transform = '';
        const r = item.getBoundingClientRect();
        item.style.transform = `translate(${e.clientX - gx - r.left}px, ${e.clientY - gy - r.top}px)`;
      };
      mover();
      item.style.pointerEvents = 'none';
      const sob = document.elementFromPoint(e.clientX, e.clientY);
      item.style.pointerEvents = '';
      const alvo = sob && [...grade.children].find((c) => c !== item && c.contains(sob));
      if (!alvo) return;
      const filhos = [...grade.children];
      grade.insertBefore(item, filhos.indexOf(alvo) > filhos.indexOf(item) ? alvo.nextSibling : alvo);
      mover();
    }, { passive: false });
    const soltar = () => {
      clearTimeout(timer); timer = null;
      if (!item) return;
      item.style.transform = ''; item.classList.remove('arrastando');
      const solto = item; item = null;
      const igual = pilha.at(-1).every((li, i) => li === grade.children[i]);
      if (!moveu || igual) pilha.pop();
      else anunciar(`Página movida para a posição ${[...grade.children].indexOf(solto) + 1}`);
      grade.dataset.arrastou = ''; setTimeout(() => delete grade.dataset.arrastou, 0);
      renumerar();
    };
    document.addEventListener('pointerup', soltar);
    document.addEventListener('pointercancel', soltar);
    grade.addEventListener('click', (e) => {
      const b = e.target.closest('.pagina > button');
      if (b && !('arrastou' in grade.dataset) && !grade.classList.contains('estatica')) ir('scanner-pagina.html');
    });
    um('#desfazer')?.addEventListener('click', () => {
      const antes = pilha.pop();
      if (!antes) return;
      grade.replaceChildren(...antes);
      anunciar('Desfeito');
      renumerar();
    });
    um('#entendi')?.addEventListener('click', () => um('.recusados').remove());
    renumerar();
  }

  // Página: filtro com prévia, para esta página ou para todas, e girar
  function pagina(um, todos, anunciar) {
    const filtros = um('.filtros');
    if (!filtros) return;
    const grande = um('.previa-pagina svg');
    const total = Number(filtros.dataset.total);
    const escopo = () => (um('#todas')?.getAttribute('aria-pressed') === 'true' ? 'todas' : 'esta');
    const escolher = (b) => {
      filtros.querySelectorAll('button').forEach((x) => x.setAttribute('aria-pressed', x === b));
      grande.dataset.filtro = b.value;
      desenhar(grande.parentElement);
      const nome = NOMES[b.value];
      um('#legenda-previa').textContent = nome;
      anunciar(escopo() === 'todas' ? `${nome} em todas as ${total} páginas` : `${nome} nesta página`);
    };
    filtros.addEventListener('click', (e) => { const b = e.target.closest('button'); if (b) escolher(b); });
    todos('#escopo button').forEach((b) => b.addEventListener('click', () => setTimeout(() => {
      if (b.id === 'todas') anunciar(`${NOMES[grande.dataset.filtro]} em todas as ${total} páginas`);
    })));
    um('#girar')?.addEventListener('click', () => {
      const caixa = um('.previa-pagina');
      const g = (Number(caixa.dataset.giro || 0) + 90) % 360;
      caixa.dataset.giro = g;
      anunciar(g ? `Girada ${g} graus` : 'Na posição original');
    });
  }

  // Cantos: quatro alças, lupa ao arrastar, recorte automático e teclado (o VoiceOver no app)
  function cantos(um, todos, anunciar) {
    const area = um('.foto-cantos');
    if (!area) return;
    const ler = (s) => s.split(' ').map((p) => p.split(',').map(Number));
    const auto = ler(area.dataset.auto);
    let pontos = ler(area.dataset.cantos);
    const nomes = ['Canto de cima, à esquerda', 'Canto de cima, à direita', 'Canto de baixo, à direita', 'Canto de baixo, à esquerda'];
    const alcas = todos('.alca-canto');
    const lupa = um('.lupa'), vista = lupa.querySelector('svg');
    const usar = um('#usar'), voltar = um('#automatico'), erro = um('#erro-cantos');
    let ativa = null;
    // Rola só a área de conteúdo: scrollIntoView também moveria a tela inteira, com o cabeçalho
    const rolarAteErro = () => setTimeout(() => {
      const area = erro.closest('.rolagem');
      if (!area || erro.hidden) return;
      const a = area.getBoundingClientRect(), b = erro.getBoundingClientRect();
      const d = b.bottom > a.bottom ? b.bottom - a.bottom + 8 : b.top < a.top ? b.top - a.top - 8 : 0;
      if (d) area.scrollBy({ top: d, behavior: reduzir() ? 'auto' : 'smooth' });
    });
    const caminho = () => 'M' + pontos.map((p) => p.join(' ')).join(' L') + 'Z';
    // Convexo e sem cruzar: os quatro produtos vetoriais com o mesmo sinal
    const problema = () => {
      const s = pontos.map((p, i) => {
        const [a, b, c] = [p, pontos[(i + 1) % 4], pontos[(i + 2) % 4]];
        return Math.sign((b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0]));
      });
      if (!s.every((x) => x === s[0] && x !== 0)) return 'Os cantos não formam uma folha. Arraste até as linhas não se cruzarem.';
      const areaQuad = Math.abs(pontos.reduce((t, p, i) => t + p[0] * pontos[(i + 1) % 4][1] - pontos[(i + 1) % 4][0] * p[1], 0)) / 2;
      if (areaQuad < 300 * 400 * 0.08) return 'A área ficou pequena demais. Afaste os cantos.';
      return '';
    };
    const pos = (p) => `a ${Math.round((p[0] / 300) * 100)}% da esquerda e ${Math.round((p[1] / 400) * 100)}% do alto`;
    const atualizar = () => {
      const d = caminho();
      todos('[data-quad]').forEach((e) => e.setAttribute('d', e.dataset.quad === 'veu' ? 'M0 0H300V400H0Z' + d : d));
      alcas.forEach((a, i) => {
        a.style.left = (pontos[i][0] / 300) * 100 + '%';
        a.style.top = (pontos[i][1] / 400) * 100 + '%';
        a.setAttribute('aria-valuetext', pos(pontos[i]));
      });
      const msg = problema();
      const novo = Boolean(msg) && erro.hidden;
      area.classList.toggle('invalido', Boolean(msg));
      erro.hidden = !msg;
      // Erro fora da vista: a tela rola até ele, mas nunca com o dedo numa alça (ao soltar, em fim)
      if (novo && ativa === null) rolarAteErro();
      erro.querySelector('span').textContent = msg;
      usar.disabled = Boolean(msg);
      voltar.disabled = pontos.join() === auto.join();
    };
    const mostrarLupa = (i) => {
      const r = area.getBoundingClientRect(), s = r.width / 300, tam = 112, zoom = 3;
      const w = tam / (s * zoom), [x, y] = pontos[i];
      vista.setAttribute('viewBox', `${x - w / 2} ${y - w / 2} ${w} ${w}`);
      // A lupa fica no meio da borda oposta ao canto, longe do dedo e das outras alças
      lupa.classList.toggle('embaixo', y < 200);
      lupa.hidden = false;
    };
    alcas.forEach((a, i) => {
      a.setAttribute('aria-label', nomes[i]);
      a.addEventListener('pointerdown', (e) => {
        e.preventDefault(); ativa = i;
        try { a.setPointerCapture(e.pointerId); } catch { /* sem captura, segue pelo documento */ }
        a.classList.add('arrastando'); mostrarLupa(i);
      });
      a.addEventListener('pointermove', (e) => {
        if (ativa !== i) return;
        const r = area.getBoundingClientRect();
        pontos[i] = [Math.max(0, Math.min(300, ((e.clientX - r.left) / r.width) * 300)), Math.max(0, Math.min(400, ((e.clientY - r.top) / r.height) * 400))].map((n) => Math.round(n));
        atualizar(); mostrarLupa(i);
      });
      const fim = () => { if (ativa !== i) return; ativa = null; a.classList.remove('arrastando'); lupa.hidden = true; const m = problema(); if (m) { anunciar(m); rolarAteErro(); } };
      a.addEventListener('pointerup', fim);
      a.addEventListener('pointercancel', fim);
      // Setas: 1% da imagem a cada toque, como as ações do VoiceOver
      a.addEventListener('keydown', (e) => {
        const passo = { ArrowLeft: [-3, 0], ArrowRight: [3, 0], ArrowUp: [0, -4], ArrowDown: [0, 4] }[e.key];
        if (!passo) return;
        e.preventDefault();
        pontos[i] = [Math.max(0, Math.min(300, pontos[i][0] + passo[0])), Math.max(0, Math.min(400, pontos[i][1] + passo[1]))];
        atualizar();
        anunciar(problema() || `${nomes[i]}, ${pos(pontos[i])}`);
      });
    });
    voltar.addEventListener('click', () => { pontos = auto.map((p) => [...p]); atualizar(); anunciar('Voltou ao recorte automático'); });
    atualizar();
    if ('lupa' in area.dataset) {
      const i = Number(area.dataset.lupa);
      alcas[i].classList.add('arrastando');
      requestAnimationFrame(() => mostrarLupa(i));
    }
  }

  // Exportar: PDF ou JPEG muda a ação e o que vai sair
  function exportar(um, todos) {
    const grupo = um('#formato');
    if (!grupo) return;
    // O formato escolhido continua ao voltar do "Pronto" ou de um erro
    if (url.get('formato') === 'jpeg') {
      um('#pdf').setAttribute('aria-pressed', 'false');
      um('#jpeg').setAttribute('aria-pressed', 'true');
      todos('.falha [data-pdf]').forEach((e) => { e.textContent = e.dataset.jpeg; });
    }
    if ([...grupo.children].some((b) => b.scrollWidth > b.clientWidth + 1)) grupo.classList.add('empilhado');
    const botao = um('#criar'), n = Number(grupo.dataset.total);
    if (!botao) return; // andamento e erros não têm a ação de criar
    const desenharSaida = () => {
      const jpeg = um('#jpeg').getAttribute('aria-pressed') === 'true';
      botao.textContent = jpeg ? `Criar ${n} imagens JPEG` : 'Criar PDF';
      botao.dataset.formato = jpeg ? 'jpeg' : 'pdf';
    };
    todos('#formato button').forEach((b) => b.addEventListener('click', () => setTimeout(desenharSaida)));
    botao.addEventListener('click', () => {
      const p = new URLSearchParams(location.search);
      p.set('formato', botao.dataset.formato);
      p.set('demo', 'andamento');
      location.href = 'scanner-exportar-andamento.html?' + p;
    });
    desenharSaida();
  }
})();
