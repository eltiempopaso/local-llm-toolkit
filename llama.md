## Comandos `curl` de monitorización (`llama-server` router)

```bash
# Listar los IDs de modelos registrados en el router
curl -s http://localhost:8080/v1/models | jq '.data[].id'

# Ver estado de ocupación (is_processing) y capacidad de contexto (n_ctx) de cada slot
curl -s "http://localhost:8080/slots?model=gemma-chat" | jq '.[] | {id, is_processing, n_ctx}'

# Monitorizar los slots en tiempo real cada 0.5 segundos mientras llegan peticiones
watch -n 0.5 'curl -s "http://localhost:8080/slots?model=gemma-chat" | jq ".[] | {id, is_processing, n_ctx}"'

# Consultar el ratio de uso y el total de tokens residentes en la KV cache
curl -s "http://localhost:8080/metrics?model=gemma-chat" | grep -E "kv_cache_(usage_ratio|tokens)"
