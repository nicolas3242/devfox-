<?php
/**
 * includes/pet.php — o pet do DevFox: a raposa que evolui com o aluno (v20).
 * -----------------------------------------------------------------------------
 * Sugestão do Prof. Jean: skins e transformação por nível. A raposa é
 * desenhada aqui, em SVG, no estilo geométrico do logo — e não com imagens
 * prontas — por três motivos:
 *   - qualquer combinação de fase + pelagem + acessórios fica certa, sem
 *     precisar de uma imagem para cada combinação (5 fases × N skins);
 *   - funciona offline e pesa alguns KB;
 *   - o desenho é original do DevFox (nada de mascote de outra marca).
 *
 * Camadas, de trás para frente: aura (fase 5) → caudas → corpo → peito →
 * patas → pescoço (acessório) → cabeça → rosto (acessório) → cabeça (acessório).
 *
 * As fases mudam a PROPORÇÃO (filhote cabeçudo e de cauda curta; adulta
 * esguia) e acrescentam marcas: estrela na testa (mestra), três caudas e aura
 * (lendária). A pelagem muda as cores; os acessórios são desenhos à parte.
 */

/** Fases do pet: nível mínimo => [código, nome]. */
const FASES_DO_PET = [
    1  => ['filhote',  'Filhote'],
    4  => ['jovem',    'Jovem'],
    9  => ['adulta',   'Adulta'],
    16 => ['mestra',   'Mestra'],
    25 => ['lendaria', 'Lendária'],
];

/**
 * Pelagens: código => [nome, pelo, pelo escuro, peito/rosto, orelha por dentro, olhos].
 * O código é o `slug` do item da Loja (categoria pet_pelagem).
 */
const PELAGENS_DO_PET = [
    'classica' => ['Clássica',  '#ff6b00', '#c24e00', '#fff4e8', '#2b1a10', '#1a1204'],
    'artica'   => ['Ártica',    '#e6eef7', '#9fb3c8', '#ffffff', '#5b7088', '#16233a'],
    'noturna'  => ['Noturna',   '#4b3b8f', '#2c2160', '#d9d2ff', '#160f33', '#ffd166'],
    'brasa'    => ['Brasa',     '#e0262b', '#8f1014', '#ffe3c2', '#3a0a0a', '#1a0505'],
    'python'   => ['Python',    '#3b78c2', '#24548f', '#ffd845', '#173a63', '#10233d'],
    'web'      => ['Web',       '#ef6c2c', '#2965f1', '#fff1e6', '#1c3f99', '#14213d'],
    'js'       => ['JavaScript','#f0d23a', '#c4a417', '#fff8d6', '#323330', '#1d1d1b'],
    'dourada'  => ['Dourada',   '#f5b82e', '#b9811a', '#fff6d6', '#6b4708', '#2b1a03'],
];

/** Acessórios por lugar: código => nome. O desenho fica em acessorioDoPet(). */
const ACESSORIOS_DO_PET = [
    'cabeca'  => ['bone' => 'Boné', 'coroa' => 'Coroa', 'fone' => 'Fone de ouvido', 'mago' => 'Chapéu de mago'],
    'rosto'   => ['oculos' => 'Óculos de leitura', 'escuros' => 'Óculos escuros', 'monoculo' => 'Monóculo'],
    'pescoco' => ['cachecol' => 'Cachecol', 'gravata' => 'Gravata-borboleta', 'bandana' => 'Bandana'],
];

/** Fase do pet para um nível: ['codigo', 'nome', 'nivel', 'indice' (1..5), 'proximo' (nível da próxima ou null)]. */
function faseDoPet(int $nivel): array
{
    $niveis = array_keys(FASES_DO_PET);
    $atual = $niveis[0];
    $proximo = null;
    foreach ($niveis as $i => $minimo) {
        if ($nivel >= $minimo) {
            $atual = $minimo;
            $proximo = $niveis[$i + 1] ?? null;
        }
    }
    [$codigo, $nome] = FASES_DO_PET[$atual];
    return ['codigo' => $codigo, 'nome' => $nome, 'nivel' => $atual,
            'indice' => array_search($atual, $niveis, true) + 1, 'proximo' => $proximo];
}

