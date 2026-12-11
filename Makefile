.POSIX:
.SILENT:

MAKEFLAGS += --no-print-directory -s

# ----------------------------------------------------------------
# Makefile: ICPC Training Hub & Competitive Programming Suite
# ----------------------------------------------------------------

CXX        ?= c++
CXXFLAGS   ?= -O3 -Wall -Wextra -Wconversion -Wshadow -std=c++23
DBGFLAGS   ?= -fsanitize=address,undefined -g -Wall -Wextra -Wconversion -Wshadow -std=c++23

.SUFFIXES:
.SUFFIXES: .cpp .debug

.PHONY: actions actions-audit actions-logs actions-logs-all actions-rerun actions-cancel all help setup setup-hooks hooks lint audit test format prettier clang-format build-latex release-map clean check-binaries ci

all: help

ACTIONS_REPOS = .
UI            = sh .scripts/ui.sh

### ================================
### HELP & DOCUMENTATION
### ================================
help:
	. ./.scripts/ui.sh; \
	printf "\n  Maratona SBC de Programação (ICPC) — Treinos & Automação\n"; \
	_ui_help_sec "Ambiente & Toolchain:"; \
	_ui_help_cmd "setup"          "Configura hooks do Git e valida compiladores C++ e Python"; \
	_ui_help_cmd "setup-hooks"    "Configura core.hooksPath para .githooks local"; \
	_ui_help_cmd "hooks"          "Alias de setup-hooks (instala e ativa ganchos Git locais)"; \
	_ui_help_sec "Compilação (Manual):"; \
	_ui_help_cmd "<Questão>"      "Compila questão (ex: make A) em modo submissão (-O3)"; \
	_ui_help_cmd "<Q>.debug"      "Compila questão com AddressSanitizer e UndefinedBehavior"; \
	_ui_help_sec "Caderno LaTeX (ICPC TRD):"; \
	_ui_help_cmd "build-latex"    "Compila o caderno LaTeX em dist/caderno-consultas-icpc.pdf"; \
	_ui_help_cmd "release-map"    "Exibe o mapeamento de artefatos LaTeX para release"; \
	_ui_help_sec "Qualidade & Validação:"; \
	_ui_help_cmd "format"         "Formata códigos C++ (clang-format) e documentação (prettier)"; \
	_ui_help_cmd "clang-format"   "Formata arquivos C++ com clang-format"; \
	_ui_help_cmd "prettier"       "Formata documentações Markdown com Prettier"; \
	_ui_help_cmd "lint"           "Verifica formatação Markdown e ausência de binários rastreados"; \
	_ui_help_cmd "audit"          "Executa auditoria estática de integridade (alias de lint)"; \
	_ui_help_cmd "check-binaries" "Verifica se há binários compilados rastreados no Git"; \
	_ui_help_cmd "test"           "Valida compilação C++23 de modelo/main.cpp sem deixar binários"; \
	_ui_help_cmd "ci"             "Executa bateria completa de quality gates locais"; \
	_ui_help_sec "Limpeza:"; \
	_ui_help_cmd "clean"          "Remove binários de questões gerados ([A-Z], *.debug)"; \
	_ui_help_sec "CI/CD & GitHub Actions:"; \
	_ui_help_cmd "actions"          "Resumo enxuto dos últimos runs de CI/CD (via gh)"; \
	_ui_help_cmd "actions-audit"    "Auditoria estruturada de CI/CD (jobs, falhas e sinais)"; \
	_ui_help_cmd "actions-logs"     "Exibe logs de falha dos últimos runs (via gh)"; \
	_ui_help_cmd "actions-logs-all" "Exibe log completo de todos os últimos runs (via gh)"; \
	_ui_help_cmd "actions-rerun"    "Re-executa apenas jobs falhos/cancelados"; \
	_ui_help_cmd "actions-cancel"   "Cancela todos os runs ativos/travados"; \
	printf '\n'

### ================================
### SETUP & ENVIRONMENT
### ================================
setup: setup-hooks
	$(UI) step "Validando toolchains do sistema..."
	command -v $(CXX) > "/dev/null" 2>&1 && echo "  [OK] Compilador C++: $$($(CXX) --version | head -n 1)" || echo "  [AVISO] Compilador C++ não encontrado!"
	command -v python3 > "/dev/null" 2>&1 && echo "  [OK] Python 3: $$(python3 --version)" || echo "  [AVISO] Python 3 não encontrado!"
	$(UI) ok "Setup concluído com sucesso!"
