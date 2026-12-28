docker image inspect --format 'ENTRYPOINT={{.Config.Entrypoint}} CMD={{.Config.Cmd}}' localhost:5001/instavote/worker:v1
