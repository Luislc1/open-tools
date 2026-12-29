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
      const tela = um('.tela'), placa = um('.placa-ferramenta');
      const a = placa.getBoundingClientRect(), t = tela.getBoundingClientRect();
      const medida = (nome) => parseFloat(getComputedStyle(raiz).getPropertyValue(nome));
      const caixa = document.createElement('div');
      caixa.className = 'virada';
      const folha = document.createElement('div');
      const frente = placa.cloneNode(true), verso = document.createElement('header');
      frente.classList.add('face');
      verso.className = 'topo-placa face verso';
      verso.innerHTML = '<span class="furo e"></span><span class="furo d"></span><span class="voltar"><svg class="i" viewBox="0 0 24 24"><path d="M14.5 5l-7 7 7 7"/></svg></span><h1>Criar: ' + atalho.textContent.trim() + '</h1>';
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
      b.innerHTML = 'Preparando o PNG<span class="passos" aria-hidden="true"><i></i><i></i><i></i><i></i><i></i></span>';
      await espera(900);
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
