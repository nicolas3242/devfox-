# Pyodide (Python no navegador) — cópia local

A trilha de **Lógica de Programação** é em Python, e o código do aluno roda
**dentro do navegador**, pelo Pyodide. O servidor nunca executa código de aluno.

Por padrão, o DevFox procura o Pyodide **nesta pasta**. Se não encontrar, tenta
a CDN (`cdn.jsdelivr.net`). Ou seja: **sem esta pasta preenchida, a primeira
trilha do sistema depende de internet** — e a rede da escola pode bloquear CDN.

## Esta pasta já veio preenchida?

Se existe o arquivo `pyodide.js` aqui, **está tudo pronto** — nada a fazer.
A pasta é entregue preenchida nos pacotes do projeto, mas **não vai para o
Git** (`.gitignore`), então quem clonar o repositório precisa dos passos
abaixo.

## Como instalar a cópia local (uma vez)

1. Baixe o pacote da versão **0.27.7**:
   `https://github.com/pyodide/pyodide/releases/download/0.27.7/pyodide-0.27.7.tar.bz2`
2. Extraia. Dentro vem a pasta `pyodide/`.
3. Copie o **conteúdo** dessa pasta para cá (`assets/vendor/pyodide/`), de forma
   que exista o arquivo `assets/vendor/pyodide/pyodide.js`.
4. Recarregue a tela de um desafio de Python. Pronto — funciona offline.

## O mínimo necessário

O pacote completo tem ~250 MB porque traz a biblioteca científica inteira
(numpy, pandas...). As atividades do DevFox usam só a biblioteca padrão. Para
uma instalação enxuta (~15 MB), basta copiar:

```
pyodide.js
pyodide.asm.js
pyodide.asm.wasm
pyodide-lock.json
python_stdlib.zip
```

Se um exercício futuro precisar de um pacote externo, copie também o `.whl`
correspondente do pacote original.

## Versão

Se trocar a versão, atualize também a constante `PYODIDE_CDN` em
`assets/js/executor-python.worker.js` — as duas precisam combinar, senão o
`pyodide-lock.json` local não corresponde ao `.wasm` da CDN.

> Esta pasta é ignorada pelo Git (`.gitignore`): são arquivos binários grandes,
> cada pessoa baixa na própria máquina.