/**
 * O SVG do pet.
 *
 * @param string $fase     código da fase (filhote..lendaria)
 * @param array  $visual   ['pelagem' => 'classica', 'cabeca' => ?, 'rosto' => ?, 'pescoco' => ?]
 * @param string $rotulo   texto alternativo (leitor de tela); '' = decorativo
 */
function desenharPet(string $fase, array $visual = [], string $rotulo = '', string $classe = ''): string
{
    $pel = PELAGENS_DO_PET[$visual['pelagem'] ?? 'classica'] ?? PELAGENS_DO_PET['classica'];
    [, $pelo, $escuro, $peito, $orelha, $olho] = $pel;

    // Proporções por fase: [escala da cabeça, escala do corpo, escala da cauda, olhos maiores?]
    [$eCab, $eCorpo, $eCauda, $olhoGrande] = match ($fase) {
        'filhote'  => [1.18, 0.72, 0.62, true],
        'jovem'    => [1.07, 0.86, 0.82, true],
        'adulta'   => [1.0, 1.0, 1.0, false],
        'mestra'   => [1.0, 1.02, 1.08, false],
        'lendaria' => [1.0, 1.04, 1.12, false],
        default    => [1.0, 1.0, 1.0, false],
    };
    $id = 'p' . substr(md5($fase . json_encode($visual) . $classe), 0, 6);

    // Corpo: escala a partir da base (100, 212), para o pet continuar "sentado no chão".
    $tCorpo = sprintf('translate(100 212) scale(%.3f) translate(-100 -212)', $eCorpo);
    // Cabeça: escala a partir do pescoço; o pescoço desce junto com o corpo menor.
    $pescocoY = 212 - (212 - 120) * $eCorpo;
    $tCabeca = sprintf('translate(100 %.1f) scale(%.3f) translate(-100 -120)', $pescocoY, $eCab);
    $tCauda = sprintf('translate(128 200) scale(%.3f) translate(-128 -200)', $eCauda * $eCorpo);

    $s = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 220" class="pet ' . e($classe) . ' pet-' . e($fase) . '"'
       . ($rotulo !== '' ? ' role="img" aria-label="' . e($rotulo) . '"' : ' aria-hidden="true"') . '>';
    $s .= '<defs><radialGradient id="' . $id . 'a" cx="50%" cy="55%" r="50%">'
        . '<stop offset="0" stop-color="' . $pelo . '" stop-opacity=".45"/><stop offset="1" stop-color="' . $pelo . '" stop-opacity="0"/></radialGradient></defs>';

    // Sombra no chão
    $s .= '<ellipse cx="100" cy="213" rx="' . round(52 * $eCorpo) . '" ry="6" fill="#000" opacity=".28"/>';

    // Aura da lendária
    if ($fase === 'lendaria') {
        $s .= '<circle cx="100" cy="120" r="98" fill="url(#' . $id . 'a)" class="pet-aura"/>';
        foreach ([[30, 60], [168, 52], [178, 140], [22, 150], [150, 20]] as [$x, $y]) {
            $s .= '<path d="M' . $x . ' ' . ($y - 6) . ' L' . ($x + 2) . ' ' . ($y - 2) . ' L' . ($x + 6) . ' ' . $y . ' L' . ($x + 2) . ' ' . ($y + 2)
                . ' L' . $x . ' ' . ($y + 6) . ' L' . ($x - 2) . ' ' . ($y + 2) . ' L' . ($x - 6) . ' ' . $y . ' L' . ($x - 2) . ' ' . ($y - 2) . ' Z" fill="#ffe08a" class="pet-brilho"/>';
        }
    }

    // Caudas (a lendária tem três, em leque)
    $cauda = '<path d="M118 204 C150 214 186 196 186 160 C186 132 168 112 150 108 C160 128 164 150 150 170 C140 184 126 190 112 192 Z" fill="' . $pelo . '"/>'
           . '<path d="M150 108 C168 112 186 132 186 160 C186 170 183 178 178 185 C176 166 168 142 150 108 Z" fill="' . $escuro . '" opacity=".55"/>'
           . '<path d="M186 160 C186 178 176 192 162 200 C168 188 172 176 170 164 C176 162 182 160 186 160 Z" fill="' . $peito . '"/>';
    $s .= '<g transform="' . $tCauda . '">';
    if ($fase === 'lendaria') {
        // três caudas: a de sempre, uma espelhada à esquerda e uma no meio, mais alta
        $s .= '<g transform="translate(200 0) scale(-1 1) translate(128 200) scale(.8) translate(-128 -200)" opacity=".9">' . $cauda . '</g>';
        $s .= '<g transform="rotate(-24 128 200)" opacity=".75">' . $cauda . '</g>';
    }
    $s .= $cauda . '</g>';

    // Corpo sentado, peito claro e patas
    $s .= '<g transform="' . $tCorpo . '">'
        . '<path d="M100 116 L132 130 L146 178 L140 212 L60 212 L54 178 L68 130 Z" fill="' . $pelo . '"/>'
        . '<path d="M132 130 L146 178 L140 212 L118 212 L126 170 Z" fill="' . $escuro . '" opacity=".45"/>'
        . '<path d="M100 120 L120 134 L112 176 L100 188 L88 176 L80 134 Z" fill="' . $peito . '"/>'
        . '<path d="M74 176 L90 176 L92 212 L72 212 Z" fill="' . $escuro . '"/>'
        . '<path d="M110 176 L126 176 L128 212 L108 212 Z" fill="' . $escuro . '"/>'
        . '<path d="M72 204 L92 204 L93 213 L70 213 Z" fill="' . $orelha . '"/>'
        . '<path d="M108 204 L128 204 L130 213 L107 213 Z" fill="' . $orelha . '"/>';
    if ($fase === 'mestra' || $fase === 'lendaria') {
        // marcas no peito: o "</>" do DevFox, em brilho
        $s .= '<path d="M92 146 L86 152 L92 158 M108 146 L114 152 L108 158 M103 144 L97 160" fill="none" stroke="#ffd166" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" class="pet-marca"/>';
    }
    $s .= acessorioDoPet('pescoco', (string) ($visual['pescoco'] ?? ''), $escuro);
    $s .= '</g>';

    // Cabeça (geométrica, como o logo)
    $s .= '<g transform="' . $tCabeca . '">'
        // orelhas
        . '<path d="M60 70 L56 22 L90 54 Z" fill="' . $pelo . '"/>'
        . '<path d="M140 70 L144 22 L110 54 Z" fill="' . $pelo . '"/>'
        . '<path d="M64 62 L62 34 L82 54 Z" fill="' . $orelha . '"/>'
        . '<path d="M136 62 L138 34 L118 54 Z" fill="' . $orelha . '"/>'
        // rosto
        . '<path d="M52 82 L62 56 L100 50 L138 56 L148 82 L128 102 L100 126 L72 102 Z" fill="' . $pelo . '"/>'
        . '<path d="M100 50 L138 56 L148 82 L128 102 L100 126 Z" fill="' . $escuro . '" opacity=".22"/>'
        // bochechas e focinho claros
        . '<path d="M52 82 L84 92 L100 126 L72 102 Z" fill="' . $peito . '"/>'
        . '<path d="M148 82 L116 92 L100 126 L128 102 Z" fill="' . $peito . '"/>'
        . '<path d="M90 100 L100 96 L110 100 L100 126 Z" fill="' . $peito . '"/>';
    // olhos redondos e com brilho (amigáveis); quanto mais nova, maiores
    [$rx, $ry, $brilho] = $olhoGrande ? ($fase === 'filhote' ? [7.5, 8.5, 2.6] : [7, 8, 2.4]) : [6, 7, 2];
    $s .= '<ellipse cx="80" cy="84" rx="' . $rx . '" ry="' . $ry . '" fill="' . $olho . '"/>'
        . '<ellipse cx="120" cy="84" rx="' . $rx . '" ry="' . $ry . '" fill="' . $olho . '"/>'
        . '<circle cx="' . (80 + $rx / 3) . '" cy="' . (84 - $ry / 3) . '" r="' . $brilho . '" fill="#fff"/>'
        . '<circle cx="' . (120 + $rx / 3) . '" cy="' . (84 - $ry / 3) . '" r="' . $brilho . '" fill="#fff"/>';
    // nariz
    $s .= '<path d="M94 118 L106 118 L100 127 Z" fill="' . $olho . '"/>';
    if ($fase === 'mestra' || $fase === 'lendaria') {
        $s .= '<path d="M100 60 L103 67 L110 68 L104.5 72.5 L106 80 L100 76 L94 80 L95.5 72.5 L90 68 L97 67 Z" fill="#ffd166" class="pet-estrela"/>';
    }
    $s .= acessorioDoPet('rosto', (string) ($visual['rosto'] ?? ''), $escuro);
    $s .= acessorioDoPet('cabeca', (string) ($visual['cabeca'] ?? ''), $escuro);
    $s .= '</g></svg>';

    return $s;
}

