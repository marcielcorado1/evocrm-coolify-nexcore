# Imagem do processor do EvoCRM com as correções NexCore embutidas.
# O Coolify constrói esta imagem a partir do repositório (build context = raiz do repo),
# copiando o arquivo corrigido por cima da imagem oficial.
#
# A imagem base fica PRESA por digest (release 1.2 do evo-ai-processor-community,
# dez/2026). Motivo: com ":latest", um deploy puxava uma versão nova do Evo e o
# patch (cópia inteira de um arquivo antigo) derrubava o processor
# (ImportError: AgentValidationError). Para atualizar o Evo: troque o digest,
# refaça o patch sobre o arquivo novo e teste antes de subir.

FROM evoapicloud/evo-ai-processor-community:latest@sha256:189442632fde3667377c00c2f815cb6e7fcb9c06381f6aa29127488fb949c078

# --- correções NexCore (custom tools HTTP) ---
# Fix 4: aceita parâmetros no formato flat da UI (além do aninhado parameters.*)
# Fix 5: em POST/PUT/PATCH os "values" vão no corpo, não na query string
# (Os demais fixes antigos — get_custom_tool, db, model SQLAlchemy, pool do banco,
#  assinatura para o LLM — já vieram corrigidos na release 1.2 do Evo.)
COPY patches/tool_builder.py        /app/src/services/adk/tool_builder.py
