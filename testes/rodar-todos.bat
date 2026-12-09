@echo off
REM ---------------------------------------------------------------------------
REM testes\rodar-todos.bat - roda as 26 suites automaticas do DevFox, em ordem.
REM
REM Use no Windows, com o XAMPP ligado (Apache + MySQL) e o banco ja importado.
REM   1. abra o Prompt de Comando
REM   2. cd C:\xampp\htdocs\DevFox\testes
REM   3. rodar-todos.bat
REM
REM As duas linhas abaixo dizem ONDE o site esta e COMO falar com o MySQL.
REM Ajuste se a sua instalacao for diferente.
REM ---------------------------------------------------------------------------

set DEVFOX_URL=http://localhost/DevFox
set DEVFOX_MYSQL="C:\xampp\mysql\bin\mysql.exe" -u root devfox
set DEVFOX_BANCO=%~dp0..\database\banco.sql
set DEVFOX_PHP="C:\xampp\php\php.exe"

echo.
echo === DevFox: rodando as suites automaticas ===
echo URL:   %DEVFOX_URL%
echo MySQL: %DEVFOX_MYSQL%
echo.
echo ATENCAO: o banco "devfox" e APAGADO e recriado do zero antes de cada
echo suite, a partir de database\banco.sql. Use so no banco de desenvolvimento.
echo Feche esta janela agora para cancelar.
echo.
pause

REM Por que recriar o banco antes de CADA suite: elas criam contas, concluem
REM atividades, reordenam e arquivam trilhas. Rodando todas no mesmo banco, a
REM sujeira de uma vira falha falsa na seguinte (ex.: o teste-admin-gestao
REM nao consegue apagar a trilha 3 porque o teste-trilhas ja deixou progresso
REM nela). Banco novo a cada suite = cada resultado depende so da propria suite.

set FALHAS=0

REM Primeiro os testes unitarios: as regras puras, em menos de 1 segundo.
REM Se eles falham, nao adianta esperar as suites de navegador.
echo -------------------------------------------------------------
echo ^> testes unitarios (PHP e JavaScript)
%DEVFOX_PHP% "%~dp0unit\teste_unitario.php"
if errorlevel 1 (
    set /a FALHAS=1
    echo *** FALHOU: unit\teste_unitario.php
)
node "%~dp0unit\teste_unitario.js"
if errorlevel 1 (
    set /a FALHAS=1
    echo *** FALHOU: unit\teste_unitario.js
)

for %%T in (
    teste-worker.js
    teste-prova.js
    teste-conquistas.js
    teste-admin.js
    teste-loja.js
    teste-inicio.js
    teste-trilhas.js
    teste-conta.js
    teste-perfil.js
    teste-graves.js
    teste-medios.js
    teste-menores.js
    teste-admin-gestao.js
    teste-admin-acesso.js
    teste-editor.js
    teste-boasvindas.js
    teste-python.js
    teste-ranking.js
    teste-tutorial.js
    teste-desafios.js
    teste-pet.js
    teste-avisos.js
    teste-cadastro.js
    teste-economia.js
    teste-projeto-final.js
    teste-mysql.js
) do (
    echo -------------------------------------------------------------
    echo ^> %%T
    %DEVFOX_MYSQL% < "%DEVFOX_BANCO%"
    if errorlevel 1 (
        echo *** NAO CONSEGUI RECRIAR O BANCO. O MySQL do XAMPP esta ligado?
        set /a FALHAS=1
    )
    node %%T
    if errorlevel 1 (
        set /a FALHAS=1
        echo *** FALHOU: %%T
    )
)

echo.
echo -------------------------------------------------------------
if "%FALHAS%"=="0" (
    echo TUDO PASSOU.
) else (
    echo ALGUMA SUITE FALHOU. Role a tela para achar a linha com ***.
)
echo.
pause