/** Desenho de um acessório, nas coordenadas da cabeça (rosto/cabeça) ou do corpo (pescoço). */
function acessorioDoPet(string $lugar, string $codigo, string $escuro): string
{
    return match ($lugar . ':' . $codigo) {
        'cabeca:bone' => '<path d="M64 60 Q100 30 136 60 L136 64 L64 64 Z" fill="#2f6fde"/>'
            . '<path d="M100 60 L150 62 L148 68 L100 66 Z" fill="#1d4fb0"/><circle cx="100" cy="40" r="3" fill="#1d4fb0"/>',
        'cabeca:coroa' => '<path d="M72 54 L76 30 L88 44 L100 26 L112 44 L124 30 L128 54 Z" fill="#ffd166" stroke="#c99a1f" stroke-width="1.5"/>'
            . '<circle cx="100" cy="46" r="3.2" fill="#e0262b"/>',
        'cabeca:fone' => '<path d="M56 78 Q56 30 100 30 Q144 30 144 78" fill="none" stroke="#1f2937" stroke-width="6"/>'
            . '<rect x="46" y="70" width="14" height="22" rx="5" fill="#ff6b00" stroke="#1f2937" stroke-width="2"/>'
            . '<rect x="140" y="70" width="14" height="22" rx="5" fill="#ff6b00" stroke="#1f2937" stroke-width="2"/>',
        'cabeca:mago' => '<path d="M66 58 L100 4 L134 58 Z" fill="#4b3b8f"/><path d="M58 58 L142 58 L136 64 L64 64 Z" fill="#2c2160"/>'
            . '<path d="M96 26 L98 30 L102 30 L99 33 L100 37 L96 35 L92 37 L93 33 L90 30 L94 30 Z" fill="#ffd166"/>',
        'rosto:oculos' => '<g fill="none" stroke="#e5e7eb" stroke-width="2.6"><circle cx="79" cy="85" r="10"/><circle cx="121" cy="85" r="10"/>'
            . '<path d="M89 84 Q100 79 111 84"/></g>',
        'rosto:escuros' => '<path d="M64 78 L96 78 L92 92 L70 92 Z" fill="#111827"/><path d="M104 78 L136 78 L130 92 L108 92 Z" fill="#111827"/>'
            . '<path d="M96 80 L104 80" stroke="#111827" stroke-width="3"/>',
        'rosto:monoculo' => '<circle cx="121" cy="85" r="10" fill="#bfe3ff" fill-opacity=".25" stroke="#ffd166" stroke-width="2.4"/>'
            . '<path d="M129 92 Q134 108 126 118" fill="none" stroke="#ffd166" stroke-width="1.5"/>',
        'pescoco:cachecol' => '<path d="M72 124 Q100 140 128 124 L130 134 Q100 150 70 134 Z" fill="#e0262b"/>'
            . '<path d="M114 136 L124 168 L112 170 L106 140 Z" fill="#b71c1c"/>',
        'pescoco:gravata' => '<path d="M100 132 L84 124 L84 142 Z" fill="#7c3aed"/><path d="M100 132 L116 124 L116 142 Z" fill="#7c3aed"/>'
            . '<circle cx="100" cy="133" r="4" fill="#5b21b6"/>',
        'pescoco:bandana' => '<path d="M70 126 L130 126 L100 160 Z" fill="#00a35a"/>'
            . '<circle cx="92" cy="134" r="2" fill="#fff"/><circle cx="108" cy="134" r="2" fill="#fff"/><circle cx="100" cy="146" r="2" fill="#fff"/>',
        default => '',
    };
}

