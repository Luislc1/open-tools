// Lê os parâmetros da URL e dá vida mínima aos protótipos. O app não usa este arquivo.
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
  raiz.dataset.fonte = escala >= 1.5 ? 'grande' : escala >= 1.2 ? 'media' : 'normal';
  const maisContraste = matchMedia('(prefers-contrast: more), (prefers-reduced-transparency: reduce)').matches;
  if (url.get('contraste') === 'mais' || maisContraste) raiz.dataset.contraste = 'mais';
  const [largura, altura] = (url.get('tamanho') || '').split('x').map(Number);
  if (largura && altura) { raiz.style.setProperty('--largura', largura + 'px'); raiz.style.setProperty('--altura', altura + 'px'); }

  // 132 é a largura de "Calculadoras" em 20 px; 40 é a margem interna do item
  if ((largura || 390) / 2 - 40 < 132 * escala) raiz.dataset.colunas = 1;
  if (largura && largura < 360) raiz.dataset.estreita = '';

  document.addEventListener('DOMContentLoaded', () => {
    const um = (s) => document.querySelector(s);
    const todos = (s) => [...document.querySelectorAll(s)];

    // Os links levam os parâmetros junto
    todos('a[href$=".html"]').forEach((a) => { a.href = a.getAttribute('href') + location.search; });
    if (url.get('rolar') === 'fim' || document.body.dataset.rolar) { const r = um('.rolagem'); r.scrollTop = r.scrollHeight; }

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
  });

  function aparencia(um, todos) {
    const d = document.body.dataset;
    const cores = { codigo: d.codigo, fundo: d.fundo };
    let aba = d.aba || 'codigo';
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
      todos('.tipos button').forEach((b) => b.setAttribute('aria-pressed', b.value === aba));
      um('#painel-cor').hidden = aba === 'logo';
      um('#painel-logo').hidden = aba !== 'logo';
      const semMensagem = aba === 'logo' && 'semAviso' in d;
      const [tipo, texto] = mensagem();
      um('#bom').hidden = semMensagem || tipo !== 'bom';
      um('#ruim').hidden = semMensagem || tipo !== 'erro';
      um(tipo === 'bom' ? '#bom span' : '#ruim span').textContent = texto;
      if (aba === 'logo') return;
      const hex = um('#hex');
      const noHex = rascunho?.campo === 'hex';
      hex.value = noHex ? rascunho.texto : cores[aba];
      hex.setAttribute('aria-invalid', noHex);
      um('.valor .amostra').style.setProperty('--cor', cores[aba]);
      rgb(cores[aba]).forEach((v, i) => {
        const aqui = rascunho?.campo === String(i);
        um(`[type=range][data-canal="${i}"]`).value = v;
        const campo = um(`[type=text][data-canal="${i}"]`);
        campo.value = aqui ? rascunho.texto : v;
        campo.setAttribute('aria-invalid', aqui && !rascunho.calado);
      });
    };
    todos('.tipos button').forEach((b) => b.addEventListener('click', () => { aba = b.value; rascunho = null; desenhar(); }));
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
      um('#logo').style.display = tem ? '' : 'none';
      um('#nome-logo').textContent = tem ? 'logo.png' : 'Sem logo';
      if (um('#trocar')) um('#trocar').textContent = tem ? 'Trocar imagem' : 'Escolher imagem';
      um('#remover').hidden = !tem;
    };
    um('#remover')?.addEventListener('click', () => comLogo(false));
    um('#trocar')?.addEventListener('click', () => comLogo(true));
    desenhar();
  }
})();
