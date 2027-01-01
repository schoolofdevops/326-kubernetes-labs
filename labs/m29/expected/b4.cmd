helm show values groundhog/postgres --version 1.5.14 | grep -E -A4 '^(settings|storage|resources):'
