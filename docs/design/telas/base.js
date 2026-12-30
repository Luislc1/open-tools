// Lê os parâmetros da URL e dá vida aos protótipos. O app não usa este arquivo.
(() => {
  const raiz = document.documentElement;
  const url = new URLSearchParams(location.search);
  const sistema = matchMedia('(prefers-color-scheme: dark)');
  const escolhido = url.get('tema');
  const aplicarTema = () => { raiz.dataset.tema = escolhido || (sistema.matches ? 'preto' : 'branco'); };
  aplicarTema();
  sistema.addEventListener('change', aplicarTema);

  const escala = Math.min((Number(url.get('fonte')) || 100) / 100, 2); // o app para em 200%
  raiz.style.setProperty('--f', escala);
  raiz.dataset.fonte = escala >= 1.5 ? 'grande' : 'normal';
  const maisContraste = matchMedia('(prefers-contrast: more), (prefers-reduced-transparency: reduce)').matches;
  if (url.get('contraste') === 'mais' || maisContraste) raiz.dataset.contraste = 'mais';
  const reduzir = url.get('movimento') === 'reduzido' || matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (reduzir) raiz.dataset.reduzido = '';

  const [largura = 390, altura = 844] = (url.get('tamanho') || '390x844').split('x').map(Number);
  raiz.style.setProperty('--largura', largura + 'px');
  raiz.style.setProperty('--altura', altura + 'px');
  if (altura < 700) { // iPhone com botão
    raiz.style.setProperty('--topo', '20px');
    raiz.style.setProperty('--base', '0px');
    raiz.dataset.baixa = '';
  } else if (largura === 375) raiz.style.setProperty('--topo', '44px');

  // 92 é a largura de "Calculadoras" e 60, a de "Contato" com folga, em 100%
  if ((largura - 56) / 2 - 36 < 92 * escala) raiz.dataset.colunas = 1;
  if ((largura - 108) / 4 < 60 * escala) raiz.dataset.atalhos = 2;

  const curva = 'cubic-bezier(0.2, 0, 0, 1)';
  const espera = (ms) => new Promise((r) => setTimeout(r, ms));

  document.addEventListener('DOMContentLoaded', () => {
    const um = (s) => document.querySelector(s);
    const todos = (s) => [...document.querySelectorAll(s)];
    const ir = (href, extra) => {
      const p = new URLSearchParams(location.search);
      ['de', 'veio', 'demo', 'rolar', 'aba'].forEach((k) => p.delete(k));
      Object.entries(extra || {}).forEach(([k, v]) => p.set(k, v));
      location.href = href + (p.size ? '?' + p : '');
    };

    todos('a[href$=".html"]').forEach((a) => a.addEventListener('click', (e) => {
      e.preventDefault();
      const href = a.getAttribute('href');
      if (a.closest('.atalhos')) virar(a, href);
      else if (a.dataset.aba) ir(href, { aba: a.dataset.aba });
      else ir(href, a.closest('.barra') ? { de: raiz.style.getPropertyValue('--atual') } : {});
    }));
    // Cada placa diz a largura do seu maior atalho: "Organizar" pede 72
    todos('[data-atalho-minimo]').forEach((p) => {
      const minimo = Number(p.dataset.atalhoMinimo) * escala;
      if ((largura - 108) / 4 < minimo) p.dataset.atalhos = (largura - 92) / 2 < minimo ? 1 : 2;
    });
    // Nas placas de contorno o nome é maior: "Calculadoras" pede 105
    if (um('.prontas') && (largura - 52) / 2 - 38 < 105 * escala) raiz.dataset.colunas = 1;
    if (url.get('rolar') === 'fim') { const r = um('.rolagem'); r.scrollTop = r.scrollHeight; }

    todos('[data-grupo]').forEach((g) => g.addEventListener('click', (e) => {
      const b = e.target.closest('button');
      if (b) g.querySelectorAll('button').forEach((x) => x.setAttribute('aria-pressed', x === b));
    }));
    todos('.chave').forEach((c) => c.addEventListener('click', () => c.setAttribute('aria-checked', c.getAttribute('aria-checked') !== 'true')));
    um('#mostrar')?.addEventListener('click', (e) => {
      const s = um('#senha'), ver = s.type === 'password';
      s.type = ver ? 'text' : 'password';
      e.target.textContent = ver ? 'Ocultar' : 'Mostrar';
    });
    todos('.temas button').forEach((b) => {
      b.setAttribute('aria-pressed', b.value === (escolhido || ''));
      b.addEventListener('click', () => { b.value ? url.set('tema', b.value) : url.delete('tema'); location.search = url; });
    });
    if (um('#hex')) aparencia(um, todos);

    // 1. A placa vira e fica presa no alto da tela
    async function virar(atalho, href) {
      if (reduzir) {
        await um('.tela').animate({ opacity: [1, 0] }, { duration: 60, fill: 'forwards' }).finished;
        return ir(href, { veio: 'placa' });
      }
      const tela = um('.tela'), placa = atalho.closest('.placa-ferramenta');
      const a = placa.getBoundingClientRect(), t = tela.getBoundingClientRect();
      const medida = (nome) => parseFloat(getComputedStyle(raiz).getPropertyValue(nome));
      const caixa = document.createElement('div');
      caixa.className = 'virada';
      const folha = document.createElement('div');
      const frente = placa.cloneNode(true), verso = document.createElement('header');
      frente.classList.add('face');
      verso.className = 'topo-placa face verso' + ['pdf', 'scanner'].filter((c) => placa.classList.contains(c)).map((c) => ' ' + c).join('');
      verso.innerHTML = '<span class="furo e"></span><span class="furo d"></span><span class="voltar"><svg class="i" viewBox="0 0 24 24"><path d="M14.5 5l-7 7 7 7"/></svg></span><h1>' + (atalho.dataset.titulo || 'Criar: ' + atalho.textContent.trim()) + '</h1>';
      folha.append(frente, verso);
      caixa.append(folha);
      tela.append(caixa);
      placa.style.visibility = 'hidden';
      const opcoes = { duration: 360, easing: 'cubic-bezier(0.4, 0, 0.1, 1)', fill: 'forwards' };
      const alturaFinal = medida('--topo') + medida('--cab');
      um('.rolagem').animate({ opacity: [1, 0] }, { duration: 140, fill: 'forwards' });
      um('.barra').animate({ opacity: [1, 0], transform: ['none', 'translateY(24px)'] }, { duration: 140, fill: 'forwards' });
      um('.hora').style.background = 'none';
      um('.hora').animate({ color: ['var(--tinta)', '#FFFFFF'] }, { duration: 120, delay: 180, fill: 'both' });
      folha.animate({ transform: ['rotateX(0deg)', 'rotateX(180deg)'] }, opcoes);
      await caixa.animate([
        { left: a.left - t.left + 'px', top: a.top - t.top + 'px', width: a.width + 'px', height: a.height + 'px' },
        { left: 0, top: 0, width: t.width + 'px', height: alturaFinal + 'px' },
      ], opcoes).finished;
      ir(href, { veio: 'placa' });
    }
    if (url.get('veio') === 'placa') {
      const partes = reduzir ? ['.tela'] : ['main', '.acao'];
      partes.forEach((s) => um(s).animate({ opacity: [0, 1] }, { duration: reduzir ? 60 : 160, easing: 'ease-out' }));
    }

    // 2. O código se forma dos três cantos para o centro, em 8 passos
    async function formar() {
      const svg = um('.previa > svg'), caminho = svg.querySelector('.modulos');
      const n = svg.viewBox.baseVal.width, passos = 8;
      const grupos = Array.from({ length: passos }, () => '');
      for (const [, x, y, w] of caminho.getAttribute('d').matchAll(/M(\d+) (\d+)h(\d+)/g)) {
        for (let i = 0; i < +w; i++) {
          const px = +x + i, py = +y;
          const d = Math.min(...[[5.5, 5.5], [n - 5.5, 5.5], [5.5, n - 5.5]].map(([cx, cy]) => Math.max(Math.abs(px + 0.5 - cx), Math.abs(py + 0.5 - cy))));
          grupos[Math.min(passos - 1, Math.floor(d / (n * 0.56) * passos))] += `M${px} ${py}h1v1h-1z`;
        }
      }
      caminho.style.visibility = 'hidden';
      const partes = grupos.map((d) => { const p = caminho.cloneNode(); p.setAttribute('d', d); p.style.visibility = ''; svg.append(p); return p; });
      await Promise.all(partes.map((p, i) => p.animate({ opacity: [0, 1] }, { duration: 30, delay: i * 30, easing: 'step-start', fill: 'both' }).finished));
      caminho.style.visibility = '';
      partes.forEach((p) => p.remove());
    }

    // 3. A marca da barra desliza até a aba nova; a tela troca na hora
    const barra = um('.barra');
    if (barra) {
      const atual = barra.querySelector('[aria-current]').dataset.i;
      raiz.style.setProperty('--atual', atual);
      const de = url.get('de');
      if (de !== null && de !== atual && !reduzir) {
        const marca = barra.querySelector('.marca-atual');
        const item = barra.querySelector('[aria-current]');
        const opcoes = { duration: 220, easing: curva, fill: 'backwards', delay: url.has('demo') ? 700 : 0 };
        marca.animate({ transform: [`translateX(${de * 100}%)`, `translateX(${atual * 100}%)`] }, opcoes);
        item.animate({ color: ['var(--tinta)', 'var(--fundo)'] }, opcoes);
        barra.querySelector(`[data-i="${de}"]`).animate({ color: ['var(--fundo)', 'var(--tinta)'] }, opcoes);
      }
    }

    // 4. Exportação concluída: o visto se desenha no botão
    async function concluir() {
      const b = um('#exportar'), texto = b.innerHTML;
      b.disabled = true;
      b.innerHTML = (b.dataset.preparando || 'Preparando o PNG') + '<span class="passos" aria-hidden="true"><i></i><i></i><i></i><i></i><i></i></span>';
      await espera('preparando' in b.dataset ? 300 : 900);
      const folha = document.createElement('div');
      folha.className = 'cobertura';
      folha.innerHTML = '<div class="painel"><p class="nome">Folha do iOS</p><p>Aqui abre a folha de compartilhamento do sistema.</p></div>';
      um('.tela').append(folha);
      await espera(900);
      folha.remove();
      b.disabled = false;
      b.innerHTML = '<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5" pathLength="1" stroke-dasharray="1"/></svg>Pronto';
      if (!reduzir) b.querySelector('path').animate({ strokeDashoffset: [1, 0] }, { duration: 200, easing: 'ease-out' });
      await espera(1500);
      b.innerHTML = texto;
    }
    um('#exportar')?.addEventListener('click', concluir);

    pdf(um, todos, ir);

    const demo = url.get('demo');
    if (demo === 'virar') setTimeout(() => virar(um('.atalhos a'), 'criar-wifi.html'), 700);
    if (demo === 'exportar') setTimeout(concluir, 700);
    if (demo === 'formar') {
      const svg = um('.previa > svg'), vazio = document.createElement('div');
      vazio.className = 'sem-codigo';
      vazio.textContent = 'O código aparece aqui';
      svg.style.visibility = 'hidden';
      svg.after(vazio);
      setTimeout(() => { vazio.remove(); svg.style.visibility = ''; if (!reduzir) formar(); }, 900);
    }
  });

  // PDF: favoritos, listas que se arrastam, intervalos, miniaturas e andamento
  function pdf(um, todos, ir) {
    const anunciar = (texto) => { const a = um('#anuncio'); if (a) a.textContent = texto; };
    todos('button[data-ir]').forEach((b) => b.addEventListener('click', () => ir(b.dataset.ir)));

    // Favoritos no topo, na ordem em que foram marcados; o resto na ordem de sempre
    const placas = um('.placas');
    if (placas) {
      let conta = 0;
      [...placas.children].forEach((p, i) => { p.dataset.ordem = i; if (p.querySelector('.favoritar[aria-pressed="true"]')) p.dataset.fav = ++conta; });
      todos('.favoritar').forEach((b) => b.addEventListener('click', () => {
        const p = b.closest('.placa-ferramenta'), nome = p.getAttribute('aria-label');
        const sim = b.getAttribute('aria-pressed') !== 'true';
        b.setAttribute('aria-pressed', sim);
        if (sim) p.dataset.fav = ++conta; else delete p.dataset.fav;
        const antes = new Map([...placas.children].map((x) => [x, x.getBoundingClientRect().top]));
        const chave = (x) => (x.dataset.fav ? [0, +x.dataset.fav] : [1, +x.dataset.ordem]);
        const ordem = [...placas.children].sort((x, y) => chave(x)[0] - chave(y)[0] || chave(x)[1] - chave(y)[1]);
        ordem.forEach((x) => placas.append(x));
        if (!reduzir) ordem.forEach((x) => {
          const d = antes.get(x) - x.getBoundingClientRect().top;
          if (d) x.animate({ transform: [`translateY(${d}px)`, 'none'] }, { duration: 220, easing: curva });
        });
        anunciar(sim ? `${nome} nos favoritos, no topo do menu` : `${nome} fora dos favoritos`);
      }));
    }

    // Arrastar: pela alça na lista; segurando, nas miniaturas
    function ordenavel(lista, alca, segurar, aoComecar, aoSoltar) {
      let item = null, gx = 0, gy = 0, tx = 0, ty = 0, x0 = 0, y0 = 0, timer = null, moveu = false;
      const comecar = (it, x, y) => {
        item = it; moveu = false; tx = ty = 0;
        const r = it.getBoundingClientRect(); gx = x - r.left; gy = y - r.top;
        it.classList.add('arrastando');
        aoComecar?.();
      };
      const mover = (x, y) => {
        const r = item.getBoundingClientRect();
        tx = alca ? 0 : x - gx - (r.left - tx); ty = y - gy - (r.top - ty);
        item.style.transform = `translate(${tx}px, ${ty}px)`;
      };
      lista.addEventListener('pointerdown', (e) => {
        const it = [...lista.children].find((c) => c.contains(e.target));
        if (!it) return;
        x0 = e.clientX; y0 = e.clientY;
        if (alca) { if (e.target.closest(alca)) { e.preventDefault(); comecar(it, x0, y0); } return; }
        timer = setTimeout(() => { timer = null; comecar(it, x0, y0); }, segurar);
      });
      document.addEventListener('pointermove', (e) => {
        if (timer && Math.hypot(e.clientX - x0, e.clientY - y0) > 8) { clearTimeout(timer); timer = null; }
        if (!item) return;
        e.preventDefault(); moveu = true;
        mover(e.clientX, e.clientY);
        item.style.pointerEvents = 'none';
        const sob = document.elementFromPoint(e.clientX, e.clientY);
        item.style.pointerEvents = '';
        const alvo = sob && [...lista.children].find((c) => c !== item && c.contains(sob));
        if (!alvo) return;
        const filhos = [...lista.children];
        lista.insertBefore(item, filhos.indexOf(alvo) > filhos.indexOf(item) ? alvo.nextSibling : alvo);
        mover(e.clientX, e.clientY);
      }, { passive: false });
      const soltar = () => {
        clearTimeout(timer); timer = null;
        if (!item) return;
        item.style.transform = ''; item.classList.remove('arrastando');
        const solto = item; item = null;
        if (moveu) { lista.dataset.arrastou = ''; setTimeout(() => delete lista.dataset.arrastou, 0); aoSoltar?.(solto); }
      };
      document.addEventListener('pointerup', soltar);
      document.addEventListener('pointercancel', soltar);
    }

    // Lista de arquivos: tirar um atualiza a contagem e a ação
    const lista = um('.arquivos[data-ordenar]');
    // Cada aviso diz de qual arquivo vem; marcadores só se perdem fora do primeiro da lista
    const avisosDaLista = () => {
      const perdas = um('.perdas');
      if (!perdas || !lista) return;
      const linhas = [...lista.querySelectorAll('.arquivo')];
      const nomes = linhas.map((l) => l.dataset.nome);
      perdas.querySelectorAll('li[data-de]').forEach((li) => { li.hidden = !nomes.includes(li.dataset.de); });
      perdas.querySelectorAll('li[data-marcadores]').forEach((li) => { li.hidden = !linhas.slice(1).some((l) => 'marcadores' in l.dataset); });
      perdas.hidden = !perdas.querySelector('li:not([hidden])');
    };
    if (lista) ordenavel(lista, '.alca', 0, null, avisosDaLista);
    const gerar = um('#gerar[data-modelo]');
    const contar = () => {
      const n = todos('.arquivos .arquivo').length;
      const q = um('#quantos');
      if (q) q.textContent = `${n} ${n === 1 ? q.dataset.um : q.dataset.varios}`;
      if (!gerar) return;
      const min = Number(gerar.dataset.minimo) || 1;
      gerar.disabled = n < min;
      const modelo = n === 1 && gerar.dataset.modeloUm ? gerar.dataset.modeloUm : gerar.dataset.modelo;
      gerar.textContent = n < min ? gerar.dataset.falta : modelo.replace('{n}', n);
      um('#falta')?.toggleAttribute('hidden', n >= min);
    };
    todos('.arquivo .tirar').forEach((b) => b.addEventListener('click', () => {
      const linha = b.closest('.arquivo'), nome = linha.querySelector('b').textContent;
      linha.remove();
      anunciar(`${nome} saiu da lista`);
      if (!um('.arquivos .arquivo') && lista?.dataset.vazio) return ir(lista.dataset.vazio);
      contar();
      avisosDaLista();
    }));
    um('#entendi')?.addEventListener('click', () => um('.recusados').remove());

    // Dividir: lê "1-3, 5" e mostra o que vai sair, ou o motivo do erro
    const campo = um('#intervalos');
    if (campo) {
      const total = Number(campo.dataset.total);
      const bloco = um('#bloco-intervalos'), erro = um('#erro-intervalo'), saida = um('#resultado'), botao = um('#gerar');
      let mostrarErro = 'erro' in campo.dataset;
      // Travessão curto e sinal de menos valem como hífen; vírgulas sobrando não contam
      const ler = (texto) => {
        const pedacos = texto.split(',').map((x) => x.trim()).filter(Boolean);
        if (!pedacos.length) return { erro: 'Escreva as páginas de cada arquivo. Exemplo: 1-3, 5.' };
        if (/[^\d\s,\-\u2013\u2212]/.test(texto)) return { erro: 'Use só números, hífen e vírgula. Exemplo: 1-3, 5.' };
        const partes = [];
        for (const p of pedacos) {
          const m = p.match(/^(\d+)\s*[-\u2013\u2212]\s*(\d+)$|^(\d+)$/);
          if (!m) return { erro: `“${p}” não é um intervalo. Use o formato 1-3.` };
          const a = Number(m[1] ?? m[3]), b = Number(m[2] ?? m[3]);
          if (a === 0 || b === 0) return { erro: 'As páginas começam em 1.' };
          if (a > b) return { erro: `Escreva do menor para o maior: ${b}-${a}, não ${a}-${b}.` };
          if (b > total) return { erro: `A página ${b} não existe. O arquivo tem ${total} páginas.` };
          partes.push([a, b]);
        }
        if (partes.length > total) return { erro: `São ${partes.length} intervalos, e o arquivo tem ${total} páginas. Faça no máximo ${total} arquivos.` };
        return { partes };
      };
      const desenhar = () => {
        const porPagina = um('#por-pagina').getAttribute('aria-pressed') === 'true';
        bloco.hidden = porPagina;
        const r = porPagina ? { partes: Array.from({ length: total }, (_, i) => [i + 1, i + 1]) } : ler(campo.value);
        const ruim = Boolean(r.erro);
        campo.setAttribute('aria-invalid', ruim && mostrarErro);
        campo.closest('.caixa').classList.toggle('com-erro', ruim && mostrarErro);
        erro.hidden = !(ruim && mostrarErro);
        if (ruim) erro.querySelector('span').textContent = r.erro;
        saida.hidden = ruim;
        botao.disabled = ruim;
        // Links e marcadores só se perdem quando algum arquivo deixa páginas de fora
        const tira = !ruim && r.partes.some(([a, b]) => a !== 1 || b !== total);
        todos('.perdas [data-se-tirar]').forEach((li) => { li.hidden = !tira; });
        if (ruim) { botao.textContent = 'Dividir'; return; }
        const n = r.partes.length;
        botao.textContent = n === 1 ? 'Criar 1 arquivo' : `Dividir em ${n} arquivos`;
        saida.querySelector('b').textContent = porPagina ? `Vai gerar ${n} arquivos, um por página` : `Vai gerar ${n} ${n === 1 ? 'arquivo' : 'arquivos'}`;
        const itens = r.partes.slice(0, 4).map(([a, b]) => `<li>${a === b ? `Página ${a}` : `Páginas ${a} a ${b}`}</li>`);
        if (n > 4) itens.push(`<li class="sem-numero">E mais ${n - 4}</li>`);
        saida.querySelector('ol').innerHTML = itens.join('');
      };
      campo.addEventListener('input', () => { if (!ler(campo.value).erro) mostrarErro = false; desenhar(); });
      campo.addEventListener('blur', () => { mostrarErro = true; desenhar(); });
      todos('#modo button').forEach((b) => b.addEventListener('click', () => setTimeout(desenhar)));
      desenhar();
    }

    // Organizar: escolher, girar, excluir, extrair e desfazer
    const grade = um('.paginas[data-organizar]');
    if (grade) {
      const todas = new Map([...grade.children].map((li) => [li.dataset.id, li]));
      const pilha = [];
      const foto = () => ({ ordem: [...grade.children].map((li) => li.dataset.id), giros: [...todas].map(([id, li]) => [id, li.dataset.giro || '0']) });
      const guardar = () => pilha.push(foto());
      const escolhidas = () => [...grade.querySelectorAll('button[aria-pressed="true"]')].map((b) => b.closest('.pagina'));
      const estado = () => {
        const n = escolhidas().length, total = grade.children.length, tudo = n > 0 && n === total;
        um('#status').textContent = n ? `${n} ${n === 1 ? 'escolhida' : 'escolhidas'}` : `${total} páginas`;
        um('#limpar').hidden = !n;
        um('#desfazer').disabled = !pilha.length;
        um('#sem-escolha').hidden = n > 0;
        um('#com-escolha').hidden = n === 0;
        um('#excluir').disabled = tudo;
        um('#aviso-todas').hidden = !tudo;
        // Links e marcadores se perdem com página excluída, ou ao extrair parte das páginas
        const perdas = um('.perdas[data-ao-excluir]');
        if (perdas) perdas.hidden = grade.children.length === todas.size && !(n > 0 && n < total);
        todas.forEach((li, id) => {
          const g = Number(li.dataset.giro || 0), b = li.querySelector('button');
          li.querySelector('span').textContent = g ? `${id}, girada` : id;
          b.setAttribute('aria-label', `Página ${id}${g ? `, girada ${g} graus` : ''}`);
        });
      };
      ordenavel(grade, null, 400, guardar, () => { if (pilha.length && pilha.at(-1).ordem.join() === foto().ordem.join()) pilha.pop(); estado(); });
      grade.addEventListener('click', (e) => {
        const b = e.target.closest('.pagina > button');
        if (!b || 'arrastou' in grade.dataset) return;
        b.setAttribute('aria-pressed', b.getAttribute('aria-pressed') !== 'true');
        delete um('.perdas[data-ao-excluir]')?.dataset.visto;
        estado();
      });
      um('#girar').addEventListener('click', () => {
        guardar();
        escolhidas().forEach((li) => { li.dataset.giro = (Number(li.dataset.giro || 0) + 90) % 360; });
        estado();
      });
      um('#excluir').addEventListener('click', () => {
        const e = escolhidas();
        if (e.length === grade.children.length) return;
        guardar();
        e.forEach((li) => { li.querySelector('button').setAttribute('aria-pressed', 'false'); li.remove(); });
        anunciar(`${e.length} ${e.length === 1 ? 'página excluída' : 'páginas excluídas'}. Dá para desfazer.`);
        estado();
      });
      um('#limpar').addEventListener('click', () => { escolhidas().forEach((li) => li.querySelector('button').setAttribute('aria-pressed', 'false')); estado(); });
      um('#desfazer').addEventListener('click', () => {
        const f = pilha.pop();
        if (!f) return;
        grade.replaceChildren(...f.ordem.map((id) => todas.get(id)));
        f.giros.forEach(([id, g]) => { todas.get(id).dataset.giro = g; });
        anunciar('Desfeito');
        estado();
      });
      // Se a faixa de perdas está fora da vista, o primeiro toque a mostra; o segundo extrai
      um('#extrair').addEventListener('click', () => {
        const perdas = um('.perdas[data-ao-excluir]');
        if (perdas && !perdas.hidden && !('visto' in perdas.dataset)) {
          const r = perdas.getBoundingClientRect(), area = um('.rolagem').getBoundingClientRect();
          if (r.top < area.top || r.bottom > area.bottom) {
            perdas.dataset.visto = '';
            perdas.scrollIntoView({ block: 'nearest', behavior: reduzir ? 'auto' : 'smooth' });
            anunciar('Antes de extrair: links e marcadores que levam a páginas de fora são retirados. Toque em Extrair de novo para continuar.');
            return;
          }
        }
        ir('pdf-extrair-pronto.html');
      });
      // As telas de exemplo já chegam com mudanças: o desfazer volta ao arquivo como veio
      if ('historico' in grade.dataset) pilha.push({ ordem: [...todas.keys()], giros: [...todas.keys()].map((id) => [id, '0']) });
      grade.querySelectorAll('[data-fora]').forEach((li) => li.remove());
      estado();
    }

    // Nome do arquivo: vazio ou com / e : não serve
    const nome = um('#nome-arquivo');
    if (nome) nome.addEventListener('input', () => {
      const v = nome.value.trim();
      todos('.saidas [data-fim]').forEach((b) => { b.textContent = (v || '…') + b.dataset.fim; });
      // Barra e dois-pontos não são erro: o app os troca por _ ao salvar
      const msg = v ? '' : 'Escreva um nome para o arquivo.';
      nome.closest('.caixa').classList.toggle('com-erro', Boolean(msg));
      nome.setAttribute('aria-invalid', Boolean(msg));
      um('#erro-nome').hidden = !msg;
      um('#erro-nome span').textContent = msg;
      um('#exportar').disabled = Boolean(msg);
    });

    // Andamento, só com ?demo=andamento: conta as páginas, grava e abre o pronto
    const andamento = um('.andamento[data-total]');
    if (andamento && url.get('demo') === 'andamento') {
      const total = Number(andamento.dataset.total), [texto, parte] = andamento.querySelectorAll('p span');
      let feito = Number(andamento.dataset.feito);
      const passo = setInterval(() => {
        feito = Math.min(total, feito + 6);
        texto.textContent = `${andamento.dataset.verbo}: ${feito} de ${total}`;
        andamento.style.setProperty('--feito', (feito / total) * 100 + '%');
        parte.textContent = Math.floor((feito / total) * 100) + '%';
        if (feito < total) return;
        clearInterval(passo);
        texto.textContent = 'Gravando o arquivo';
        parte.textContent = '';
        andamento.classList.add('trao');
        setTimeout(() => ir(andamento.dataset.pronto), 1200);
      }, 60);
    }
  }

  function aparencia(um, todos) {
    const d = document.body.dataset;
    const cores = { codigo: d.codigo, fundo: d.fundo };
    let aba = url.get('aba') || d.aba || 'codigo';
    // Valor inválido em digitação: { campo: 'hex' ou o canal 0, 1, 2; texto; calado: sem erro enquanto vazio e em foco }
    let rascunho = d.rascunho ? { campo: d.campo || 'hex', texto: d.rascunho } : null;
    const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
    const lum = (h) => {
      const v = rgb(h).map((x) => { x /= 255; return x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4; });
      return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2];
    };
    const mensagem = () => {
      if (rascunho && !rascunho.calado) {
        const regra = rascunho.campo === 'hex' ? 'Use # e 6 caracteres, de 0 a 9 e de A a F.' : 'Use um número de 0 a 255.';
        return ['erro', `${regra} A cor continua ${cores[aba]}.`];
      }
      const a = lum(cores.codigo), b = lum(cores.fundo);
      const razao = (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
      const n = (Math.floor(razao * 10) / 10).toFixed(1).replace('.', ',');
      if (a >= b) return ['erro', 'O código precisa ser mais escuro que o fundo'];
      return razao >= 4.5 ? ['bom', `Contraste de ${n} para 1, bom para leitura`] : ['erro', `Contraste de ${n} para 1, pode não ser lido`];
    };
    const desenhar = () => {
      todos('[data-cor="codigo"]').forEach((e) => e.setAttribute('fill', cores.codigo));
      todos('[data-cor="fundo"]').forEach((e) => e.setAttribute('fill', cores.fundo));
      todos('.partes button').forEach((b) => b.setAttribute('aria-pressed', b.value === aba));
      um('#painel-cor').hidden = aba === 'logo';
      um('#painel-logo').hidden = aba !== 'logo';
      const semMensagem = aba === 'logo' && 'semAviso' in d;
      const [tipo, texto] = mensagem();
      um('#bom').hidden = semMensagem || tipo !== 'bom';
      um('#ruim').hidden = semMensagem || tipo !== 'erro';
      um(tipo === 'bom' ? '#bom span' : '#ruim span').textContent = texto;
      if (aba === 'logo') return;
      const errado = (campo, sim) => { campo.setAttribute('aria-invalid', sim); campo.closest('.caixa').classList.toggle('com-erro', sim); };
      const hex = um('#hex');
      const noHex = rascunho?.campo === 'hex';
      hex.value = noHex ? rascunho.texto : cores[aba];
      errado(hex, noHex);
      um('.valor .amostra').style.setProperty('--cor', cores[aba]);
      const canais = rgb(cores[aba]);
      canais.forEach((v, i) => {
        const aqui = rascunho?.campo === String(i);
        const trilho = um(`[type=range][data-canal="${i}"]`);
        const ponta = (x) => `rgb(${canais.map((c, j) => (j === i ? x : c)).join()})`;
        trilho.value = v;
        trilho.style.setProperty('--de', ponta(0));
        trilho.style.setProperty('--ate', ponta(255));
        const campo = um(`[type=text][data-canal="${i}"]`);
        campo.value = aqui ? rascunho.texto : v;
        errado(campo, Boolean(aqui && !rascunho.calado));
      });
    };
    todos('.partes button').forEach((b) => b.addEventListener('click', () => { aba = b.value; rascunho = null; desenhar(); }));
    um('#hex').addEventListener('input', (e) => {
      let v = e.target.value.trim().toUpperCase();
      if (v && v[0] !== '#') v = '#' + v;
      if (/^#[0-9A-F]{6}$/.test(v)) { cores[aba] = v; rascunho = null; } else rascunho = { campo: 'hex', texto: v };
      desenhar();
    });
    todos('[data-canal]').forEach((c) => c.addEventListener('input', () => {
      const texto = c.value.trim(), canal = c.dataset.canal;
      if (/^\d+$/.test(texto) && Number(texto) <= 255) {
        const v = rgb(cores[aba]);
        v[canal] = Number(texto);
        cores[aba] = '#' + v.map((x) => x.toString(16).padStart(2, '0')).join('').toUpperCase();
        rascunho = null;
      } else rascunho = { campo: canal, texto, calado: texto === '' };
      desenhar();
    }));
    // Vazio só vira erro quando a pessoa sai do canal
    todos('[type=text][data-canal]').forEach((c) => c.addEventListener('blur', () => {
      if (rascunho?.calado) { rascunho.calado = false; desenhar(); }
    }));
    // Sem logo, sobra só a ação de escolher
    const comLogo = (tem) => {
      todos('.logo').forEach((l) => { l.style.display = tem ? '' : 'none'; });
      um('#nome-logo').textContent = tem ? 'Seu logo' : 'Sem logo';
      if (um('#trocar')) um('#trocar').textContent = tem ? 'Trocar imagem' : 'Escolher imagem';
      um('#remover').hidden = !tem;
    };
    um('#remover')?.addEventListener('click', () => comLogo(false));
    um('#trocar')?.addEventListener('click', () => comLogo(true));
    if ('semLogo' in d) comLogo(false);
    desenhar();
  }
})();