/* -----------------------------------------------------------------------------
 * Dados do pet (v20): nome, skins equipadas, prêmios automáticos.
 *
 * As skins são itens da Loja (itens_loja) das categorias pet_*. O código que
 * o desenho usa é o slug sem o prefixo "pet-": o item 'pet-artica' é a
 * pelagem 'artica'. Item de origem 'loja' se compra com moedas; os de origem
 * 'conquista' e 'trilha' chegam sozinhos (concederPremiosDoPet) e os de
 * 'evento' vêm como prêmio do desafio da semana (includes/eventos.php).
 * -------------------------------------------------------------------------- */

const PET_NOME_PADRAO = 'Fox';

/** Categoria da Loja => lugar no desenho. */
const CATEGORIAS_DO_PET = [
    'pet_pelagem' => 'pelagem',
    'pet_cabeca'  => 'cabeca',
    'pet_rosto'   => 'rosto',
    'pet_pescoco' => 'pescoco',
];

/** Rótulo de cada lugar, para as telas. */
const LUGARES_DO_PET = [
    'pelagem' => 'Pelagem',
    'cabeca'  => 'Cabeça',
    'rosto'   => 'Rosto',
    'pescoco' => 'Pescoço',
];

/**
 * Código de desenho a partir do slug do item (ou null se não for um código
 * que o desenho conhece — item criado à mão no banco, por exemplo).
 */
