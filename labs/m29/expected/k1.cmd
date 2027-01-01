helm template pgdb groundhog/postgres --version 1.5.14 -n instavote -f labs/m29/solution/values-db-upgraded.yaml > labs/m29/work-rendered.yaml
grep -c '^kind:' labs/m29/work-rendered.yaml