setup-hooks:
	echo "🔧 Configurando githooks locais..."
	chmod 0755 .githooks/* 2> "/dev/null" || true
	git config core.hooksPath .githooks
	$(UI) ok "core.hooksPath configurado para .githooks"
hooks: setup-hooks

### ================================
### SUFFIX RULES FOR CP
### ================================
.cpp:
	$(UI) step "Compilando $@ (Modo Submissão -O3)..."
	$(CXX) $(CXXFLAGS) $< -o $@

.cpp.debug:
	echo "🐞 Compilando $@ (Modo Sanitizer/Debug)..."
	$(CXX) $(DBGFLAGS) $< -o $@

### ================================
### QUALITY & INTEGRITY GATES
### ================================
lint: check-binaries
	$(UI) step "Validando formatação com Prettier..."
	if command -v prettier > "/dev/null" 2>&1; then \
		find . -type f \( -name "*.md" -o -name "*.json" -o -name "*.jsonc" -o -name "*.yml" -o -name "*.yaml" -o -name "*.html" -o -name "*.css" \) \
			-not -path "*/.git/*" -not -path "*/.venv/*" -not -path "*/node_modules/*" \
			-exec prettier --check {} +; \
		$(UI) ok "Formatação 100% íntegra!"; \
	else \
		$(UI) info "Prettier não encontrado no PATH, ignorando validação."; \
	fi

format: clang-format prettier
	$(UI) ok "Formatação concluída!"
clang-format:
	echo "🎨 Formatando códigos C++ com clang-format..."
	find . -type f \( -name "*.cpp" -o -name "*.hpp" -o -name "*.h" \) -not -path "*/.*" -exec clang-format -i {} + 2> "/dev/null" || true

prettier:
	echo "🎨 Formatando documentações e configurações com Prettier..."
	if command -v prettier > "/dev/null" 2>&1; then \
		find . -type f \( -name "*.md" -o -name "*.json" -o -name "*.jsonc" -o -name "*.yml" -o -name "*.yaml" -o -name "*.html" -o -name "*.css" \) \
			-not -path "*/.git/*" -not -path "*/.venv/*" -not -path "*/node_modules/*" \
			-exec prettier --write {} +; \
		$(UI) ok "Documentação e configurações formatadas com sucesso!"; \
	elif command -v npx > "/dev/null" 2>&1; then \
		npx --yes prettier --write "**/*.{md,json,jsonc,yml,yaml,html,css}" 2> "/dev/null" || true; \
	fi

check-binaries:
	$(UI) step "Verificando se há binários compilados rastreados pelo Git..."
	TRACKED_BINS=$$(git ls-files | grep -E '(\.(exe|out|app|bin|o|obj|a|so|dylib)|\b[A-Z]\b)$$' || true); \
	if [ -n "$$TRACKED_BINS" ]; then \
		$(UI) err "ERRO: Binários indevidos rastreados no Git: $$TRACKED_BINS" >&2; \
		exit 1; \
	fi
	$(UI) ok "Nenhum binário indevido rastreado."
ci: audit test
	$(UI) step "Repositório 100% pronto para commit e push!"
audit: lint

test:
	$(UI) step "Executando testes de compilação C++23..."
	if command -v g++ > "/dev/null" 2>&1; then \
		if g++ $(CXXFLAGS) modelo/main.cpp -o /tmp/test_main && /tmp/test_main; then \
			rm -f /tmp/test_main; \
		else \
			rm -f /tmp/test_main; \
			exit 1; \
		fi; \
	else \
		printf '%s\n' '#include <iostream>' 'int main() { std::cout << "C++23 OK\n"; return 0; }' > /tmp/test_main.cpp; \
		if $(CXX) $(CXXFLAGS) /tmp/test_main.cpp -o /tmp/test_main && /tmp/test_main > "/dev/null"; then \
			rm -f /tmp/test_main.cpp /tmp/test_main; \
		else \
			rm -f /tmp/test_main.cpp /tmp/test_main; \
			exit 1; \
		fi; \
	fi
	$(UI) ok "Testes concluídos com sucesso!"
### ================================
### LATEX SUITE
### ================================
build-latex:
	(cd "consultas" && $(MAKE) all)
	mkdir -p dist
	cp consultas/main.pdf dist/caderno-consultas-icpc.pdf

release-map:
	printf "consultas/main.tex\tcaderno-consultas-icpc.pdf\n"

### ================================
### CLEANUP
### ================================
clean:
	$(UI) step "Removendo binários, arquivos intermediários, caches e .venv..."
	(cd "consultas" && $(MAKE) distclean)
	rm -rf .venv dist
	rm -f [A-Z] [A-Z].exe [A-Z].debug *.debug *.out a.out
	find . -type f \( -name "*.o" -o -name "*.obj" -o -name "in" -o -name "out" \) -exec rm -f {} + 2> "/dev/null" || true
	find . -type d -name "__pycache__" -exec rm -rf {} + 2> "/dev/null" || true
	find . -type d -name ".pytest_cache" -exec rm -rf {} + 2> "/dev/null" || true
	find . -type d -name ".ruff_cache" -exec rm -rf {} + 2> "/dev/null" || true
	find . -type d -name ".mypy_cache" -exec rm -rf {} + 2> "/dev/null" || true
	$(UI) ok "Limpeza concluída."

### ================================
### GITHUB ACTIONS CLI
### ================================
actions:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py summary $(ACTIONS_REPOS)

actions-audit:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py audit $(ACTIONS_REPOS)

actions-logs:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py logs-failed $(ACTIONS_REPOS)

actions-logs-all:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py logs-all $(ACTIONS_REPOS)

actions-rerun:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py rerun $(ACTIONS_REPOS)

actions-cancel:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py cancel $(ACTIONS_REPOS)