function codigoDoItemDoPet(?string $slug, string $lugar): ?string
{
    if ($slug === null || !str_starts_with($slug, 'pet-')) {
        return null;
    }
    $codigo = substr($slug, 4);
    $validos = $lugar === 'pelagem' ? PELAGENS_DO_PET : (ACESSORIOS_DO_PET[$lugar] ?? []);
    return array_key_exists($codigo, $validos) ? $codigo : null;
}

/** SQL dos JOINs que trazem o slug das 4 skins equipadas (u = usuarios). */
function sqlSkinsDoPet(): string
{
    return " LEFT JOIN itens_loja pp ON pp.id = u.pet_pelagem_id
             LEFT JOIN itens_loja pc ON pc.id = u.pet_cabeca_id
             LEFT JOIN itens_loja pr ON pr.id = u.pet_rosto_id
             LEFT JOIN itens_loja ps ON ps.id = u.pet_pescoco_id ";
}

/** Colunas que acompanham sqlSkinsDoPet(). */
function colunasSkinsDoPet(): string
{
    return 'pp.slug AS pet_pelagem_slug, pc.slug AS pet_cabeca_slug, pr.slug AS pet_rosto_slug, ps.slug AS pet_pescoco_slug';
}

/** Monta o $visual de desenharPet() a partir de uma linha com as colunas acima. */
function visualDaLinha(array $linha): array
{
    $visual = [];
    foreach (LUGARES_DO_PET as $lugar => $_) {
        $codigo = codigoDoItemDoPet($linha['pet_' . $lugar . '_slug'] ?? null, $lugar);
        if ($codigo !== null) {
            $visual[$lugar] = $codigo;
        }
    }
    return $visual;
}

/**
 * Tudo o que as telas precisam para mostrar o pet de um usuário.
 *
 * @return array{nome:string, fase:array, visual:array, nivel:int, xp:int, fase_vista:int, ranking_mostra:string}
 */
function petDoUsuario(PDO $pdo, int $usuarioId): array
{
    $stmt = $pdo->prepare(
        "SELECT u.xp, u.pet_nome, u.pet_fase_vista, u.ranking_mostra, " . colunasSkinsDoPet() . "
           FROM usuarios u " . sqlSkinsDoPet() . " WHERE u.id = ?"
    );
    $stmt->execute([$usuarioId]);
    $linha = $stmt->fetch() ?: ['xp' => 0, 'pet_nome' => null, 'pet_fase_vista' => 1, 'ranking_mostra' => 'pet'];

    $nivel = calcularNivel((int) $linha['xp']);
    return [
        'nome'           => ($linha['pet_nome'] ?? '') !== '' ? $linha['pet_nome'] : PET_NOME_PADRAO,
        'fase'           => faseDoPet($nivel),
        'visual'         => visualDaLinha($linha),
        'nivel'          => $nivel,
        'xp'             => (int) $linha['xp'],
        'fase_vista'     => (int) $linha['pet_fase_vista'],
        'ranking_mostra' => $linha['ranking_mostra'] ?? 'foto',
    ];
}

