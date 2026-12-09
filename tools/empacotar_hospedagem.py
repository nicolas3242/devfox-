"""
tools/empacotar_hospedagem.py — monta o que sobe para a hospedagem (v23).

Gera, na pasta deploy/ (fora do Git):

  deploy/site/                  os arquivos do site, prontos para arrastar no
                                FileZilla para dentro de htdocs/
  deploy/DevFox_site.zip        os mesmos arquivos num .zip (para o Gerenciador
                                de Arquivos, se ele tiver "Extrair")
  deploy/devfox_hospedagem.sql  banco.sql + dados_demo.sql, SEM o
                                "CREATE DATABASE devfox / USE devfox": na
                                hospedagem o banco já existe e tem outro nome
                                (if0_..._devfox), e o usuário não pode criar banco.

O QUE FICA DE FORA, e por quê:
  - database/, docs/, testes/, tools/, *.md e *.bat: não são servidos para o
    aluno (o .htaccess já os bloqueava; aqui nem sobem).
  - config/conexao.php: tem as senhas DA SUA MÁQUINA. Na hospedagem ele é
    criado a partir de config/conexao.producao.exemplo.php (docs/HOSPEDAGEM.md).
  - assets/vendor/pyodide/: o arquivo .wasm tem ~10 MB, acima do limite da
    InfinityFree. O DevFox já cai sozinho na CDN do Pyodide quando a cópia
    local não existe — e, no ar, a escola precisa de internet de qualquer jeito.

USO (na raiz do projeto):   python tools/empacotar_hospedagem.py
"""
import io
import os
import re
import shutil
import subprocess
import sys
import zipfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, 'deploy')

FORA_PASTAS = ('database/', 'docs/', 'testes/', 'tools/', 'deploy/', 'node_modules/')
FORA_ARQUIVOS = {'config/conexao.php', '.gitignore', '.gitattributes'}
FORA_EXTENSOES = ('.md', '.bat', '.py', '.sql', '.tgz', '.log')


def arquivos_do_projeto():
    """Os arquivos que o Git conhece (versionados ou novos, nunca os ignorados)."""
    saida = subprocess.run(['git', 'ls-files', '--cached', '--others', '--exclude-standard', '-z'],
                           cwd=RAIZ, capture_output=True, check=True).stdout.decode('utf-8')
    return sorted(f for f in saida.split('\0') if f)


def vai_para_o_site(caminho):
    if caminho.startswith(FORA_PASTAS) or caminho in FORA_ARQUIVOS:
        return False
    if caminho.startswith('assets/vendor/pyodide/'):
        return False
    if '/' not in caminho and caminho not in ('index.php', '.htaccess'):
        return False                       # AGENTS.md, README.md, diagnostico.bat...
    if caminho.endswith(FORA_EXTENSOES) and caminho != 'logs/LEIAME.txt':
        return False
    return os.path.isfile(os.path.join(RAIZ, caminho))


def sql_da_hospedagem():
    banco = io.open(os.path.join(RAIZ, 'database', 'banco.sql'), encoding='utf-8').read()
    demo = io.open(os.path.join(RAIZ, 'database', 'dados_demo.sql'), encoding='utf-8').read()
    sem_create, n = re.subn(r'^CREATE DATABASE IF NOT EXISTS devfox[\s\S]*?;\s*^USE devfox;\s*$', '',
                            banco, count=1, flags=re.M)
    if n != 1:
        sys.exit('Não achei o "CREATE DATABASE ... USE devfox;" no banco.sql — o formato mudou?')
    cabecalho = ('-- =====================================================================\n'
                 '-- DevFox — banco para a HOSPEDAGEM (gerado por tools/empacotar_hospedagem.py)\n'
                 '-- banco.sql + dados_demo.sql, sem CREATE DATABASE/USE: importe no phpMyAdmin\n'
                 '-- com o banco if0_..._devfox SELECIONADO. Apaga e recria todas as tabelas.\n'
                 '-- =====================================================================\n\n')
    return cabecalho + sem_create + '\n\n' + demo


def main():
    if os.path.isdir(SAIDA):
        shutil.rmtree(SAIDA)
    pasta_site = os.path.join(SAIDA, 'site')
    os.makedirs(pasta_site)

    arquivos = [f for f in arquivos_do_projeto() if vai_para_o_site(f)]
    for f in arquivos:
        destino = os.path.join(pasta_site, *f.split('/'))
        os.makedirs(os.path.dirname(destino), exist_ok=True)
        shutil.copy2(os.path.join(RAIZ, f), destino)

    with zipfile.ZipFile(os.path.join(SAIDA, 'DevFox_site.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
        for f in arquivos:
            z.write(os.path.join(RAIZ, f), f)

    io.open(os.path.join(SAIDA, 'devfox_hospedagem.sql'), 'w', encoding='utf-8', newline='\n').write(sql_da_hospedagem())
    # deploy/ fica dentro do htdocs local: sem isto, http://localhost/DevFox/deploy/
    # entregaria o SQL com a turma inteira e abriria uma segunda cópia do site.
    io.open(os.path.join(SAIDA, '.htaccess'), 'w', encoding='utf-8', newline='\n').write(
        '# Pacote para a hospedagem: nada aqui é servido pelo XAMPP.\nRequire all denied\n')

    print('Pronto em deploy/: %d arquivos do site, DevFox_site.zip e devfox_hospedagem.sql' % len(arquivos))
    maior = max(arquivos, key=lambda f: os.path.getsize(os.path.join(RAIZ, f)))
    print('Maior arquivo: %s (%.1f MB) — o limite da InfinityFree é 10 MB'
          % (maior, os.path.getsize(os.path.join(RAIZ, maior)) / 1e6))


if __name__ == '__main__':
    main()