/** Nome do pet: null se estiver bom, ou a mensagem de erro. */
function erroDoNomeDoPet(string $nome): ?string
{
    $nome = trim($nome);
    $tamanho = mb_strlen($nome, 'UTF-8');
    if ($tamanho < 2 || $tamanho > 16) {
        return 'O nome do pet precisa ter de 2 a 16 letras.';
    }
    if (!preg_match('/^[\p{L}\p{N} ]+$/u', $nome)) {
        return 'Use só letras, números e espaço no nome do pet.';
    }
    if (temPalavraProibida($nome)) {
        return 'Escolha outro nome para o pet.';
    }
    return null;
}

/**
 * Entrega as skins de prêmio que o aluno já mereceu e ainda não tem:
 *   origem 'conquista' → origem_ref = código da conquista desbloqueada;
 *   origem 'trilha'    → origem_ref = título da trilha de curso concluída.
 * Idempotente: pode ser chamada a cada conclusão. Devolve os itens novos.
 *
 * @return array<int,array{nome:string,origem:string}>
 */
function concederPremiosDoPet(PDO $pdo, int $alunoId): array
{
    $stmt = $pdo->prepare(
        "SELECT i.id, i.nome, i.origem, i.origem_ref
           FROM itens_loja i
          WHERE i.origem IN ('conquista', 'trilha') AND i.ativo = 1
            AND NOT EXISTS (SELECT 1 FROM compras c WHERE c.item_id = i.id AND c.usuario_id = ?)"
    );
    $stmt->execute([$alunoId]);
    $pendentes = $stmt->fetchAll();
    if ($pendentes === []) {
        return [];
    }

    require_once __DIR__ . '/eventos.php';     // darItemDePresente()
    $novos = [];
    foreach ($pendentes as $item) {
        $mereceu = false;
        if ($item['origem'] === 'conquista') {
            $q = $pdo->prepare(
                "SELECT 1 FROM conquistas_usuarios cu JOIN conquistas c ON c.id = cu.conquista_id
                  WHERE cu.usuario_id = ? AND c.codigo = ?"
            );
            $q->execute([$alunoId, (string) $item['origem_ref']]);
            $mereceu = (bool) $q->fetchColumn();
        } else {
            $q = $pdo->prepare("SELECT id FROM trilhas WHERE titulo = ? AND tipo = 'curso' LIMIT 1");
            $q->execute([(string) $item['origem_ref']]);
            $trilhaId = (int) $q->fetchColumn();
            $mereceu = $trilhaId > 0 && trilhaConcluida(estadoDosModulos($pdo, $trilhaId, $alunoId));
        }
        if ($mereceu && darItemDePresente($pdo, $alunoId, (int) $item['id'])) {
            $novos[] = ['nome' => $item['nome'], 'origem' => $item['origem']];
        }
    }
    return $novos;
}

/** Como se ganha um item que não está à venda (texto para a Loja e o Meu pet). */
function comoGanharItem(PDO $pdo, array $item): string
{
    $ref = (string) ($item['origem_ref'] ?? '');
    switch ($item['origem'] ?? 'loja') {
        case 'conquista':
            $q = $pdo->prepare("SELECT titulo FROM conquistas WHERE codigo = ?");
            $q->execute([$ref]);
            return 'Ganhe a conquista "' . ($q->fetchColumn() ?: $ref) . '".';
        case 'trilha':
            return 'Conclua a trilha ' . $ref . '.';
        case 'evento':
            return 'Prêmio de evento: fique de olho nos avisos.';
        default:
            return '';
    }
}

/**
 * O que aparece ao lado do nome no ranking: o pet ou a foto, como o aluno
 * escolheu em "Meu pet". A linha precisa de foto_avatar, moldura_slug, xp,
 * pet_nome, ranking_mostra e das colunas de colunasSkinsDoPet().
 */
function retratoNoRanking(array $linha, string $classeFoto = 'avatar-pequeno'): string
{
    if (($linha['ranking_mostra'] ?? 'foto') !== 'pet') {
        return imgAvatar($linha['foto_avatar'] ?? null, $classeFoto, classeMoldura($linha['moldura_slug'] ?? null));
    }
    $fase = faseDoPet(calcularNivel((int) ($linha['xp'] ?? 0)));
    $nome = ($linha['pet_nome'] ?? '') !== '' ? $linha['pet_nome'] : PET_NOME_PADRAO;
    return '<span class="retrato-pet" title="' . e($nome . ' · ' . $fase['nome']) . '">'
         . desenharPet($fase['codigo'], visualDaLinha($linha), '', 'pet-icone') . '</span>';
}
